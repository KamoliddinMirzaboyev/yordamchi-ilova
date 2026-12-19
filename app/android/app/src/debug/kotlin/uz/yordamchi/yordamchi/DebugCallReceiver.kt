package uz.yordamchi.yordamchi

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.util.Log

/**
 * Debug builds only. Lets the real call path be tried from a computer:
 *   adb shell am broadcast -n uz.koma.asist/uz.yordamchi.yordamchi.DebugCallReceiver --es number '*#06#'
 * Use a harmless MMI code (like *#06#, which shows the IMEI) when no call should be placed.
 */
class DebugCallReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        // Debug helpers for the app and camera paths:
        //   --es open org.telegram.messenger   (package to launch)   --es camera photo|video   --es apps list
        intent.getStringExtra("open")?.let {
            Log.i("YCALL", "open($it) -> ${EngineHolder.debugOpen(context.applicationContext, it)}")
            return
        }
        intent.getStringExtra("camera")?.let {
            Log.i("YCALL", "camera($it) -> ${EngineHolder.debugCamera(context.applicationContext, it == "video")}")
            return
        }
        if (intent.getStringExtra("unadmin") != null) {
            val dpm = context.getSystemService(android.app.admin.DevicePolicyManager::class.java)
            dpm.removeActiveAdmin(android.content.ComponentName(context, LockAdminReceiver::class.java))
            Log.i("YCALL", "admin removed")
            return
        }
        if (intent.getStringExtra("boot") != null) {
            BootReceiver.showTapToStart(context.applicationContext)
            Log.i("YCALL", "boot notification shown")
            return
        }
        intent.getStringExtra("say")?.let {
            EngineHolder.trigger("say:" + it)
            Log.i("YCALL", "say($it)")
            return
        }
        intent.getStringExtra("flash")?.let {
            Log.i("YCALL", "flash($it) -> ${EngineHolder.debugFlash(context.applicationContext, it == "on")}")
            return
        }
        intent.getStringExtra("panel")?.let {
            Log.i("YCALL", "panel($it) -> ${EngineHolder.debugPanel(context.applicationContext, it)}")
            return
        }
        if (intent.getStringExtra("apps") != null) {
            Log.i("YCALL", "apps -> ${EngineHolder.debugApps(context.applicationContext)}")
            return
        }
        val number = intent.getStringExtra("number") ?: return
        val ok = EngineHolder.dial(context.applicationContext, number)
        Log.i("YCALL", "dial($number) -> $ok")
    }
}
