package uz.yordamchi.yordamchi

import android.content.Context
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine

class MainActivity : FlutterActivity() {
    // Use the process-wide engine (owned by EngineHolder) instead of creating one per activity.
    override fun provideFlutterEngine(context: Context): FlutterEngine = EngineHolder.get(context)

    // Plugins are already registered by the engine itself; registering twice breaks some of them.
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {}

    override fun onResume() {
        super.onResume()
        EngineHolder.foreground = this
    }

    override fun onPause() {
        if (EngineHolder.foreground === this) EngineHolder.foreground = null
        super.onPause()
    }

    // Closing the screen must not stop the assistant.
    override fun shouldDestroyEngineWithHost(): Boolean = false
}
