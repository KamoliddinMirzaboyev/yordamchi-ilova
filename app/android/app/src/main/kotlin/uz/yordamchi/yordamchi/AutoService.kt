package uz.yordamchi.yordamchi

import android.accessibilityservice.AccessibilityService
import android.accessibilityservice.GestureDescription
import android.content.ComponentName
import android.content.Context
import android.graphics.Path
import android.graphics.Rect
import android.os.Handler
import android.os.Looper
import android.os.SystemClock
import android.provider.Settings
import android.view.accessibility.AccessibilityEvent
import android.view.accessibility.AccessibilityNodeInfo

/**
 * Full (direct-install) build only, enabled by the user in Accessibility settings.
 *
 * Finishes the last tap of a voice command that Android does not let apps do directly:
 * - flips the Wi-Fi / Bluetooth / hotspot / mobile-data switch on the settings page the assistant just
 *   opened (confirming the "turn off?" dialog), then goes back;
 * - presses Telegram's send button after the chat opened with the text already typed;
 * - opens the first video of the YouTube search results.
 *
 * It does nothing unless the assistant has just asked for one of these (a task with a short deadline),
 * and only looks at the Settings, Telegram and YouTube apps (see res/xml/auto_service.xml).
 */
class AutoService : AccessibilityService() {

    sealed class Task(val packages: Set<String>) {
        /**
         * [label] picks the switch by the text of its row (null: the top-most switch). When no such
         * switch is on the page, the row with that text is opened (a sub-page holds the switch).
         */
        class Toggle(val on: Boolean, val label: ((String) -> Boolean)? = null) :
            Task(setOf("com.android.settings", "com.samsung.android.settings"))
        object TelegramSend : Task(TELEGRAM)
        object YoutubePlay : Task(setOf("com.google.android.youtube"))
    }

    companion object {
        val TELEGRAM = setOf(
            "org.telegram.messenger", "org.telegram.messenger.web",
            "org.thunderdog.challegram", "org.telegram.plus",
        )

        /** Telegram's "send" button label in the languages it is likely to be set to. */
        private val SEND_WORDS = setOf(
            "send", "отправить", "yuborish", "jo'natish", "jo‘natish", "юбориш", "жўнатиш",
        )
        /** Rows of the hotspot switch: "Mobile Hotspot", "Точка доступа", "Mobil faol nuqta"... */
        val HOTSPOT_LABEL: (String) -> Boolean = { t ->
            listOf("hotspot", "точка доступа", "faol nuqta", "фаол нуқта", "ulanish nuqtasi", "kirish nuqtasi")
                .any { t.contains(it) }
        }

        /** Rows of the mobile-data switch, not "Mobile data only apps" and not the hotspot. */
        val DATA_LABEL: (String) -> Boolean = { t ->
            val named = listOf(
                "mobile data", "cellular data", "мобильные данные", "мобильный интернет", "передача данных",
                "mobil ma", "mobil internet", "мобил маъ", "мобил интернет", "ma'lumot uzatish", "maʼlumot uzatish",
            ).any { t.contains(it) }
            named && !HOTSPOT_LABEL(t) &&
                listOf("only", "только", "faqat", "фақат", "limit", "лимит", "usage", "трафик", "roaming", "роуминг")
                    .none { t.contains(it) }
        }

        private val AD_WORDS = listOf("reklama", "sponsored", "реклама", "homiylik", "ad ·")

        @Volatile private var instance: AutoService? = null
        @Volatile private var task: Task? = null
        @Volatile private var deadline = 0L
        @Volatile private var clickedAt = 0L
        @Volatile private var enteredRow = false
        @Volatile private var listener: ((Boolean) -> Unit)? = null
        /** Outcome of the last task that has ended (null while one runs). */
        @Volatile private var lastOutcome: Boolean? = null

        /** The system screenshot (Android 9+), taken by the accessibility helper. */
        fun screenshot(): Boolean =
            instance?.performGlobalAction(GLOBAL_ACTION_TAKE_SCREENSHOT) ?: false

        fun isEnabled(context: Context): Boolean {
            if (BuildConfig.FLAVOR != "full") return false
            val me = ComponentName(context, AutoService::class.java)
            val list = Settings.Secure.getString(
                context.contentResolver, Settings.Secure.ENABLED_ACCESSIBILITY_SERVICES,
            ) ?: return false
            return list.split(':').any {
                ComponentName.unflattenFromString(it.trim()) == me
            }
        }

        /** The next screen of [Task.packages] gets the tap; forgotten after [timeoutMs]. */
        fun request(t: Task, timeoutMs: Long = 15_000) {
            finish(false) // a task still waiting is dropped
            task = t
            clickedAt = 0L
            enteredRow = false
            lastOutcome = null
            deadline = SystemClock.uptimeMillis() + timeoutMs
            instance?.schedule()
        }

        /**
         * [onDone] gets true once the requested task is done, false when it timed out or was replaced.
         * Called on the main thread.
         */
        fun awaitResult(onDone: (Boolean) -> Unit) {
            val known = lastOutcome
            if (task == null) {
                onDone(known ?: false)
                return
            }
            listener?.invoke(false)
            listener = onDone
        }

        private fun finish(ok: Boolean) {
            if (task == null) return
            task = null
            lastOutcome = ok
            val l = listener
            listener = null
            l?.invoke(ok)
        }
    }

