package uz.yordamchi.yordamchi

import android.content.Context
import android.graphics.Canvas
import android.graphics.Color
import android.graphics.LinearGradient
import android.graphics.Paint
import android.graphics.PixelFormat
import android.graphics.RectF
import android.graphics.Shader
import android.graphics.Typeface
import android.graphics.drawable.GradientDrawable
import android.os.SystemClock
import android.provider.Settings
import android.util.TypedValue
import android.view.Gravity
import android.view.MotionEvent
import android.view.View
import android.view.WindowManager
import android.view.animation.DecelerateInterpolator
import android.view.animation.OvershootInterpolator
import android.widget.LinearLayout
import android.widget.TextView
import kotlin.math.max
import kotlin.math.min

enum class OverlayMode(val accent: String, val from: String, val to: String) {
    LISTENING("#5EEAD4", "#2B2F8F", "#0FB5AE"),
    THINKING("#A5B4FC", "#4F46E5", "#2B2F8F"),
    RESULT("#FFFFFF", "#0FB5AE", "#14B8A6"),
    ERROR("#FF8A8A", "#FF8A5B", "#FF6B6B");

    companion object {
        fun parse(name: String?) = entries.firstOrNull { it.name.equals(name, true) } ?: LISTENING
    }
}

/**
 * The small assistant card (like Siri / Bixby / Google Assistant) that appears over other apps
 * while a voice command is heard. Needs "Display over other apps". All calls on the main thread.
 */
class OverlayController(
    private val context: Context,
    /** The user tapped the card or anywhere outside it: the command should be cancelled. */
    private val onDismiss: () -> Unit,
) {
    private val windowManager = context.getSystemService(WindowManager::class.java)
    private var root: LinearLayout? = null
    private var statusView: TextView? = null
    private var textView: TextView? = null
    private var pulseView: PulseView? = null
    private var hiding = false

    fun canShow(): Boolean = Settings.canDrawOverlays(context)

    fun show(status: String, text: String, mode: OverlayMode) {
        if (!canShow()) return
        if (root == null) create() else if (hiding) cancelHide()
        val accent = Color.parseColor(mode.accent)
        statusView?.let {
            if (it.text.toString() != status) {
                // Quick cross-fade when the status line changes.
                it.animate().cancel()
                it.alpha = 0f
                it.text = status
                it.animate().alpha(1f).setDuration(160).start()
            }
            it.setTextColor(accent)
        }
        textView?.text = text
        // A list (one name per line) is shown smaller so that all of it fits.
        val isList = text.contains('\n')
        textView?.setTextSize(TypedValue.COMPLEX_UNIT_SP, if (isList) 15f else 22f)
        textView?.maxLines = if (isList) 14 else 4
        textView?.visibility = if (text.isEmpty()) View.GONE else View.VISIBLE
        pulseView?.mode = mode
    }

    /** Microphone level 0..1, ~10 times per second while listening. */
    fun level(value: Float) {
        pulseView?.level = value.coerceIn(0f, 1f)
    }

    fun hide() {
        val card = root ?: return
        if (hiding) return
        hiding = true
        pulseView?.level = 0f
        card.animate().cancel()
        card.animate()
            .alpha(0f)
            .translationY(dp(36).toFloat())
            .scaleX(0.96f)
            .scaleY(0.96f)
            .setDuration(170)
            .setInterpolator(DecelerateInterpolator())
            .withEndAction { remove() }
            .start()
    }

    private fun dismiss() {
        if (hiding) return
        hide()
        onDismiss()
    }

    private fun cancelHide() {
        hiding = false
        root?.animate()?.cancel()
        root?.animate()
            ?.alpha(1f)?.translationY(0f)?.scaleX(1f)?.scaleY(1f)
            ?.setDuration(120)?.start()
    }

    private fun remove() {
        root?.let {
            try {
                windowManager.removeView(it)
            } catch (_: IllegalArgumentException) {
                // Already gone.
            }
        }
        root = null
        statusView = null
        textView = null
        pulseView = null
        hiding = false
    }

    private fun dp(value: Int): Int =
        TypedValue.applyDimension(
            TypedValue.COMPLEX_UNIT_DIP, value.toFloat(), context.resources.displayMetrics,
        ).toInt()

    private fun create() {
        val card = object : LinearLayout(context) {
            // With FLAG_WATCH_OUTSIDE_TOUCH Android reports touches outside the window here, and still
            // delivers them to the app underneath.
            override fun onTouchEvent(event: MotionEvent): Boolean {
                if (event.action == MotionEvent.ACTION_OUTSIDE) {
                    dismiss()
                    return false
                }
                return super.onTouchEvent(event)
            }
        }.apply {
            orientation = LinearLayout.VERTICAL
            setPadding(dp(18), dp(14), dp(20), dp(18))
            background = GradientDrawable().apply {
                setColor(Color.parseColor("#F2131933"))
                cornerRadius = dp(30).toFloat()
                setStroke(dp(1), Color.parseColor("#4D5EEAD4"))
            }
            elevation = dp(14).toFloat()
            clipChildren = false
            clipToPadding = false
            setOnClickListener { dismiss() }
        }

        val header = LinearLayout(context).apply {
            orientation = LinearLayout.HORIZONTAL
            gravity = Gravity.CENTER_VERTICAL
            clipChildren = false
        }
        val pulse = PulseView(context)
        header.addView(pulse, LinearLayout.LayoutParams(dp(64), dp(64)))
        val status = TextView(context).apply {
            setTextColor(Color.parseColor("#5EEAD4"))
            setTextSize(TypedValue.COMPLEX_UNIT_SP, 16f)
            typeface = Typeface.DEFAULT_BOLD
            maxLines = 2
        }
        header.addView(
            status,
            LinearLayout.LayoutParams(0, LinearLayout.LayoutParams.WRAP_CONTENT, 1f).apply {
                marginStart = dp(8)
            },
        )
        card.addView(header)

        val text = TextView(context).apply {
            setTextColor(Color.WHITE)
            setTextSize(TypedValue.COMPLEX_UNIT_SP, 22f)
            maxLines = 4
            setLineSpacing(0f, 1.1f)
        }
        card.addView(
            text,
            LinearLayout.LayoutParams(
                LinearLayout.LayoutParams.MATCH_PARENT, LinearLayout.LayoutParams.WRAP_CONTENT,
            ).apply { topMargin = dp(4); marginStart = dp(4) },
        )

        val params = WindowManager.LayoutParams(
            context.resources.displayMetrics.widthPixels - dp(32),
            WindowManager.LayoutParams.WRAP_CONTENT,
            WindowManager.LayoutParams.TYPE_APPLICATION_OVERLAY,
            WindowManager.LayoutParams.FLAG_NOT_FOCUSABLE or
                WindowManager.LayoutParams.FLAG_NOT_TOUCH_MODAL or
                WindowManager.LayoutParams.FLAG_WATCH_OUTSIDE_TOUCH,
            PixelFormat.TRANSLUCENT,
        ).apply {
            gravity = Gravity.BOTTOM or Gravity.CENTER_HORIZONTAL
            y = dp(56)
        }
        // Enter: rises from below with a small overshoot.
        card.alpha = 0f
        card.translationY = dp(60).toFloat()
        card.scaleX = 0.94f
        card.scaleY = 0.94f
        windowManager.addView(card, params)
        card.animate()
            .alpha(1f).translationY(0f).scaleX(1f).scaleY(1f)
            .setDuration(320)
            .setInterpolator(OvershootInterpolator(1.1f))
            .start()

        root = card
        statusView = status
        textView = text
        pulseView = pulse
        hiding = false
    }
}

