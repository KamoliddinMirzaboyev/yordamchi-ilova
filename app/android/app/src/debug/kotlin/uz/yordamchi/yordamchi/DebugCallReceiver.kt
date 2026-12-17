package uz.yordamchi.yordamchi

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.util.Log

/**
 * Debug builds only. Lets the real call path be tried from a computer:
 *   adb shell am broadcast -n uz.yordamchi.yordamchi/.DebugCallReceiver --es number '*#06#'
 * Use a harmless MMI code (like *#06#, which shows the IMEI) when no call should be placed.
 */
class DebugCallReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        val number = intent.getStringExtra("number") ?: return
        val ok = EngineHolder.dial(context.applicationContext, number)
        Log.i("YCALL", "dial($number) -> $ok")
    }
}
