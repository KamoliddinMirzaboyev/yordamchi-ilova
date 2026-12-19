package uz.yordamchi.yordamchi

import android.content.Context
import android.content.Intent
import android.os.Bundle
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine

class MainActivity : FlutterActivity() {
    companion object {
        /** Opened by "Hey Jimi" with the phone locked: show over the lock screen and light it. */
        const val EXTRA_FROM_WAKE = "fromWake"
    }

    // Use the process-wide engine (owned by EngineHolder) instead of creating one per activity.
    override fun provideFlutterEngine(context: Context): FlutterEngine = EngineHolder.get(context)

    // Plugins are already registered by the engine itself; registering twice breaks some of them.
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {}

    override fun onCreate(savedInstanceState: Bundle?) {
        applyWake(intent)
        super.onCreate(savedInstanceState)
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        applyWake(intent)
    }

    private fun applyWake(intent: Intent?) {
        if (intent?.getBooleanExtra(EXTRA_FROM_WAKE, false) == true) {
            setShowWhenLocked(true)
            setTurnScreenOn(true)
        }
    }

    override fun onResume() {
        super.onResume()
        EngineHolder.foreground = this
    }

    override fun onPause() {
        if (EngineHolder.foreground === this) EngineHolder.foreground = null
        super.onPause()
    }

    override fun onStop() {
        // Next time the app is opened normally it stays behind the lock screen.
        setShowWhenLocked(false)
        setTurnScreenOn(false)
        intent?.removeExtra(EXTRA_FROM_WAKE)
        super.onStop()
    }

    // Closing the screen must not stop the assistant.
    override fun shouldDestroyEngineWithHost(): Boolean = false
}
