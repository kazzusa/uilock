package com.example.uilock

import android.Manifest
import android.app.role.RoleManager
import android.content.Intent
import android.content.pm.PackageManager
import android.net.Uri
import android.os.Build
import android.os.Bundle
import android.os.PowerManager
import android.provider.Settings
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.util.concurrent.ExecutorService
import java.util.concurrent.Executors

class MainActivity : FlutterActivity() {
    // Must match _channel in lib/services/android_bridge.dart.
    private val channelName = "uilock/android_bridge"
    private var channel: MethodChannel? = null

    private val worker: ExecutorService = Executors.newSingleThreadExecutor()

    private var pendingRoleResult: MethodChannel.Result? = null
    private var pendingNotificationResult: MethodChannel.Result? = null
    private val homeRoleRequestCode = 4001
    private val notificationRequestCode = 4002

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        Notifications.createChannels(this)
        SessionEngine.onChanged = { channel?.invokeMethod("sessionChanged", null) }
    }

    override fun onDestroy() {
        SessionEngine.onChanged = null
        worker.shutdown()
        super.onDestroy()
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        setIntent(intent)
        if (intent.getBooleanExtra(Launchers.EXTRA_SHOW_FOCUS, false)) {
            channel?.invokeMethod("showFocus", null)
        }
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        val ch = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, channelName)
        channel = ch
        ch.setMethodCallHandler { call, result ->
            when (call.method) {
                "getInstalledApps" -> runInBackground(result) { Launchers.launcherApps(this) }

                "getAppIcons" -> {
                    val packages = call.argument<List<String>>("packages")
                    val size = (call.argument<Int>("size") ?: 96).coerceIn(24, 256)
                    if (packages == null) {
                        result.error("BAD_ARGS", "packages is missing", null)
                    } else {
                        runInBackground(result) {
                            val icons = HashMap<String, ByteArray>()
                            for (pkg in packages.take(60)) {
                                Launchers.iconPng(this, pkg, size)?.let { icons[pkg] = it }
                            }
                            icons
                        }
                    }
                }

                "launchApp" -> {
                    val target = call.argument<String>("packageName")
                    if (target.isNullOrBlank()) {
                        result.error("BAD_ARGS", "packageName is missing", null)
                    } else {
                        result.success(Launchers.launchApp(this, target))
                    }
                }

                "syncSessions" -> {
                    val json = call.argument<String>("sessions")
                    val warning = (call.argument<Int>("warningMinutes") ?: 5).coerceIn(0, 60)
                    val armed = call.argument<Boolean>("armed") ?: false
                    if (json == null) {
                        result.error("BAD_ARGS", "sessions is missing", null)
                    } else {
                        SessionStore(this).save(json, warning, armed)
                        SessionEngine.evaluate(this, openFocus = false, announce = false)
                        SessionEngine.scheduleNext(this)
                        result.success(true)
                    }
                }

                "wasOpenedForFocus" -> {
                    result.success(intent?.getBooleanExtra(Launchers.EXTRA_SHOW_FOCUS, false) == true)
                }

                "openNormalLauncher" -> result.success(Launchers.openNormalLauncher(this))

                "getLaunchers" -> runInBackground(result) { Launchers.launcherChoices(this) }

                "setNormalLauncher" -> {
                    SessionStore(this).normalLauncher = call.argument<String>("id")
                    result.success(true)
                }

                "getPermissions" -> result.success(permissionStatus())

                "requestHomeRole" -> requestHomeRole(result)
                "requestNotifications" -> requestNotifications(result)
                "openExactAlarmSettings" -> result.success(openExactAlarmSettings())
                "openOverlaySettings" -> result.success(
                    openSettings(Intent(Settings.ACTION_MANAGE_OVERLAY_PERMISSION, packageUri()))
                )
                "openBatterySettings" -> result.success(
                    openSettings(Intent(Settings.ACTION_IGNORE_BATTERY_OPTIMIZATION_SETTINGS))
                )
                "openNotificationSettings" -> result.success(
                    openSettings(
                        Intent(Settings.ACTION_APP_NOTIFICATION_SETTINGS)
                            .putExtra(Settings.EXTRA_APP_PACKAGE, packageName)
                    )
                )
                "openHomeSettings" -> result.success(openSettings(Intent(Settings.ACTION_HOME_SETTINGS)))

                else -> result.notImplemented()
            }
        }
    }

    private fun runInBackground(result: MethodChannel.Result, work: () -> Any) {
        worker.execute {
            try {
                val value = work()
                runOnUiThread { result.success(value) }
            } catch (e: Exception) {
                runOnUiThread { result.error("FAILED", e.message, null) }
            }
        }
    }

    private fun packageUri(): Uri = Uri.parse("package:$packageName")

    private fun openSettings(intent: Intent): Boolean = try {
        startActivity(intent)
        true
    } catch (e: Exception) {
        false
    }

    private fun openExactAlarmSettings(): Boolean {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.S) return false
        return openSettings(Intent(Settings.ACTION_REQUEST_SCHEDULE_EXACT_ALARM, packageUri()))
    }

    private fun permissionStatus(): Map<String, Boolean> {
        val power = getSystemService(PowerManager::class.java)
        return mapOf(
            "defaultHome" to Launchers.isDefaultHome(this),
            "notifications" to Notifications.canPost(this),
            "exactAlarms" to SessionEngine.canUseExactAlarms(this),
            "overlay" to Settings.canDrawOverlays(this),
            "battery" to (power?.isIgnoringBatteryOptimizations(packageName) == true),
        )
    }

    private fun requestHomeRole(result: MethodChannel.Result) {
        Launchers.rememberCurrentLauncher(this)
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.Q) {
            result.success(if (openSettings(Intent(Settings.ACTION_HOME_SETTINGS))) "settings" else "unavailable")
            return
        }
        val roleManager = getSystemService(RoleManager::class.java)
        if (roleManager == null || !roleManager.isRoleAvailable(RoleManager.ROLE_HOME)) {
            result.success("unavailable")
            return
        }
        if (roleManager.isRoleHeld(RoleManager.ROLE_HOME)) {
            result.success("granted")
            return
        }
        pendingRoleResult?.success("denied")
        pendingRoleResult = result
        @Suppress("DEPRECATION")
        startActivityForResult(
            roleManager.createRequestRoleIntent(RoleManager.ROLE_HOME),
            homeRoleRequestCode
        )
    }

    private fun requestNotifications(result: MethodChannel.Result) {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.TIRAMISU ||
            checkSelfPermission(Manifest.permission.POST_NOTIFICATIONS) == PackageManager.PERMISSION_GRANTED
        ) {
            result.success(Notifications.canPost(this))
            return
        }
        pendingNotificationResult?.success(false)
        pendingNotificationResult = result
        requestPermissions(arrayOf(Manifest.permission.POST_NOTIFICATIONS), notificationRequestCode)
    }

    override fun onRequestPermissionsResult(
        requestCode: Int,
        permissions: Array<out String>,
        grantResults: IntArray
    ) {
        super.onRequestPermissionsResult(requestCode, permissions, grantResults)
        if (requestCode == notificationRequestCode) {
            val granted = grantResults.firstOrNull() == PackageManager.PERMISSION_GRANTED
            pendingNotificationResult?.success(granted)
            pendingNotificationResult = null
        }
    }

    @Suppress("DEPRECATION")
    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        super.onActivityResult(requestCode, resultCode, data)
        if (requestCode == homeRoleRequestCode) {
            pendingRoleResult?.success(if (resultCode == RESULT_OK) "granted" else "denied")
            pendingRoleResult = null
        }
    }
}
