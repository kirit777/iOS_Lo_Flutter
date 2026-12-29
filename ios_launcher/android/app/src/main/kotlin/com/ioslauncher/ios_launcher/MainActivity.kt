package com.ioslauncher.ios_launcher

import android.app.KeyguardManager
import android.app.role.RoleManager
import android.bluetooth.BluetoothManager
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.content.IntentFilter
import android.content.pm.PackageManager
import android.graphics.Bitmap
import android.graphics.Canvas
import android.graphics.Color
import android.graphics.drawable.Drawable
import android.hardware.camera2.CameraCharacteristics
import android.hardware.camera2.CameraManager
import android.media.AudioManager
import android.net.Uri
import android.net.wifi.WifiManager
import android.os.BatteryManager
import android.os.Build
import android.os.Bundle
import android.os.Handler
import android.os.Looper
import android.provider.Settings
import android.view.View
import android.view.WindowInsets
import android.view.WindowInsetsController
import android.view.WindowManager
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodChannel
import java.io.ByteArrayOutputStream
import java.util.concurrent.Executors

typealias AppEntry = Map<String, Any>

class MainActivity : FlutterActivity() {
    companion object {
        @Volatile
        var isInForeground: Boolean = false

        @Volatile
        var isLockScreenOpen: Boolean = false

        @Volatile
        private var activeInstance: MainActivity? = null

        fun tryDeliverShadeDirectly(target: String): Boolean {
            val inst = activeInstance ?: return false
            if (!isInForeground) return false
            inst.deliverShadeEvent(target)
            return true
        }
    }

    private val channelName = "com.ioslauncher/native"
    private val notifEventChannelName = "com.ioslauncher/notifications"
    private val mediaEventChannelName = "com.ioslauncher/media"
    private val shadeEventChannelName = "com.ioslauncher/shade"
    private val voiceEventChannelName = "com.ioslauncher/voice"

    private val executor = Executors.newSingleThreadExecutor()
    private val mainHandler = Handler(Looper.getMainLooper())
    private var torchEnabled = false
    private var hideSystemStatusBar = true
    private lateinit var dataBridge: IosDataBridge

    private var notifSink: EventChannel.EventSink? = null
    private var mediaSink: EventChannel.EventSink? = null
    private var shadeSink: EventChannel.EventSink? = null
    private var voiceSink: EventChannel.EventSink? = null
    private var voiceEngine: IosVoiceEngine? = null
    private var pendingShadeAction: String? = null

    private val notifCallback: () -> Unit = {
        mainHandler.post {
            notifSink?.success(buildNotificationEvent())
        }
    }

    private val mediaCallback: (MediaMap) -> Unit = { state ->
        mainHandler.post {
            mediaSink?.success(state)
        }
    }

