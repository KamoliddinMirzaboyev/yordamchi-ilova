package uz.yordamchi.yordamchi

import android.app.admin.DevicePolicyManager
import android.content.ComponentName
import android.content.Context
import android.hardware.camera2.CameraCharacteristics
import android.hardware.camera2.CameraManager
import android.content.Intent
import android.media.AudioManager
import android.media.ToneGenerator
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
            "beep" -> {
                beep(call.argument<String>("kind") ?: "start")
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
                )) || start(Intent(Settings.ACTION_IGNORE_BATTERY_OPTIMIZATION_SETTINGS)),
            )
            "adminActive" -> result.success(
                appContext.getSystemService(DevicePolicyManager::class.java).isAdminActive(adminComponent()),
            )
            "flashlight" -> result.success(flashlight(call.argument<Boolean>("on") ?: true))
            "openPanel" -> result.success(openPanel(call.argument<String>("kind") ?: ""))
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
            "openBatterySettings" -> {
                // The list of apps; no special permission needed (unlike asking for the exemption directly).
                val intent = Intent(Settings.ACTION_IGNORE_BATTERY_OPTIMIZATION_SETTINGS)
                    .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                appContext.startActivity(intent)
                result.success(null)
            }
            else -> result.notImplemented()
        }
    }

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

    /** Android does not let ordinary apps switch these: open the system panel instead. */
    private fun openPanel(kind: String): Boolean {
        val intent = when (kind) {
            "wifi" -> if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) Intent(Settings.Panel.ACTION_WIFI)
                      else Intent(Settings.ACTION_WIFI_SETTINGS)
            "bluetooth" -> Intent(Settings.ACTION_BLUETOOTH_SETTINGS)
            "hotspot" -> Intent("com.android.settings.TETHER_SETTINGS")
            else -> return false
        }
        return start(intent) || (kind == "hotspot" && start(Intent(Settings.ACTION_WIRELESS_SETTINGS)))
    }

    private fun adminComponent() = ComponentName(appContext, LockAdminReceiver::class.java)

    /** "done", "needsAdmin" or "failed". */
    private fun lock(): String {
        val dpm = appContext.getSystemService(DevicePolicyManager::class.java)
        if (!dpm.isAdminActive(adminComponent())) return "needsAdmin"
        return try { dpm.lockNow(); "done" } catch (e: SecurityException) { "failed" }
    }

    /** Sets the alarm in the clock app without showing it (the clock app rings it). */
    private fun setAlarm(hour: Int, minute: Int): Boolean = start(
        Intent(android.provider.AlarmClock.ACTION_SET_ALARM)
            .putExtra(android.provider.AlarmClock.EXTRA_HOUR, hour)
            .putExtra(android.provider.AlarmClock.EXTRA_MINUTES, minute)
            .putExtra(android.provider.AlarmClock.EXTRA_MESSAGE, "Yordamchi")
            .putExtra(android.provider.AlarmClock.EXTRA_SKIP_UI, true),
    )

    /** YouTube's search results for the words (the YouTube app, or the browser if it is missing). */
    private fun searchVideo(query: String): Boolean {
        if (query.isBlank()) return false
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
        appContext.startActivity(intent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK))
        true
    } catch (e: Exception) {
        false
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

    private fun beep(kind: String) {
        val tone = when (kind) {
            "done" -> ToneGenerator.TONE_PROP_ACK
            "error" -> ToneGenerator.TONE_PROP_NACK
            else -> ToneGenerator.TONE_PROP_BEEP
        }
        try {
            val generator = ToneGenerator(AudioManager.STREAM_NOTIFICATION, 80)
            generator.startTone(tone, 150)
            main.postDelayed({ generator.release() }, 400)
        } catch (_: RuntimeException) {
            // No audio output available right now; the notification text still shows the state.
        }
    }
}