    private val handler = Handler(Looper.getMainLooper())
    private var scheduled = false
    private val poll = Runnable {
        scheduled = false
        tick()
    }

    override fun onServiceConnected() {
        instance = this
    }

    override fun onDestroy() {
        if (instance === this) instance = null
        super.onDestroy()
    }

    override fun onInterrupt() {}

    override fun onAccessibilityEvent(event: AccessibilityEvent?) {
        if (task != null) schedule()
    }

    fun schedule(delayMs: Long = 250) {
        if (scheduled) return
        scheduled = true
        handler.postDelayed(poll, delayMs)
    }

    private fun tick() {
        val t = task ?: return
        if (SystemClock.uptimeMillis() > deadline) {
            finish(false)
            return
        }
        val done = try {
            when (t) {
                is Task.Toggle -> toggle(t)
                Task.TelegramSend -> telegramSend()
                Task.YoutubePlay -> youtubePlay()
            }
        } catch (e: Exception) {
            false
        }
        if (done) {
            if (task === t) finish(true)
        } else {
            schedule(400) // the screen may still be loading
        }
    }

    // ---- the three jobs ---------------------------------------------------

    /**
     * The switch of the row [Task.Toggle.label] names (the top-most one without a label) is set to
     * [Task.Toggle.on]; a "turn off?" dialog is confirmed. Then back to where the user was.
     */
    private fun toggle(t: Task.Toggle): Boolean {
        val root = rootOf(t.packages) ?: return false
        if (clickedAt != 0L && confirmDialog(root)) return false
        val switches = findAll(root) {
            it.isCheckable && (it.className?.contains("Switch") == true)
        }
        val label = t.label
        val switch = if (label == null) {
            switches.minByOrNull { top(it) }
        } else {
            switches.filter { label(rowText(it)) }.minByOrNull { top(it) }
        }
        if (switch == null) {
            // Pixel-style pages: the row opens a sub-page that holds the switch.
            if (label != null && !enteredRow) {
                val row = findAll(root) { n ->
                    val own = (n.text ?: n.contentDescription)?.toString()?.lowercase() ?: ""
                    own.isNotEmpty() && label(own)
                }.minByOrNull { top(it) }
                if (row != null && click(row)) enteredRow = true
            }
            return false
        }
        if (switch.isChecked == t.on) {
            goBack(if (enteredRow) 2 else 1)
            return true
        }
        val now = SystemClock.uptimeMillis()
        if (now - clickedAt > 1500) { // one tap, then wait for the switch to move
            click(switch)
            clickedAt = now
        }
        return false
    }

    /** The text of the settings row holding [node]: the nearest full-width parent. */
    private fun rowText(node: AccessibilityNodeInfo): String {
        val width = resources.displayMetrics.widthPixels
        var row: AccessibilityNodeInfo = node
        var p = node.parent
        var depth = 0
        while (p != null && depth < 6) {
            val cur: AccessibilityNodeInfo = p
            row = cur
            val r = Rect().also { cur.getBoundsInScreen(it) }
            if (r.width() >= width * 0.7) break
            p = cur.parent
            depth++
        }
        val sb = StringBuilder()
        for (n in findAll(row) { true }.take(40)) {
            n.text?.let { sb.append(it).append(' ') }
            n.contentDescription?.let { sb.append(it).append(' ') }
        }
        return sb.toString().lowercase()
    }