/**
 * Round "voice" indicator: a gradient disc with the microphone, ripples that grow while listening,
 * a ring that follows the real microphone level, and a spinning arc while the command is processed.
 */
class PulseView(context: Context) : View(context) {
    var mode: OverlayMode = OverlayMode.LISTENING
        set(value) {
            if (field != value) {
                field = value
                gradient = null
            }
        }
    var level = 0f

    private var shown = 0f
    private var gradient: LinearGradient? = null
    private val start = SystemClock.uptimeMillis()
    private val fill = Paint(Paint.ANTI_ALIAS_FLAG)
    private val ring = Paint(Paint.ANTI_ALIAS_FLAG).apply { style = Paint.Style.STROKE }
    private val arc = Paint(Paint.ANTI_ALIAS_FLAG).apply {
        style = Paint.Style.STROKE
        strokeCap = Paint.Cap.ROUND
    }
    private val micIcon = context.getDrawable(R.drawable.ic_mic)
    private val oval = RectF()

    override fun onDraw(canvas: Canvas) {
        val cx = width / 2f
        val cy = height / 2f
        val core = min(width, height) * 0.30f
        val maxR = min(width, height) / 2f - 1f
        val time = (SystemClock.uptimeMillis() - start) / 1000f
        val accent = Color.parseColor(mode.accent)
        shown += (level - shown) * 0.3f

        if (mode == OverlayMode.LISTENING) {
            // Two ripples, half a cycle apart.
            for (k in 0..1) {
                val p = (time * 0.8f + k * 0.5f) % 1f
                ring.color = withAlpha(accent, ((1f - p) * 0.35f * 255).toInt())
                ring.strokeWidth = 2f * resources.displayMetrics.density
                canvas.drawCircle(cx, cy, core + (maxR - core) * p, ring)
            }
            // Halo that breathes with the voice.
            fill.shader = null
            fill.color = withAlpha(accent, (50 + shown * 110).toInt())
            canvas.drawCircle(cx, cy, core + (maxR - core) * (0.15f + 0.7f * shown), fill)
        }

        val g = gradient ?: LinearGradient(
            cx - core, cy - core, cx + core, cy + core,
            Color.parseColor(mode.from), Color.parseColor(mode.to), Shader.TileMode.CLAMP,
        ).also { gradient = it }
        fill.shader = g
        val scale = 1f + 0.06f * shown + if (mode == OverlayMode.RESULT) 0f else 0.02f * kotlin.math.sin(time * 4f)
        canvas.drawCircle(cx, cy, core * scale, fill)
        fill.shader = null

        if (mode == OverlayMode.THINKING) {
            arc.color = accent
            arc.strokeWidth = 3f * resources.displayMetrics.density
            val r = core + 6f * resources.displayMetrics.density
            oval.set(cx - r, cy - r, cx + r, cy + r)
            canvas.drawArc(oval, (time * 420f) % 360f, 110f, false, arc)
        }

        micIcon?.let {
            val half = (core * 0.55f).toInt()
            it.setBounds((cx - half).toInt(), (cy - half).toInt(), (cx + half).toInt(), (cy + half).toInt())
            it.draw(canvas)
        }
        if (isAttachedToWindow) postInvalidateOnAnimation()
    }

    private fun withAlpha(color: Int, alpha: Int) =
        Color.argb(max(0, min(255, alpha)), Color.red(color), Color.green(color), Color.blue(color))

    override fun onAttachedToWindow() {
        super.onAttachedToWindow()
        postInvalidateOnAnimation()
    }
}
