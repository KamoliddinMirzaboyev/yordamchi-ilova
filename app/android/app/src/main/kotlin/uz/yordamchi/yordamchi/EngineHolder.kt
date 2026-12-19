package uz.yordamchi.yordamchi

import android.app.admin.DevicePolicyManager
import android.content.ComponentName
import android.content.Context
import android.hardware.camera2.CameraCharacteristics
import android.hardware.camera2.CameraManager
import android.content.Intent
import android.os.Build
import android.os.Handler
import android.os.Looper
import android.net.Uri
import android.provider.MediaStore
import android.provider.Telephony
import android.provider.Settings
import android.telephony.SmsManager
import android.telecom.TelecomManager
import io.flutter.FlutterInjector
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.embedding.engine.dart.DartExecutor
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel

/**
 * One Flutter engine for the whole process. The foreground service keeps the process (and so the
 * engine, the loaded ASR model and the Dart state) alive when the activity is closed; the activity
 * attaches to the same engine when the user opens the app.
 */
object EngineHolder {
    const val CHANNEL = "uz.yordamchi/background"

    private var engine: FlutterEngine? = null

    /** The visible screen, if any: the device-admin dialog refuses to start as a new task. */
    @Volatile
    var foreground: android.app.Activity? = null
    private var channel: MethodChannel? = null
    private lateinit var appContext: Context
    private val main = Handler(Looper.getMainLooper())
    private val overlay by lazy {
        OverlayController(appContext) { channel?.invokeMethod("overlayDismissed", null) }
    }

    /** Must be called on the main thread. */
    fun get(context: Context): FlutterEngine {
        engine?.let { return it }
        appContext = context.applicationContext
        val loader = FlutterInjector.instance().flutterLoader()
        loader.startInitialization(appContext)
        loader.ensureInitializationComplete(appContext, null)

        // The constructor registers all plugins (GeneratedPluginRegistrant).
        val created = FlutterEngine(appContext)
        created.dartExecutor.executeDartEntrypoint(DartExecutor.DartEntrypoint.createDefault())
        channel = MethodChannel(created.dartExecutor.binaryMessenger, CHANNEL).also {
            it.setMethodCallHandler(::onCall)
        }
        engine = created
        return created
    }

    /** Native -> Dart: the service's heartbeat (the assistant checks it is still listening). */
    fun tick() {
        main.post { channel?.invokeMethod("tick", null) }
    }

    /** Native -> Dart: the user pressed "Stop" in the notification (the setting must follow). */
    fun stopped() {
        main.post { channel?.invokeMethod("stopped", null) }
    }

    /** Native -> Dart: the user asked for the assistant (notification, tile, headset button). */
    fun trigger(source: String) {
        main.post { channel?.invokeMethod("trigger", source) }
    }

