package uz.yordamchi.yordamchi

import android.app.Notification
import android.service.notification.NotificationListenerService
import android.service.notification.StatusBarNotification

/** One incoming chat or SMS notification. */
data class IncomingMessage(
    val packageName: String,
    val appLabel: String,
    val sender: String,
    val text: String,
    val time: Long,
)

/** Recent message notifications, newest first. Kept in memory only (never written to disk). */
object MessageStore {
    private const val MAX = 60
    private val items = ArrayList<IncomingMessage>()

    @Synchronized
    fun add(m: IncomingMessage) {
        // The same notification is often updated several times: keep one copy.
        items.removeAll { it.packageName == m.packageName && it.sender == m.sender && it.text == m.text }
        items.add(0, m)
        while (items.size > MAX) items.removeAt(items.size - 1)
    }

    @Synchronized
    fun all(): List<IncomingMessage> = items.toList()
}

/**
 * Collects message notifications so that "read my last message" works without READ_SMS: the app
 * only ever sees what Android shows in the notification shade, and only after the user switched
 * this access on in system settings.
 */
class MessageListenerService : NotificationListenerService() {
    override fun onListenerConnected() {
        super.onListenerConnected()
        // Messages already waiting in the shade.
        try {
            activeNotifications?.sortedBy { it.postTime }?.forEach(::collect)
        } catch (_: Exception) {
        }
    }

    override fun onNotificationPosted(sbn: StatusBarNotification) = collect(sbn)

    private fun collect(sbn: StatusBarNotification) {
        val n = sbn.notification
        if (sbn.packageName == packageName) return
        if (n.flags and Notification.FLAG_GROUP_SUMMARY != 0) return
        if (n.flags and Notification.FLAG_ONGOING_EVENT != 0) return
        if (n.category != Notification.CATEGORY_MESSAGE) return
        val extras = n.extras
        var sender = extras.getCharSequence(Notification.EXTRA_TITLE)?.toString().orEmpty()
        var text = (extras.getCharSequence(Notification.EXTRA_BIG_TEXT)
            ?: extras.getCharSequence(Notification.EXTRA_TEXT))?.toString().orEmpty()
        // MessagingStyle: the newest line of the conversation is the last bundle.
        @Suppress("DEPRECATION")
        val lines = extras.getParcelableArray(Notification.EXTRA_MESSAGES)
        (lines?.lastOrNull() as? android.os.Bundle)?.let { b ->
            b.getCharSequence("text")?.toString()?.let { text = it }
            (b.getCharSequence("sender"))?.toString()?.let { if (it.isNotBlank()) sender = it }
        }
        if (text.isBlank()) return
        val pm = packageManager
        val label = try {
            pm.getApplicationLabel(pm.getApplicationInfo(sbn.packageName, 0)).toString()
        } catch (e: Exception) {
            sbn.packageName
        }
        MessageStore.add(IncomingMessage(sbn.packageName, label, sender, text, sbn.postTime))
    }
}