    /** "Turn off mobile data?" / "Turn on hotspot?": presses the dialog's positive button. */
    private fun confirmDialog(root: AccessibilityNodeInfo): Boolean {
        val ok = root.findAccessibilityNodeInfosByViewId("android:id/button1")
            .firstOrNull { it.isVisibleToUser && it.isEnabled } ?: return false
        return click(ok)
    }

    private fun goBack(times: Int) {
        for (i in 0 until times) {
            handler.postDelayed({ performGlobalAction(GLOBAL_ACTION_BACK) }, i * 350L)
        }
    }

    private fun telegramSend(): Boolean {
        val root = rootOf(TELEGRAM) ?: return false
        // Wait until the message is typed in, so we never send an empty one.
        val typed = findAll(root) {
            it.className?.contains("EditText") == true && !it.isShowingHintText && !it.text.isNullOrBlank()
        }.isNotEmpty()
        if (!typed) return false
        val send = findAll(root) {
            val d = it.contentDescription?.toString()?.trim()?.lowercase() ?: ""
            d in SEND_WORDS
        }.firstOrNull() ?: return false
        return click(send)
    }

    /** The first real video in the search results (not an ad, not the search bar). */
    private fun youtubePlay(): Boolean {
        val root = rootOf(task?.packages ?: return false) ?: return false
        val width = resources.displayMetrics.widthPixels
        val minTop = (resources.displayMetrics.heightPixels * 0.06).toInt()
        val video = findAll(root) {
            if (!it.isClickable) return@findAll false
            val r = Rect().also { b -> it.getBoundsInScreen(b) }
            val d = it.contentDescription?.toString()?.lowercase() ?: ""
            r.width() >= width * 0.8 && r.height() >= r.width() * 0.3 && r.top >= minTop &&
                d.isNotEmpty() && AD_WORDS.none { w -> d.contains(w) }
        }.minByOrNull { top(it) } ?: return false
        return click(video)
    }

    // ---- helpers ------------------------------------------------------------

    private fun rootOf(packages: Set<String>): AccessibilityNodeInfo? {
        rootInActiveWindow?.let { if (it.packageName?.toString() in packages) return it }
        for (w in windows) {
            val r = w.root ?: continue
            if (r.packageName?.toString() in packages) return r
        }
        return null
    }

    private fun top(n: AccessibilityNodeInfo): Int = Rect().also { n.getBoundsInScreen(it) }.top

    private fun findAll(
        root: AccessibilityNodeInfo,
        test: (AccessibilityNodeInfo) -> Boolean,
    ): List<AccessibilityNodeInfo> {
        val out = ArrayList<AccessibilityNodeInfo>()
        val queue = ArrayDeque<AccessibilityNodeInfo>()
        queue.add(root)
        var seen = 0
        while (queue.isNotEmpty() && seen < 4000) {
            val n = queue.removeFirst()
            seen++
            if (!n.isVisibleToUser && n !== root) continue
            if (test(n)) out.add(n)
            for (i in 0 until n.childCount) n.getChild(i)?.let { queue.add(it) }
        }
        return out
    }

    /** A click on the node or its first clickable parent; a finger tap at its centre otherwise. */
    private fun click(node: AccessibilityNodeInfo): Boolean {
        var c: AccessibilityNodeInfo? = node
        var depth = 0
        while (c != null && depth < 5) {
            if (c.isClickable && c.performAction(AccessibilityNodeInfo.ACTION_CLICK)) return true
            c = c.parent
            depth++
        }
        val r = Rect().also { node.getBoundsInScreen(it) }
        if (r.isEmpty) return false
        val path = Path().apply { moveTo(r.exactCenterX(), r.exactCenterY()) }
        val gesture = GestureDescription.Builder()
            .addStroke(GestureDescription.StrokeDescription(path, 0, 60))
            .build()
        return dispatchGesture(gesture, null, null)
    }
}
