package uz.yordamchi.yordamchi

import android.app.AlarmManager
import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.media.AudioAttributes
import android.media.RingtoneManager
import org.json.JSONArray
import org.json.JSONObject

/**
 * The planner: "soat 8 da dars qilishim kerak" is stored here and shown as a notification at that
 * time. Stored in the app's own preferences so the reminders survive a restart (see [rescheduleAll]).
 */
class ReminderReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        when (intent.action) {
            ACTION_FIRE -> {
                val id = intent.getIntExtra(EXTRA_ID, 0)
                val text = intent.getStringExtra(EXTRA_TEXT) ?: return
                show(context, id, text)
                remove(context, id)
            }
            Intent.ACTION_BOOT_COMPLETED, Intent.ACTION_MY_PACKAGE_REPLACED -> rescheduleAll(context)
        }
    }

    companion object {
        const val ACTION_FIRE = "uz.koma.asist.REMINDER"
        const val EXTRA_ID = "id"
        const val EXTRA_TEXT = "text"
        private const val PREFS = "reminders"
        private const val KEY = "list"
        private const val CHANNEL = "reminders"

        private fun load(context: Context): JSONArray =
            JSONArray(context.getSharedPreferences(PREFS, Context.MODE_PRIVATE).getString(KEY, "[]"))

        private fun save(context: Context, list: JSONArray) {
            context.getSharedPreferences(PREFS, Context.MODE_PRIVATE).edit().putString(KEY, list.toString()).apply()
        }

        private fun remove(context: Context, id: Int) {
            val old = load(context)
            val kept = JSONArray()
            for (i in 0 until old.length()) {
                if (old.getJSONObject(i).getInt("id") != id) kept.put(old.getJSONObject(i))
            }
            save(context, kept)
        }

        private fun pending(context: Context, id: Int, text: String): PendingIntent =
            PendingIntent.getBroadcast(
                context, id,
                Intent(context, ReminderReceiver::class.java).setAction(ACTION_FIRE)
                    .putExtra(EXTRA_ID, id).putExtra(EXTRA_TEXT, text),
                PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT,
            )

        private fun arm(context: Context, id: Int, atMillis: Long, text: String) {
            val am = context.getSystemService(AlarmManager::class.java)
            // setAlarmClock needs no special permission and is exact even in Doze.
            val show = PendingIntent.getActivity(
                context, 0, Intent(context, MainActivity::class.java),
                PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT,
            )
            am.setAlarmClock(AlarmManager.AlarmClockInfo(atMillis, show), pending(context, id, text))
        }

        /** Remembers and arms one reminder; returns its id. */
        fun schedule(context: Context, atMillis: Long, text: String): Int {
            val id = (System.currentTimeMillis() % 1_000_000_000L).toInt()
            val list = load(context)
            list.put(JSONObject().put("id", id).put("at", atMillis).put("text", text))
            save(context, list)
            arm(context, id, atMillis, text)
            return id
        }

        fun rescheduleAll(context: Context) {
            val now = System.currentTimeMillis()
            val list = load(context)
            val kept = JSONArray()
            for (i in 0 until list.length()) {
                val o = list.getJSONObject(i)
                if (o.getLong("at") > now) {
                    kept.put(o)
                    arm(context, o.getInt("id"), o.getLong("at"), o.getString("text"))
                } else {
                    // Missed while the phone was off: still tell the user.
                    show(context, o.getInt("id"), o.getString("text"))
                }
            }
            save(context, kept)
        }

        private fun show(context: Context, id: Int, text: String) {
            val nm = context.getSystemService(NotificationManager::class.java)
            val channel = NotificationChannel(CHANNEL, context.getString(R.string.reminder_channel_name), NotificationManager.IMPORTANCE_HIGH)
            channel.setSound(
                RingtoneManager.getDefaultUri(RingtoneManager.TYPE_NOTIFICATION),
                AudioAttributes.Builder().setUsage(AudioAttributes.USAGE_NOTIFICATION).build(),
            )
            nm.createNotificationChannel(channel)
            val open = PendingIntent.getActivity(
                context, 1, Intent(context, MainActivity::class.java),
                PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT,
            )
            val n = Notification.Builder(context, CHANNEL)
                .setSmallIcon(R.drawable.ic_mic)
                .setContentTitle(context.getString(R.string.reminder_title))
                .setContentText(text.replaceFirstChar { it.uppercase() })
                .setStyle(Notification.BigTextStyle().bigText(text.replaceFirstChar { it.uppercase() }))
                .setCategory(Notification.CATEGORY_REMINDER)
                .setContentIntent(open)
                .setAutoCancel(true)
                .build()
            nm.notify(1000 + (id % 100000), n)
        }
    }
}
