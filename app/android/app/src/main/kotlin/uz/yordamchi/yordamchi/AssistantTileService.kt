package uz.yordamchi.yordamchi

import android.app.PendingIntent
import android.content.Intent
import android.os.Build
import android.service.quicksettings.Tile
import android.service.quicksettings.TileService

/** Quick Settings tile: one tap on the notification shade starts a voice command. */
class AssistantTileService : TileService() {
    override fun onStartListening() {
        qsTile?.apply {
            state = if (AssistantService.running) Tile.STATE_ACTIVE else Tile.STATE_INACTIVE
            updateTile()
        }
    }

    override fun onClick() {
        if (AssistantService.running) {
            EngineHolder.trigger("tile")
            return
        }
        // The service is not running (the user did not enable background mode, or the system
        // stopped it): open the app instead of failing silently.
        val intent = Intent(this, MainActivity::class.java).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
        if (Build.VERSION.SDK_INT >= 34) {
            val pi = PendingIntent.getActivity(this, 0, intent, PendingIntent.FLAG_IMMUTABLE)
            startActivityAndCollapse(pi)
        } else {
            @Suppress("DEPRECATION")
            startActivityAndCollapse(intent)
        }
    }
}