    private fun onCall(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "startService" -> {
                try {
                    appContext.startForegroundService(Intent(appContext, AssistantService::class.java))
                    result.success(true)
                } catch (e: Exception) {
                    // For example: microphone permission missing, or started from the background.
                    result.error("start_failed", e.message, null)
                }
            }
            "stopService" -> {
                appContext.stopService(Intent(appContext, AssistantService::class.java))
                result.success(null)
            }
            "isRunning" -> result.success(AssistantService.running)
            "updateStatus" -> {
                AssistantService.instance?.updateStatus(
                    call.argument<String>("title") ?: "",
                    call.argument<String>("text") ?: "",
                )
                result.success(null)
            }
            "canShowOverlay" -> result.success(overlay.canShow())
            "openOverlaySettings" -> {
                val intent = Intent(
                    Settings.ACTION_MANAGE_OVERLAY_PERMISSION,
                    Uri.parse("package:" + appContext.packageName),
                ).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                appContext.startActivity(intent)
                result.success(null)
            }
            "overlayShow" -> {
                overlay.show(
                    call.argument<String>("status") ?: "",
                    call.argument<String>("text") ?: "",
                    OverlayMode.parse(call.argument<String>("mode")),
                )
                result.success(null)
            }
            "overlayLevel" -> {
                overlay.level((call.argument<Double>("level") ?: 0.0).toFloat())
                result.success(null)
            }
            "overlayHide" -> {
                overlay.hide()
                result.success(null)
            }
            "call" -> result.success(placeCall(call.argument<String>("number") ?: ""))
            "playPcm" -> {
                val bytes = call.argument<ByteArray>("pcm")
                val rate = call.argument<Int>("rate") ?: 22050
                if (bytes == null) result.success(false)
                else PcmPlayer.play(bytes, rate) { main.post { result.success(true) } }
            }
            "stopPcm" -> {
                PcmPlayer.stop()
                result.success(null)
            }
            "messages" -> result.success(recentMessages())
            "listenerEnabled" -> result.success(listenerEnabled())
            "openListenerSettings" -> result.success(
                start(Intent(Settings.ACTION_NOTIFICATION_LISTENER_SETTINGS)),
            )
            "features" -> result.success(
                mapOf(
                    "autoSms" to (BuildConfig.FLAVOR == "full"),
                    "lockScreen" to (BuildConfig.FLAVOR == "full"),
                ),
            )
            "composeSms" -> result.success(
                composeSms(call.argument<String>("number") ?: "", call.argument<String>("text") ?: ""),
            )
            "isIgnoringBattery" -> result.success(
                appContext.getSystemService(android.os.PowerManager::class.java)
                    .isIgnoringBatteryOptimizations(appContext.packageName),
            )
            "requestIgnoreBattery" -> result.success(
                // The direct dialog needs a permission that Google Play does not allow here.
                (BuildConfig.FLAVOR == "full" && start(
                    Intent(Settings.ACTION_REQUEST_IGNORE_BATTERY_OPTIMIZATIONS)
                        .setData(Uri.parse("package:" + appContext.packageName)),
                )) || openAppBattery(),
            )
            "adminActive" -> result.success(
                appContext.getSystemService(DevicePolicyManager::class.java).isAdminActive(adminComponent()),
            )
            "flashlight" -> result.success(flashlight(call.argument<Boolean>("on") ?: true))
            "openPanel" -> result.success(
                openPanel(call.argument<String>("kind") ?: "", call.argument<Boolean>("on") ?: true),
            )
            "automationEnabled" -> result.success(AutoService.isEnabled(appContext))
            // Waits until the accessibility helper has flipped the switch (true) or given up (false).
            "awaitAutomation" -> AutoService.awaitResult { ok -> main.post { result.success(ok) } }
            "openAutomationSettings" -> result.success(openAutomationSettings())
            "wakeScreen" -> result.success(wakeScreen())
            "otherAppRecording" -> result.success(otherAppRecording())
            "lock" -> result.success(lock())
            "requestAdmin" -> result.success(requestAdmin())
            "setAlarm" -> result.success(
                setAlarm(call.argument<Int>("hour") ?: 0, call.argument<Int>("minute") ?: 0),
            )
            "searchVideo" -> result.success(searchVideo(call.argument<String>("query") ?: ""))
            "openTelegramChat" -> result.success(
                openTelegramChat(call.argument<String>("number") ?: "", call.argument<String>("text") ?: ""),
            )
            "closeAllApps" -> result.success(closeAllApps())
            "lastLocation" -> result.success(lastLocation())
            "scheduleReminder" -> result.success(
                ReminderReceiver.schedule(
                    appContext,
                    (call.argument<Number>("at") ?: 0).toLong(),
                    call.argument<String>("text") ?: "",
                ) > 0,
            )
            "screenshot" -> result.success(AutoService.screenshot())
            "listApps" -> result.success(listApps())
            "openApp" -> result.success(openApp(call.argument<String>("package") ?: ""))
            "openCamera" -> result.success(openCamera(call.argument<Boolean>("video") ?: false))
            "sendSms" -> result.success(
                sendSms(
                    appContext,
                    call.argument<String>("number") ?: "",
                    call.argument<String>("text") ?: "",
                ),
            )
            "openBatterySettings" -> result.success(openAppBattery())
            else -> result.notImplemented()
        }
    }

    /**
     * This app's own info page (Battery -> Unrestricted). The system "not optimized" list opens
     * filtered to exempt apps only (Samsung shows "(0)"), so the user cannot find the app there.
     */
    private fun openAppBattery(): Boolean =
        start(
            Intent(Settings.ACTION_APPLICATION_DETAILS_SETTINGS)
                .setData(Uri.parse("package:" + appContext.packageName)),
        ) || start(Intent(Settings.ACTION_IGNORE_BATTERY_OPTIMIZATION_SETTINGS))

    /**
     * TelecomManager.placeCall works from a foreground service with the screen off, where
     * starting an ACTION_CALL activity would be blocked by Android's background-launch rules.
     */
    private fun placeCall(number: String): Boolean = dial(appContext, number)

    // Used by the debug-only receiver (see src/debug).
    fun debugOpen(context: Context, pkg: String): Boolean {
        appContext = context.applicationContext
        return openApp(pkg)
    }

    fun debugCamera(context: Context, video: Boolean): Boolean {
        appContext = context.applicationContext
        return openCamera(video)
    }

    fun debugApps(context: Context): String {
        appContext = context.applicationContext
        return listApps().joinToString { "${it["label"]}=${it["package"]}" }
    }

    private fun listenerEnabled(): Boolean =
        (Settings.Secure.getString(appContext.contentResolver, "enabled_notification_listeners") ?: "")
            .contains(appContext.packageName)

    /** Newest first; [kind] is "sms" for the default SMS app. */
    private fun recentMessages(): List<Map<String, Any>> {
        val sms = Telephony.Sms.getDefaultSmsPackage(appContext)
        return MessageStore.all().map {
            mapOf(
                "package" to it.packageName, "app" to it.appLabel, "sender" to it.sender,
                "text" to it.text, "time" to it.time, "isSms" to (it.packageName == sms),
            )
        }
    }

    /** Torch on/off; no permission needed. */
    fun debugFlash(context: Context, on: Boolean): Boolean {
        appContext = context.applicationContext
        return flashlight(on)
    }

    fun debugPanel(context: Context, kind: String): Boolean {
        appContext = context.applicationContext
        return openPanel(kind)
    }

    private fun flashlight(on: Boolean): Boolean = try {
        val cm = appContext.getSystemService(CameraManager::class.java)
        val id = cm.cameraIdList.firstOrNull {
            val c = cm.getCameraCharacteristics(it)
            c.get(CameraCharacteristics.FLASH_INFO_AVAILABLE) == true &&
                c.get(CameraCharacteristics.LENS_FACING) == CameraCharacteristics.LENS_FACING_BACK
        }
        if (id == null) false else { cm.setTorchMode(id, on); true }
    } catch (e: Exception) {
        false
    }

    /**
     * Android does not let ordinary apps switch these. With the accessibility helper on, the settings
     * page opens and the helper flips its switch and comes back; otherwise the system panel opens.
     */
    private fun openPanel(kind: String, on: Boolean = true): Boolean {
        if (AutoService.isEnabled(appContext)) {
            val task = when (kind) {
                "wifi", "bluetooth" -> AutoService.Task.Toggle(on)
                "hotspot" -> AutoService.Task.Toggle(on, AutoService.HOTSPOT_LABEL)
                "mobileData" -> AutoService.Task.Toggle(on, AutoService.DATA_LABEL)
                else -> null
            }
            val pages = when (kind) {
                "wifi" -> listOf(Intent(Settings.ACTION_WIFI_SETTINGS))
                "bluetooth" -> listOf(Intent(Settings.ACTION_BLUETOOTH_SETTINGS))
                "hotspot" -> listOf(Intent("com.android.settings.TETHER_SETTINGS"), Intent(Settings.ACTION_WIRELESS_SETTINGS))
                // Samsung keeps the switch on "Data usage", Pixel on the SIM page.
                "mobileData" -> listOf(
                    Intent(Settings.ACTION_DATA_USAGE_SETTINGS),
                    Intent(Settings.ACTION_DATA_ROAMING_SETTINGS),
                )
                else -> emptyList()
            }
            if (task != null) {
                AutoService.request(task)
                if (pages.any { start(it) }) return true
            }
        }
        val intents = when (kind) {
            "wifi" -> listOf(
                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) Intent(Settings.Panel.ACTION_WIFI)
                else Intent(Settings.ACTION_WIFI_SETTINGS),
            )
            "bluetooth" -> listOf(Intent(Settings.ACTION_BLUETOOTH_SETTINGS))
            "hotspot" -> listOf(Intent("com.android.settings.TETHER_SETTINGS"), Intent(Settings.ACTION_WIRELESS_SETTINGS))
            "mobileData" -> listOfNotNull(
                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) Intent(Settings.Panel.ACTION_INTERNET_CONNECTIVITY) else null,
                Intent(Settings.ACTION_DATA_ROAMING_SETTINGS),
            )
            else -> return false
        }
        return intents.any { start(it) }
    }

    private fun adminComponent() = ComponentName(appContext, LockAdminReceiver::class.java)

    /** "done", "needsAdmin" or "failed". */
    private fun lock(): String {
        val dpm = appContext.getSystemService(DevicePolicyManager::class.java)
        if (!dpm.isAdminActive(adminComponent())) return "needsAdmin"
        return try { dpm.lockNow(); "done" } catch (e: SecurityException) { "failed" }
    }

    /** Last position the system knows (coarse is enough for a city); null without permission. */
    @android.annotation.SuppressLint("MissingPermission")
    private fun lastLocation(): List<Double>? {
        val granted = appContext.checkSelfPermission(android.Manifest.permission.ACCESS_COARSE_LOCATION) ==
            android.content.pm.PackageManager.PERMISSION_GRANTED
        if (!granted) return null
        val lm = appContext.getSystemService(android.location.LocationManager::class.java)
        val best = lm.getProviders(true)
            .mapNotNull { runCatching { lm.getLastKnownLocation(it) }.getOrNull() }
            .maxByOrNull { it.time } ?: return null
        return listOf(best.latitude, best.longitude)
    }

    /** Sets the alarm in the clock app without showing it (the clock app rings it). */
    private fun setAlarm(hour: Int, minute: Int): Boolean = start(
        Intent(android.provider.AlarmClock.ACTION_SET_ALARM)
            .putExtra(android.provider.AlarmClock.EXTRA_HOUR, hour)
            .putExtra(android.provider.AlarmClock.EXTRA_MINUTES, minute)
            .putExtra(android.provider.AlarmClock.EXTRA_MESSAGE, "Koma Asist")
            .putExtra(android.provider.AlarmClock.EXTRA_SKIP_UI, true),
    )

    /**
     * Plays the song: YouTube's "play from search" (results with the first one ready), and with the
     * accessibility helper on, the first video is opened. Plain search results otherwise.
     */
    private fun searchVideo(query: String): Boolean {
        if (query.isBlank()) return false
        val auto = AutoService.isEnabled(appContext)
        if (auto) AutoService.request(AutoService.Task.YoutubePlay)
        val play = Intent(android.provider.MediaStore.INTENT_ACTION_MEDIA_PLAY_FROM_SEARCH)
            .setPackage("com.google.android.youtube")
            .putExtra(android.app.SearchManager.QUERY, query)
        if (start(play)) return true
        val app = Intent(Intent.ACTION_SEARCH).setPackage("com.google.android.youtube")
            .putExtra("query", query)
        if (start(app)) return true
        val url = "https://www.youtube.com/results?search_query=" + Uri.encode(query)
        return start(Intent(Intent.ACTION_VIEW, Uri.parse(url)))
    }

    /** Telegram's chat with that phone number, the text already typed; the user presses send. */
    private fun openTelegramChat(number: String, text: String): Boolean {
        val phone = number.filter { it.isDigit() }
        val uri = Uri.parse("tg://resolve?phone=" + phone + "&text=" + Uri.encode(text))
        // With the accessibility helper on, the send button is pressed once the text is in.
        if (AutoService.isEnabled(appContext)) AutoService.request(AutoService.Task.TelegramSend)
        for (pkg in listOf("org.telegram.messenger", "org.telegram.messenger.web", "org.thunderdog.challegram", "org.telegram.plus")) {
            if (start(Intent(Intent.ACTION_VIEW, uri).setPackage(pkg))) return true
        }
        return false
    }

    /** Stops the other apps' background processes and shows the home screen. Returns how many apps. */
    private fun closeAllApps(): Int {
        val am = appContext.getSystemService(Context.ACTIVITY_SERVICE) as android.app.ActivityManager
        val pm = appContext.packageManager
        val launcher = Intent(Intent.ACTION_MAIN).addCategory(Intent.CATEGORY_LAUNCHER)
        var n = 0
        for (info in pm.queryIntentActivities(launcher, 0)) {
            val pkg = info.activityInfo.packageName
            if (pkg == appContext.packageName) continue
            try {
                am.killBackgroundProcesses(pkg)
                n++
            } catch (e: Exception) {
            }
        }
        start(Intent(Intent.ACTION_MAIN).addCategory(Intent.CATEGORY_HOME))
        return n
    }

    private fun requestAdmin(): Boolean {
        val screen = foreground ?: return false
        return try {
            screen.startActivity(
                Intent(DevicePolicyManager.ACTION_ADD_DEVICE_ADMIN)
                    .putExtra(DevicePolicyManager.EXTRA_DEVICE_ADMIN, adminComponent()),
            )
            true
        } catch (e: Exception) {
            false
        }
    }

    /** Every app with a launcher icon: label and package name. */
    private fun listApps(): List<Map<String, String>> {
        val pm = appContext.packageManager
        val intent = Intent(Intent.ACTION_MAIN).addCategory(Intent.CATEGORY_LAUNCHER)
        return pm.queryIntentActivities(intent, 0)
            .map { mapOf("label" to it.loadLabel(pm).toString(), "package" to it.activityInfo.packageName) }
            .distinctBy { it["package"] }
    }

    private fun openApp(packageName: String): Boolean {
        val intent = appContext.packageManager.getLaunchIntentForPackage(packageName) ?: return false
        return start(intent)
    }

    /** The camera app, ready for a photo or a video (the user presses the shutter). */
    private fun openCamera(video: Boolean): Boolean {
        val action = if (video) MediaStore.ACTION_VIDEO_CAPTURE else MediaStore.ACTION_IMAGE_CAPTURE
        return start(Intent(action))
    }

    private fun start(intent: Intent): Boolean = try {
        askToUnlock()
        appContext.startActivity(intent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK))
        true
    } catch (e: Exception) {
        false
    }

    /** Over the lock screen another app can not show: ask for the fingerprint/PIN first. */
    private fun askToUnlock() {
        val km = appContext.getSystemService(android.app.KeyguardManager::class.java)
        val screen = foreground ?: return
        if (km.isKeyguardLocked) km.requestDismissKeyguard(screen, null)
    }

    /**
     * "Hey Jimi" heard while the screen is off or locked: light the screen and show the assistant
     * over the lock screen, so the user sees it is listening. Nothing to do when the phone is in use
     * (the small card over other apps shows it then).
     */
    private fun wakeScreen(): Boolean {
        val pm = appContext.getSystemService(android.os.PowerManager::class.java)
        val km = appContext.getSystemService(android.app.KeyguardManager::class.java)
        if (pm.isInteractive && !km.isKeyguardLocked) return false
        @Suppress("DEPRECATION")
        val lock = pm.newWakeLock(
            android.os.PowerManager.SCREEN_BRIGHT_WAKE_LOCK or android.os.PowerManager.ACQUIRE_CAUSES_WAKEUP,
            "yordamchi:wake",
        )
        lock.acquire(8_000)
        return try {
            appContext.startActivity(
                Intent(appContext, MainActivity::class.java)
                    .putExtra(MainActivity.EXTRA_FROM_WAKE, true)
                    .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_SINGLE_TOP),
            )
            true
        } catch (e: Exception) {
            false
        }
    }

    /**
     * Someone else holds the microphone: Android lists every recording (others anonymised) and marks
     * the ones it silences. Ours is the silenced one, so any recording that is NOT silenced is another
     * app's (a call, a voice message): it has priority and must not be disturbed.
     */
    private fun otherAppRecording(): Boolean {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.Q) return false
        val am = appContext.getSystemService(android.media.AudioManager::class.java)
        if (am.mode == android.media.AudioManager.MODE_IN_CALL ||
            am.mode == android.media.AudioManager.MODE_IN_COMMUNICATION
        ) return true
        return am.activeRecordingConfigurations.any { !it.isClientSilenced }
    }

    /** The system's accessibility list, where the user turns the helper on. */
    private fun openAutomationSettings(): Boolean {
        val me = android.content.ComponentName(appContext, AutoService::class.java).flattenToString()
        val intent = Intent(Settings.ACTION_ACCESSIBILITY_SETTINGS)
            .putExtra(":settings:fragment_args_key", me)
            .putExtra(":settings:show_fragment_args", android.os.Bundle().apply {
                putString(":settings:fragment_args_key", me)
            })
        return start(intent)
    }

    /** Opens the SMS app with the number and the text filled in; the user presses "send". */
    private fun composeSms(number: String, text: String): Boolean =
        start(
            Intent(Intent.ACTION_SENDTO, Uri.fromParts("smsto", number, null))
                .putExtra("sms_body", text),
        )

    /** Sends a text (split into parts when long); false when SEND_SMS is missing or the number is empty. */
    fun sendSms(context: Context, number: String, text: String): Boolean {
        if (number.isBlank() || text.isBlank()) return false
        return try {
            val manager = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
                context.getSystemService(SmsManager::class.java)
            } else {
                @Suppress("DEPRECATION") SmsManager.getDefault()
            }
            val parts = manager.divideMessage(text)
            if (parts.size > 1) {
                manager.sendMultipartTextMessage(number, null, parts, null, null)
            } else {
                manager.sendTextMessage(number, null, text, null, null)
            }
            true
        } catch (e: SecurityException) {
            false
        } catch (e: RuntimeException) {
            false
        }
    }

    /** Places the call; false if the number is empty or CALL_PHONE is missing. */
    fun dial(context: Context, number: String): Boolean {
        if (number.isBlank()) return false
        return try {
            val uri = Uri.fromParts("tel", number, null)
            context.getSystemService(TelecomManager::class.java).placeCall(uri, null)
            true
        } catch (e: SecurityException) {
            false
        }
    }
}
