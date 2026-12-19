package uz.yordamchi.yordamchi

import android.Manifest
import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.app.Service
import android.content.Intent
import android.content.pm.PackageManager
import android.content.pm.ServiceInfo
import android.graphics.drawable.Icon
import android.media.session.MediaSession
import android.media.session.PlaybackState
import android.os.Build
import android.os.IBinder
import android.view.KeyEvent

/**
 * Foreground service of type "microphone". Its job is to keep the process, the Flutter engine and
 * the warm ASR model alive while the app screen is closed, and to receive the ways of calling the
 * assistant: notification button, headset button (media session). The Quick Settings tile lives in
 * AssistantTileService.
 */
class AssistantService : Service() {
    private var mediaSession: MediaSession? = null
    private var title = ""
    private var text = ""

    /** Heartbeat for the assistant's watchdog: it checks every few seconds that it still listens. */
    private val heart = android.os.Handler(android.os.Looper.getMainLooper())
    private val beat = object : Runnable {
        override fun run() {
            EngineHolder.tick()
            heart.postDelayed(this, HEARTBEAT_MS)
        }
    }

    /** Keeps the CPU awake with the screen off, so listening never pauses. */
    private var cpu: android.os.PowerManager.WakeLock? = null

    override fun onCreate() {
        super.onCreate()
        instance = this
        EngineHolder.get(applicationContext)
        title = getString(R.string.app_name)
        text = getString(R.string.notification_idle_text)

        // Android 14+ throws if a microphone service starts without the permission.
        if (checkSelfPermission(Manifest.permission.RECORD_AUDIO) != PackageManager.PERMISSION_GRANTED) {
            stopSelf()
            return
        }
        createChannel()
        val notification = buildNotification()
        try {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
                startForeground(NOTIFICATION_ID, notification, ServiceInfo.FOREGROUND_SERVICE_TYPE_MICROPHONE)
            } else {
                startForeground(NOTIFICATION_ID, notification)
            }
        } catch (e: Exception) {
            // Android refused a microphone service started in the background (e.g. at boot).
            BootReceiver.showTapToStart(this)
            stopSelf()
            return
        }
        getSystemService(NotificationManager::class.java).cancel(BootReceiver.TAP_NOTIFICATION_ID)
        running = true
        setUpMediaSession()
        cpu = getSystemService(android.os.PowerManager::class.java)
            .newWakeLock(android.os.PowerManager.PARTIAL_WAKE_LOCK, "yordamchi:listen")
            .apply { setReferenceCounted(false); acquire() }
        heart.postDelayed(beat, HEARTBEAT_MS)
    }

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        when (intent?.action) {
            ACTION_LISTEN -> EngineHolder.trigger("notification")
            ACTION_STOP -> {
                EngineHolder.stopped()
                stopSelf()
                return START_NOT_STICKY
            }
        }
        return START_STICKY
    }

    override fun onBind(intent: Intent?): IBinder? = null

    override fun onDestroy() {
        heart.removeCallbacks(beat)
        cpu?.let { if (it.isHeld) it.release() }
        cpu = null
        running = false
        instance = null
        mediaSession?.release()
        mediaSession = null
        super.onDestroy()
    }

    fun updateStatus(newTitle: String, newText: String) {
        title = newTitle
        text = newText
        getSystemService(NotificationManager::class.java).notify(NOTIFICATION_ID, buildNotification())
    }

    private fun createChannel() {
        val channel = NotificationChannel(
            CHANNEL_ID,
            getString(R.string.notification_channel_name),
            NotificationManager.IMPORTANCE_LOW,
        ).apply {
            description = getString(R.string.notification_channel_description)
            lockscreenVisibility = Notification.VISIBILITY_PUBLIC
        }
        getSystemService(NotificationManager::class.java).createNotificationChannel(channel)
    }

    private fun buildNotification(): Notification {
        val flags = PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT
        val open = PendingIntent.getActivity(
            this, 0, Intent(this, MainActivity::class.java), flags,
        )
        fun action(label: Int, action: String, code: Int): Notification.Action {
            val pi = PendingIntent.getService(
                this, code, Intent(this, AssistantService::class.java).setAction(action), flags,
            )
            return Notification.Action.Builder(Icon.createWithResource(this, R.drawable.ic_mic), getString(label), pi)
                .build()
        }
        return Notification.Builder(this, CHANNEL_ID)
            .setSmallIcon(R.drawable.ic_mic)
            .setContentTitle(title)
            .setContentText(text)
            .setContentIntent(open)
            .setOngoing(true)
            .setVisibility(Notification.VISIBILITY_PUBLIC) // visible on the lock screen: shows it is listening
            .setOnlyAlertOnce(true)
            .addAction(action(R.string.notification_action_listen, ACTION_LISTEN, 1))
            .addAction(action(R.string.notification_action_stop, ACTION_STOP, 2))
            .build()
    }

    /**
     * Headset / Bluetooth button. Android sends media keys to the most recently active, "playing"
     * session, so ours reports PLAYING (without playing sound). If the user starts a music app
     * later, that app gets the buttons instead.
     */
    private fun setUpMediaSession() {
        val session = MediaSession(this, "YordamchiSession")
        session.setCallback(object : MediaSession.Callback() {
            override fun onMediaButtonEvent(mediaButtonIntent: Intent): Boolean {
                @Suppress("DEPRECATION")
                val event = mediaButtonIntent.getParcelableExtra<KeyEvent>(Intent.EXTRA_KEY_EVENT)
                if (event != null && event.action == KeyEvent.ACTION_DOWN && event.keyCode in ASSISTANT_KEYS) {
                    EngineHolder.trigger("headset")
                    return true
                }
                return super.onMediaButtonEvent(mediaButtonIntent)
            }
        })
        session.setPlaybackState(
            PlaybackState.Builder()
                .setActions(PlaybackState.ACTION_PLAY or PlaybackState.ACTION_PAUSE or PlaybackState.ACTION_PLAY_PAUSE)
                .setState(PlaybackState.STATE_PLAYING, 0L, 1f)
                .build(),
        )
        session.isActive = true
        mediaSession = session
    }

    companion object {
        const val CHANNEL_ID = "assistant"
        const val NOTIFICATION_ID = 1
        const val ACTION_LISTEN = "uz.yordamchi.action.LISTEN"
        const val ACTION_STOP = "uz.yordamchi.action.STOP"

        private val ASSISTANT_KEYS = setOf(
            KeyEvent.KEYCODE_HEADSETHOOK,
            KeyEvent.KEYCODE_MEDIA_PLAY_PAUSE,
            KeyEvent.KEYCODE_MEDIA_PLAY,
            KeyEvent.KEYCODE_MEDIA_PAUSE,
        )

        @Volatile var running = false
        private const val HEARTBEAT_MS = 3_000L
        @Volatile var instance: AssistantService? = null
    }
}
