package uz.yordamchi.yordamchi

import android.Manifest
import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.graphics.drawable.Icon
import android.util.Log

/**
 * After the phone restarted (or the app was updated), if the user had switched background mode
 * on, shows a notification whose single tap starts the assistant. (Android forbids using the
 * microphone from a service started directly at boot.)
 */
class BootReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        val action = intent.action
        if (action != Intent.ACTION_BOOT_COMPLETED && action != Intent.ACTION_MY_PACKAGE_REPLACED) return
        if (!backgroundWanted(context)) return
        if (context.checkSelfPermission(Manifest.permission.RECORD_AUDIO) != PackageManager.PERMISSION_GRANTED) return
        // Android does not give a microphone service started from here access to the microphone
        // ("Foreground service started from background can not have ... microphone access"), so
        // it must be started by a tap: the notification below does exactly that.
        Log.i("YBOOT", "asking the user to start the assistant after $action")
        showTapToStart(context)
    }

    companion object {
        const val TAP_NOTIFICATION_ID = 2

        /** The setting is kept by Flutter's shared_preferences as one JSON string. */
        fun backgroundWanted(context: Context): Boolean {
            val prefs = context.getSharedPreferences("FlutterSharedPreferences", Context.MODE_PRIVATE)
            val json = prefs.getString("flutter.settings_v1", null) ?: return false
            return Regex("\"backgroundEnabled\"\\s*:\\s*true").containsMatchIn(json)
        }

        fun showTapToStart(context: Context) {
            val nm = context.getSystemService(NotificationManager::class.java)
            nm.createNotificationChannel(
                NotificationChannel("boot", context.getString(R.string.boot_channel_name), NotificationManager.IMPORTANCE_HIGH),
            )
            // A tap on a notification may start the microphone service even where boot may not.
            val start = PendingIntent.getForegroundService(
                context, 10, Intent(context, AssistantService::class.java),
                PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT,
            )
            val n = Notification.Builder(context, "boot")
                .setSmallIcon(R.drawable.ic_mic)
                .setContentTitle(context.getString(R.string.app_name))
                .setContentText(context.getString(R.string.boot_tap_text))
                .setContentIntent(start)
                .setAutoCancel(true)
                .addAction(
                    Notification.Action.Builder(Icon.createWithResource(context, R.drawable.ic_mic),
                        context.getString(R.string.boot_tap_action), start).build(),
                )
                .build()
            nm.notify(TAP_NOTIFICATION_ID, n)
        }
    }
}