    private val rehideRunnable = Runnable {
        if (hideSystemStatusBar && isInForeground) {
            applySystemBarVisibility()
        }
    }

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        activeInstance = this
        dataBridge = IosDataBridge(this)
        voiceEngine = IosVoiceEngine(this) { ev ->
            mainHandler.post { voiceSink?.success(ev) }
        }
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O_MR1) {
            setShowWhenLocked(true)
            setTurnScreenOn(true)
            val km = getSystemService(Context.KEYGUARD_SERVICE) as? KeyguardManager
            if (km != null && !km.isKeyguardSecure) {
                km.requestDismissKeyguard(this, null)
            }
        }
        configureDisplayCutoutAndBars()
        handleIncomingShadeIntent(intent)
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        setIntent(intent)
        handleIncomingShadeIntent(intent)
    }

    override fun onResume() {
        super.onResume()
        activeInstance = this
        isInForeground = true
        applySystemBarVisibility()
        IosNotificationListener.instance?.refreshFromSystem()
        IosMediaSessionBridge.get(this).refreshActiveSession()
        voiceEngine?.resumeFromBackground()
    }

    override fun onPause() {
        isInForeground = false
        mainHandler.removeCallbacks(rehideRunnable)
        voiceEngine?.pauseForBackground()
        super.onPause()
    }

    override fun onDestroy() {
        if (activeInstance == this) activeInstance = null
        mainHandler.removeCallbacks(rehideRunnable)
        voiceEngine?.destroy()
        super.onDestroy()
    }

    override fun onWindowFocusChanged(hasFocus: Boolean) {
        super.onWindowFocusChanged(hasFocus)
        if (hasFocus) {
            applySystemBarVisibility()
        }
    }

    private fun handleIncomingShadeIntent(intent: Intent?) {
        val target = intent?.getStringExtra(IosOverlayService.EXTRA_OPEN_SHADE)
        if (!target.isNullOrEmpty()) {
            intent.removeExtra(IosOverlayService.EXTRA_OPEN_SHADE)
            deliverShadeEvent(target)
        }
    }

    fun deliverShadeEvent(target: String) {
        mainHandler.post {
            val sink = shadeSink
            if (sink != null) {
                sink.success(target)
            } else {
                pendingShadeAction = target
            }
        }
    }

    private fun configureDisplayCutoutAndBars() {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) {
            window.attributes.layoutInDisplayCutoutMode =
                WindowManager.LayoutParams.LAYOUT_IN_DISPLAY_CUTOUT_MODE_SHORT_EDGES
        }
        window.statusBarColor = Color.TRANSPARENT
        window.navigationBarColor = Color.TRANSPARENT
        window.decorView.setOnApplyWindowInsetsListener { v, insets ->
            if (hideSystemStatusBar && Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) {
                if (insets.isVisible(WindowInsets.Type.statusBars())) {
                    mainHandler.removeCallbacks(rehideRunnable)
                    mainHandler.postDelayed(rehideRunnable, 120)
                }
            }
            v.onApplyWindowInsets(insets)
        }
        applySystemBarVisibility()
    }

    private fun applySystemBarVisibility() {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) {
            window.setDecorFitsSystemWindows(false)
            val controller = window.insetsController ?: return
            if (hideSystemStatusBar) {
                controller.hide(WindowInsets.Type.statusBars())
                controller.systemBarsBehavior =
                    WindowInsetsController.BEHAVIOR_SHOW_TRANSIENT_BARS_BY_SWIPE
            } else {
                controller.show(WindowInsets.Type.statusBars())
            }
        } else {
            @Suppress("DEPRECATION")
            val flags = if (hideSystemStatusBar) {
                View.SYSTEM_UI_FLAG_LAYOUT_STABLE or
                    View.SYSTEM_UI_FLAG_LAYOUT_FULLSCREEN or
                    View.SYSTEM_UI_FLAG_FULLSCREEN or
                    View.SYSTEM_UI_FLAG_IMMERSIVE_STICKY
            } else {
                View.SYSTEM_UI_FLAG_LAYOUT_STABLE or
                    View.SYSTEM_UI_FLAG_LAYOUT_FULLSCREEN
            }
            @Suppress("DEPRECATION")
            window.decorView.systemUiVisibility = flags
        }
    }

    private fun buildNotificationEvent(): HashMap<String, Any> {
        val map = HashMap<String, Any>()
        map["notifications"] = IosNotificationListener.getSnapshot()
        map["badges"] = IosNotificationListener.getBadgeCounts()
        return map
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        val messenger = flutterEngine.dartExecutor.binaryMessenger

        EventChannel(messenger, notifEventChannelName)
            .setStreamHandler(object : EventChannel.StreamHandler {
                override fun onListen(arguments: Any?, events: EventChannel.EventSink?) {
                    notifSink = events
                    IosNotificationListener.addUpdateListener(notifCallback)
                    IosNotificationListener.instance?.refreshFromSystem()
                    events?.success(buildNotificationEvent())
                }

                override fun onCancel(arguments: Any?) {
                    IosNotificationListener.removeUpdateListener(notifCallback)
                    notifSink = null
                }
            })

        EventChannel(messenger, mediaEventChannelName)
            .setStreamHandler(object : EventChannel.StreamHandler {
                override fun onListen(arguments: Any?, events: EventChannel.EventSink?) {
                    mediaSink = events
                    IosMediaSessionBridge.get(this@MainActivity).addListener(mediaCallback)
                }

                override fun onCancel(arguments: Any?) {
                    IosMediaSessionBridge.get(this@MainActivity).removeListener(mediaCallback)
                    mediaSink = null
                }
            })

        EventChannel(messenger, shadeEventChannelName)
            .setStreamHandler(object : EventChannel.StreamHandler {
                override fun onListen(arguments: Any?, events: EventChannel.EventSink?) {
                    shadeSink = events
                    val queued = pendingShadeAction
                    if (queued != null) {
                        pendingShadeAction = null
                        events?.success(queued)
                    }
                }

                override fun onCancel(arguments: Any?) {
                    shadeSink = null
                }
            })

        EventChannel(messenger, voiceEventChannelName)
            .setStreamHandler(object : EventChannel.StreamHandler {
                override fun onListen(arguments: Any?, events: EventChannel.EventSink?) {
                    voiceSink = events
                }

                override fun onCancel(arguments: Any?) {
                    voiceSink = null
                }
            })

        MethodChannel(messenger, channelName)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "setLockScreenOpen" -> {
                        isLockScreenOpen = call.argument<Boolean>("open") ?: false
                        result.success(true)
                    }
                    "openSecuritySettings" -> {
                        openSecuritySettings()
                        result.success(true)
                    }
                    "canDrawOverlays" -> result.success(canDrawOverlays())
                    "openOverlaySettings" -> {
                        openOverlaySettings()
                        result.success(true)
                    }
                    "startOverlayService" -> {
                        val cc = call.argument<Boolean>("controlCenter") ?: true
                        val nc = call.argument<Boolean>("notificationCenter") ?: true
                        val di = call.argument<Boolean>("dynamicIsland") ?: true
                        val ls = call.argument<Boolean>("lockScreen") ?: true
                        result.success(startOverlayService(cc, nc, di, ls))
                    }
                    "stopOverlayService" -> {
                        stopService(Intent(this, IosOverlayService::class.java))
                        result.success(true)
                    }
                    "isOverlayServiceRunning" -> result.success(IosOverlayService.isRunning)
                    "getMediaState" -> {
                        val bridge = IosMediaSessionBridge.get(this)
                        bridge.refreshActiveSession()
                        result.success(bridge.buildStateSnapshot())
                    }
                    "mediaPlayPause" -> result.success(IosMediaSessionBridge.get(this).playPause())
                    "mediaNext" -> result.success(IosMediaSessionBridge.get(this).next())
                    "mediaPrevious" -> result.success(IosMediaSessionBridge.get(this).previous())
                    "openMediaApp" -> result.success(IosMediaSessionBridge.get(this).openActiveMediaApp())
                    "hasUsageStatsPermission" -> result.success(dataBridge.hasUsageStatsPermission())
                    "openUsageStatsSettings" -> {
                        dataBridge.openUsageStatsSettings()
                        result.success(true)
                    }
                    "openInternetPanel" -> {
                        dataBridge.openInternetPanel()
                        result.success(true)
                    }
                    "dismissRecentApp" -> {
                        val pkg = call.argument<String>("packageName")
                        if (pkg != null) dataBridge.dismissRecentApp(pkg)
                        result.success(true)
                    }
                    "getRecentApps" -> executor.execute {
                        val data = dataBridge.getRecentApps()
                        mainHandler.post { result.success(data) }
                    }
                    "getDeviceInfo" -> result.success(dataBridge.getDeviceInfo())
                    "dispatchMediaKey" -> {
                        val action = call.argument<String>("action") ?: "play_pause"
                        val bridge = IosMediaSessionBridge.get(this)
                        val ok = when (action) {
                            "next" -> bridge.next()
                            "previous" -> bridge.previous()
                            else -> bridge.playPause()
                        }
                        result.success(ok)
                    }
                    "getContacts" -> executor.execute {
                        val data = dataBridge.getContacts()
                        mainHandler.post { result.success(data) }
                    }
                    "getCallLogs" -> executor.execute {
                        val data = dataBridge.getCallLogs()
                        mainHandler.post { result.success(data) }
                    }
                    "placePhoneCall" -> {
                        val number = call.argument<String>("number") ?: ""
                        val direct = call.argument<Boolean>("direct") ?: false
                        result.success(dataBridge.placePhoneCall(number, direct))
                    }
                    "getSmsMessages" -> executor.execute {
                        val data = dataBridge.getSmsMessages()
                        mainHandler.post { result.success(data) }
                    }
                    "sendSms" -> {
                        val address = call.argument<String>("address") ?: ""
                        val body = call.argument<String>("body") ?: ""
                        result.success(dataBridge.sendSms(address, body))
                    }
                    "getDevicePhotos" -> executor.execute {
                        val data = dataBridge.getDevicePhotos()
                        mainHandler.post { result.success(data) }
                    }
                    "savePhotoToGallery" -> {
                        val filePath = call.argument<String>("filePath") ?: ""
                        executor.execute {
                            val ok = dataBridge.savePhotoToGallery(filePath)
                            mainHandler.post { result.success(ok) }
                        }
                    }
                    "setSystemAlarm" -> {
                        val hour = call.argument<Int>("hour") ?: 7
                        val minute = call.argument<Int>("minute") ?: 0
                        val label = call.argument<String>("label") ?: "Alarm"
                        result.success(dataBridge.setSystemAlarm(hour, minute, label))
                    }
                    "configureVoice" -> {
                        val wake = call.argument<String>("wakeWord") ?: "siri"
                        val always = call.argument<Boolean>("alwaysListen") ?: false
                        val rate = (call.argument<Double>("speechRate") ?: 1.04).toFloat()
                        val pitch = (call.argument<Double>("pitch") ?: 1.0).toFloat()
                        voiceEngine?.configure(wake, always, rate, pitch)
                        result.success(true)
                    }
                    "startVoiceCommand" -> {
                        voiceEngine?.startActiveCommand()
                        result.success(true)
                    }
                    "stopVoiceListening" -> {
                        voiceEngine?.stopAllListening()
                        result.success(true)
                    }
                    "speakText" -> {
                        val text = call.argument<String>("text") ?: ""
                        val listenAfter = call.argument<Boolean>("listenAfter") ?: false
                        voiceEngine?.speak(text, listenAfter)
                        result.success(true)
                    }
                    "stopSpeaking" -> {
                        voiceEngine?.stopSpeaking()
                        result.success(true)
                    }
                    "isAccessibilityEnabled" -> result.success(IosJarvisAccessibilityService.isConnected())
                    "openAccessibilitySettings" -> {
                        try {
                            startActivity(Intent(Settings.ACTION_ACCESSIBILITY_SETTINGS).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK))
                        } catch (_: Exception) {}
                        result.success(true)
                    }
                    "performGlobalAction" -> {
                        val action = call.argument<String>("action") ?: ""
                        result.success(IosJarvisAccessibilityService.performAction(action))
                    }
                    "setSystemTimer" -> {
                        val secs = call.argument<Int>("seconds") ?: 60
                        val label = call.argument<String>("label") ?: "Timer"
                        result.success(dataBridge.setSystemTimer(secs, label))
                    }
                    "openWebSearch" -> {
                        val query = call.argument<String>("query") ?: ""
                        val engine = call.argument<String>("engine") ?: "google"
                        result.success(dataBridge.openWebSearch(query, engine))
                    }
                    "isDefaultLauncher" -> result.success(isDefaultLauncher())
                    "requestDefaultLauncher" -> {
                        requestDefaultLauncher()
                        result.success(true)
                    }
                    "setHideSystemStatusBar" -> {
                        hideSystemStatusBar = call.argument<Boolean>("hide") ?: true
                        applySystemBarVisibility()
                        result.success(true)
                    }
                    "isNotificationListenerEnabled" -> result.success(isNotificationListenerEnabled())
                    "openNotificationListenerSettings" -> {
                        openNotificationListenerSettings()
                        result.success(true)
                    }
                    "canWriteSettings" -> result.success(canWriteSettings())
                    "openWriteSettings" -> {
                        openWriteSettings()
                        result.success(true)
                    }
                    "getActiveNotifications" -> {
                        IosNotificationListener.instance?.refreshFromSystem()
                        result.success(buildNotificationEvent())
                    }
                    "dismissNotification" -> {
                        val key = call.argument<String>("key")
                        if (key != null) IosNotificationListener.dismissByKey(key)
                        result.success(true)
                    }
                    "dismissAllNotifications" -> {
                        IosNotificationListener.dismissAll()
                        result.success(true)
                    }
                    "openNotification" -> {
                        val key = call.argument<String>("key")
                        result.success(if (key != null) IosNotificationListener.openNotificationByKey(key) else false)
                    }
                    "getInstalledApps" -> fetchInstalledApps(result)
                    "launchApp" -> {
                        val pkg = call.argument<String>("packageName")
                        result.success(if (pkg != null) launchApp(pkg) else false)
                    }
                    "openAppInfo" -> {
                        val pkg = call.argument<String>("packageName")
                        if (pkg != null) openAppInfo(pkg)
                        result.success(true)
                    }
                    "uninstallApp" -> {
                        val pkg = call.argument<String>("packageName")
                        if (pkg != null) uninstallApp(pkg)
                        result.success(true)
                    }
                    "toggleTorch" -> {
                        val enable = call.argument<Boolean>("enable") ?: !torchEnabled
                        result.success(setTorch(enable))
                    }
                    "getBatteryInfo" -> result.success(getBatteryInfo())
                    "getHardwareState" -> result.success(getHardwareState())
                    "getVolume" -> result.success(getVolume())
                    "setVolume" -> {
                        val value = call.argument<Double>("value") ?: 0.5
                        setVolume(value)
                        result.success(true)
                    }
                    "getSystemBrightness" -> result.success(getSystemBrightness())
                    "setSystemBrightness" -> {
                        val value = call.argument<Double>("value") ?: 0.5
                        result.success(setSystemBrightness(value))
                    }
                    "setAutoRotate" -> {
                        val enable = call.argument<Boolean>("enable") ?: false
                        result.success(setAutoRotate(enable))
                    }
                    "toggleSilentMode" -> result.success(toggleSilentMode())
                    "openSystemSettings" -> {
                        val target = call.argument<String>("target") ?: "general"
                        openSystemSettings(target)
                        result.success(true)
                    }
                    else -> result.notImplemented()
                }
            }
    }

    private fun openSecuritySettings() {
        try {
            startActivity(Intent(Settings.ACTION_SECURITY_SETTINGS).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK))
        } catch (_: Exception) {
            startActivity(Intent(Settings.ACTION_SETTINGS).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK))
        }
    }

    private fun canDrawOverlays(): Boolean {
        return if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
            Settings.canDrawOverlays(this)
        } else {
            true
        }
    }

    private fun openOverlaySettings() {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
            try {
                val intent = Intent(Settings.ACTION_MANAGE_OVERLAY_PERMISSION).apply {
                    data = Uri.parse("package:$packageName")
                    addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                }
                startActivity(intent)
            } catch (_: Exception) {
                startActivity(Intent(Settings.ACTION_SETTINGS).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK))
            }
        }
    }

    private fun startOverlayService(
        controlCenter: Boolean,
        notificationCenter: Boolean,
        dynamicIsland: Boolean,
        lockScreen: Boolean
    ): Boolean {
        if (!canDrawOverlays()) return false
        return try {
            val intent = Intent(this, IosOverlayService::class.java).apply {
                putExtra(IosOverlayService.EXTRA_CONTROL_CENTER, controlCenter)
                putExtra(IosOverlayService.EXTRA_NOTIFICATION_CENTER, notificationCenter)
                putExtra(IosOverlayService.EXTRA_DYNAMIC_ISLAND, dynamicIsland)
                putExtra(IosOverlayService.EXTRA_LOCK_SCREEN, lockScreen)
            }
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                startForegroundService(intent)
            } else {
                startService(intent)
            }
            true
        } catch (_: Exception) {
            false
        }
    }

    private fun isDefaultLauncher(): Boolean {
        return if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            val roleManager = getSystemService(RoleManager::class.java)
            roleManager?.isRoleHeld(RoleManager.ROLE_HOME) ?: false
        } else {
            val intent = Intent(Intent.ACTION_MAIN).apply {
                addCategory(Intent.CATEGORY_HOME)
            }
            val resolveInfo = packageManager.resolveActivity(
                intent,
                PackageManager.MATCH_DEFAULT_ONLY
            )
            resolveInfo?.activityInfo?.packageName == packageName
        }
    }

    @Suppress("DEPRECATION")
    private fun requestDefaultLauncher() {
        try {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
                val roleManager = getSystemService(RoleManager::class.java)
                if (roleManager != null &&
                    roleManager.isRoleAvailable(RoleManager.ROLE_HOME) &&
                    !roleManager.isRoleHeld(RoleManager.ROLE_HOME)
                ) {
                    val intent = roleManager.createRequestRoleIntent(RoleManager.ROLE_HOME)
                    startActivityForResult(intent, 1001)
                    return
                }
            }
            startActivity(Intent(Settings.ACTION_HOME_SETTINGS))
        } catch (_: Exception) {
            startActivity(Intent(Settings.ACTION_SETTINGS))
        }
    }

    private fun isNotificationListenerEnabled(): Boolean {
        val enabledListeners = Settings.Secure.getString(
            contentResolver,
            "enabled_notification_listeners"
        ) ?: return false
        val expected = ComponentName(this, IosNotificationListener::class.java).flattenToString()
        return enabledListeners.contains(expected) || enabledListeners.contains(packageName)
    }

    private fun openNotificationListenerSettings() {
        try {
            startActivity(
                Intent(Settings.ACTION_NOTIFICATION_LISTENER_SETTINGS)
                    .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
            )
        } catch (_: Exception) {
            startActivity(Intent(Settings.ACTION_SETTINGS).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK))
        }
    }

    private fun canWriteSettings(): Boolean {
        return if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
            Settings.System.canWrite(this)
        } else {
            true
        }
    }

    private fun openWriteSettings() {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
            try {
                val intent = Intent(Settings.ACTION_MANAGE_WRITE_SETTINGS).apply {
                    data = Uri.parse("package:$packageName")
                    addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                }
                startActivity(intent)
            } catch (_: Exception) {
                startActivity(Intent(Settings.ACTION_SETTINGS).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK))
            }
        }
    }

    private fun fetchInstalledApps(result: MethodChannel.Result) {
        executor.execute {
            try {
                val pm = packageManager
                val intent = Intent(Intent.ACTION_MAIN, null).apply {
                    addCategory(Intent.CATEGORY_LAUNCHER)
                }
                val resolved = pm.queryIntentActivities(intent, 0)
                val seen = HashSet<String>()
                val appList = ArrayList<AppEntry>()

                for (info in resolved) {
                    val pkg = info.activityInfo.packageName ?: continue
                    if (pkg == packageName || !seen.add(pkg)) continue

                    val name = info.loadLabel(pm)?.toString()?.trim().orEmpty()
                    if (name.isEmpty()) continue

                    val iconBytes = try {
                        drawableToBytes(info.loadIcon(pm))
                    } catch (_: Exception) {
                        ByteArray(0)
                    }

                    appList.add(
                        mapOf(
                            "name" to name,
                            "packageName" to pkg,
                            "icon" to iconBytes
                        )
                    )
                }

                appList.sortBy { (it["name"] as? String).orEmpty().lowercase() }
                mainHandler.post { result.success(appList) }
            } catch (e: Exception) {
                mainHandler.post { result.error("APP_LOAD_ERROR", e.message, null) }
            }
        }
    }

    private fun drawableToBytes(drawable: Drawable): ByteArray {
        val size = 160
        val bitmap = Bitmap.createBitmap(size, size, Bitmap.Config.ARGB_8888)
        val canvas = Canvas(bitmap)
        drawable.setBounds(0, 0, size, size)
        drawable.draw(canvas)
        val stream = ByteArrayOutputStream()
        bitmap.compress(Bitmap.CompressFormat.PNG, 92, stream)
        bitmap.recycle()
        return stream.toByteArray()
    }

    private fun launchApp(pkg: String): Boolean {
        val intent = packageManager.getLaunchIntentForPackage(pkg) ?: return false
        intent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
        startActivity(intent)
        return true
    }

    private fun openAppInfo(pkg: String) {
        val intent = Intent(Settings.ACTION_APPLICATION_DETAILS_SETTINGS).apply {
            data = Uri.parse("package:$pkg")
            addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
        }
        startActivity(intent)
    }

    private fun uninstallApp(pkg: String) {
        val intent = Intent(Intent.ACTION_DELETE).apply {
            data = Uri.parse("package:$pkg")
            addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
        }
        startActivity(intent)
    }

    private fun setTorch(enable: Boolean): Boolean {
        return try {
            val cm = getSystemService(Context.CAMERA_SERVICE) as CameraManager
            val cameraId = cm.cameraIdList.firstOrNull { id ->
                val chars = cm.getCameraCharacteristics(id)
                val hasFlash = chars.get(CameraCharacteristics.FLASH_INFO_AVAILABLE) == true
                val facing = chars.get(CameraCharacteristics.LENS_FACING)
                hasFlash && facing == CameraCharacteristics.LENS_FACING_BACK
            } ?: return false
            cm.setTorchMode(cameraId, enable)
            torchEnabled = enable
            torchEnabled
        } catch (_: Exception) {
            false
        }
    }

    private fun getBatteryInfo(): Map<String, Any> {
        val bm = getSystemService(Context.BATTERY_SERVICE) as BatteryManager
        val level = bm.getIntProperty(BatteryManager.BATTERY_PROPERTY_CAPACITY).coerceIn(0, 100)
        val batteryIntent = registerReceiver(null, IntentFilter(Intent.ACTION_BATTERY_CHANGED))
        val status = batteryIntent?.getIntExtra(BatteryManager.EXTRA_STATUS, -1) ?: -1
        val isCharging = status == BatteryManager.BATTERY_STATUS_CHARGING ||
            status == BatteryManager.BATTERY_STATUS_FULL
        return mapOf("level" to level, "isCharging" to isCharging)
    }

    private fun getHardwareState(): HashMap<String, Any> {
        val state = HashMap<String, Any>()
        val wifiEnabled = try {
            val wm = applicationContext.getSystemService(Context.WIFI_SERVICE) as? WifiManager
            wm?.isWifiEnabled ?: false
        } catch (_: Exception) { false }

        val btEnabled = try {
            val bm = getSystemService(Context.BLUETOOTH_SERVICE) as? BluetoothManager
            bm?.adapter?.isEnabled ?: false
        } catch (_: Exception) { false }

        val airplaneOn = try {
            Settings.Global.getInt(contentResolver, Settings.Global.AIRPLANE_MODE_ON, 0) != 0
        } catch (_: Exception) { false }

        val autoRotate = try {
            Settings.System.getInt(contentResolver, Settings.System.ACCELEROMETER_ROTATION, 0) != 0
        } catch (_: Exception) { false }

        val audio = getSystemService(Context.AUDIO_SERVICE) as AudioManager
        val isSilent = audio.ringerMode != AudioManager.RINGER_MODE_NORMAL

        state["wifi"] = wifiEnabled
        state["bluetooth"] = btEnabled
        state["airplane"] = airplaneOn
        state["autoRotate"] = autoRotate
        state["silent"] = isSilent
        state["brightness"] = getSystemBrightness()
        state["volume"] = getVolume()
        state["canWriteSettings"] = canWriteSettings()
        state["notifListenerEnabled"] = isNotificationListenerEnabled()
        state["usageStatsEnabled"] = dataBridge.hasUsageStatsPermission()
        return state
    }

    private fun getVolume(): Double {
        val audio = getSystemService(Context.AUDIO_SERVICE) as AudioManager
        val max = audio.getStreamMaxVolume(AudioManager.STREAM_MUSIC).coerceAtLeast(1)
        val current = audio.getStreamVolume(AudioManager.STREAM_MUSIC)
        return current.toDouble() / max.toDouble()
    }

    private fun setVolume(value: Double) {
        val audio = getSystemService(Context.AUDIO_SERVICE) as AudioManager
        val max = audio.getStreamMaxVolume(AudioManager.STREAM_MUSIC).coerceAtLeast(1)
        val target = (value.coerceIn(0.0, 1.0) * max).toInt()
        audio.setStreamVolume(AudioManager.STREAM_MUSIC, target, 0)
    }

    private fun getSystemBrightness(): Double {
        return try {
            val raw = Settings.System.getInt(contentResolver, Settings.System.SCREEN_BRIGHTNESS, 160)
            (raw.toDouble() / 255.0).coerceIn(0.05, 1.0)
        } catch (_: Exception) {
            0.7
        }
    }

    private fun setSystemBrightness(value: Double): Boolean {
        val clamped = value.coerceIn(0.05, 1.0)
        val lp = window.attributes
        lp.screenBrightness = clamped.toFloat()
        window.attributes = lp
        if (!canWriteSettings()) return false
        return try {
            Settings.System.putInt(
                contentResolver,
                Settings.System.SCREEN_BRIGHTNESS_MODE,
                Settings.System.SCREEN_BRIGHTNESS_MODE_MANUAL
            )
            Settings.System.putInt(
                contentResolver,
                Settings.System.SCREEN_BRIGHTNESS,
                (clamped * 255.0).toInt().coerceIn(10, 255)
            )
            true
        } catch (_: Exception) {
            false
        }
    }

    private fun setAutoRotate(enable: Boolean): Boolean {
        if (!canWriteSettings()) return false
        return try {
            Settings.System.putInt(
                contentResolver,
                Settings.System.ACCELEROMETER_ROTATION,
                if (enable) 1 else 0
            )
            true
        } catch (_: Exception) {
            false
        }
    }

    private fun toggleSilentMode(): Boolean {
        val audio = getSystemService(Context.AUDIO_SERVICE) as AudioManager
        return try {
            if (audio.ringerMode == AudioManager.RINGER_MODE_NORMAL) {
                audio.ringerMode = AudioManager.RINGER_MODE_VIBRATE
                true
            } else {
                audio.ringerMode = AudioManager.RINGER_MODE_NORMAL
                false
            }
        } catch (_: Exception) {
            audio.ringerMode != AudioManager.RINGER_MODE_NORMAL
        }
    }

    private fun openSystemSettings(target: String) {
        val action = when (target) {
            "wifi" -> Settings.ACTION_WIFI_SETTINGS
            "bluetooth" -> Settings.ACTION_BLUETOOTH_SETTINGS
            "display" -> Settings.ACTION_DISPLAY_SETTINGS
            "airplane" -> Settings.ACTION_AIRPLANE_MODE_SETTINGS
            "sound" -> Settings.ACTION_SOUND_SETTINGS
            "home" -> Settings.ACTION_HOME_SETTINGS
            "mobile" -> Settings.ACTION_DATA_ROAMING_SETTINGS
            else -> Settings.ACTION_SETTINGS
        }
        try {
            startActivity(Intent(action).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK))
        } catch (_: Exception) {
            startActivity(Intent(Settings.ACTION_SETTINGS).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK))
        }
    }
}
