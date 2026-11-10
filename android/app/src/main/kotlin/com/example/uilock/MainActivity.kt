package com.example.uilock

import android.app.role.RoleManager
import android.app.AlarmManager
import android.app.PendingIntent
import android.net.Uri
import android.provider.Settings
import android.content.ComponentName
import android.content.Intent
import android.content.pm.PackageManager
import android.content.pm.ResolveInfo
import android.os.Build
import android.os.Bundle
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {

    // This name must match the MethodChannel name in lib/services/android_bridge.dart.
    private val channelName = "uilock/android_bridge"
    private var channel: MethodChannel? = null

    // Used while the system dialog for the home role is open.
    private var pendingRoleResult: MethodChannel.Result? = null
    private val homeRoleRequestCode = 4001

    // True when this activity was started by the Home button (cold start).
    private var launchedAsHome = false

    override fun onCreate(savedInstanceState: Bundle?) {
        launchedAsHome = intent?.hasCategory(Intent.CATEGORY_HOME) == true
        super.onCreate(savedInstanceState)
    }

    // The Home button while the activity already exists (launchMode singleTop).
    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        if (intent.hasCategory(Intent.CATEGORY_HOME)) {
            channel?.invokeMethod("homePressed", null)
        }
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        val ch = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, channelName)
        channel = ch
        ch.setMethodCallHandler { call, result ->
            when (call.method) {
                "getInstalledApps" -> loadInstalledApps(result)

                "launchApp" -> {
                    val target = call.argument<String>("packageName")
                    if (target == null) {
                        result.error("BAD_ARGS", "packageName is missing", null)
                    } else {
                        result.success(launchApp(target))
                    }
                }

                "requestHomeRole" -> requestHomeRole(result)

                // Stage 5b experiment: one exact alarm a few seconds from now.
                "scheduleTestAlarm" -> {
                    val seconds = call.argument<Int>("seconds") ?: 60
                    result.success(scheduleTestAlarm(seconds))
                }

                // Stage 5b: the upcoming session start times from Dart.
                // They are saved, and the alarm is set for the next one.
                "saveStartTimes" -> {
                    val times = call.argument<List<Number>>("times")
                    if (times == null) {
                        result.error("BAD_ARGS", "times is missing", null)
                    } else {
                        result.success(
                            StartAlarms.save(this@MainActivity, times.map { it.toLong() })
                        )
                    }
                }

                "openOtherLauncher" -> result.success(openOtherLauncher())

                "wasLaunchedAsHome" -> {
                    result.success(launchedAsHome)
                    launchedAsHome = false // read once
                }

                else -> result.notImplemented()
            }
        }
    }

    /** Runs a query with the right call for the Android version. */
    private fun queryActivities(intent: Intent): List<ResolveInfo> {
        val pm = packageManager
        // Android 13 (API 33) added a new version of this call and
        // deprecated the old one, so both are handled.
        return if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            pm.queryIntentActivities(intent, PackageManager.ResolveInfoFlags.of(0))
        } else {
            @Suppress("DEPRECATION")
            pm.queryIntentActivities(intent, 0)
        }
    }

    /** Collects the apps on a background thread, then replies on the main thread. */
    private fun loadInstalledApps(result: MethodChannel.Result) {
        Thread {
            try {
                val apps = queryLauncherApps()
                runOnUiThread { result.success(apps) }
            } catch (e: Exception) {
                runOnUiThread { result.error("QUERY_FAILED", e.message, null) }
            }
        }.start()
    }

    /** Every app that has an icon in a normal launcher (MAIN + LAUNCHER). */
    private fun queryLauncherApps(): List<Map<String, Any>> {
        val pm = packageManager
        val intent = Intent(Intent.ACTION_MAIN).addCategory(Intent.CATEGORY_LAUNCHER)
        val resolved = queryActivities(intent)

        val seen = HashSet<String>()
        val apps = ArrayList<Map<String, Any>>()

        for (info in resolved) {
            val pkg = info.activityInfo.packageName
            if (!seen.add(pkg)) continue // one entry per app, even with several launcher activities

            apps.add(
                mapOf(
                    "name" to info.loadLabel(pm).toString(),
                    "packageName" to pkg,
                    "isSelf" to (pkg == packageName) // true for UILock itself
                )
            )
        }
        return apps
    }

    /** Opens another app. Returns false when the app has no launch screen. */
    private fun launchApp(targetPackage: String): Boolean {
        val intent = packageManager.getLaunchIntentForPackage(targetPackage) ?: return false
        startActivity(intent)
        return true
    }

    /** Asks the user to make UILock the default home app.
     *  Replies with: "granted", "denied", "unsupported" or "unavailable". */
    private fun requestHomeRole(result: MethodChannel.Result) {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.Q) {
            result.success("unsupported") // the role API starts at Android 10
            return
        }
        val roleManager = getSystemService(RoleManager::class.java)
        if (!roleManager.isRoleAvailable(RoleManager.ROLE_HOME)) {
            result.success("unavailable")
            return
        }
        if (roleManager.isRoleHeld(RoleManager.ROLE_HOME)) {
            result.success("granted")
            return
        }
        pendingRoleResult = result
        @Suppress("DEPRECATION")
        startActivityForResult(
            roleManager.createRequestRoleIntent(RoleManager.ROLE_HOME),
            homeRoleRequestCode
        )
    }

    @Suppress("DEPRECATION")
    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        super.onActivityResult(requestCode, resultCode, data)
        if (requestCode == homeRoleRequestCode) {
            pendingRoleResult?.success(if (resultCode == RESULT_OK) "granted" else "denied")
            pendingRoleResult = null
        }
    }

    /** Starts the first home app that is not UILock (and not Settings).
     *  Returns false when none was found or it could not be started. */
    private fun openOtherLauncher(): Boolean {
        val homeIntent = Intent(Intent.ACTION_MAIN).addCategory(Intent.CATEGORY_HOME)
        val other = queryActivities(homeIntent).firstOrNull {
            val pkg = it.activityInfo.packageName
            pkg != packageName && pkg != "com.android.settings"
        } ?: return false

        return try {
            val launch = Intent(Intent.ACTION_MAIN)
                .addCategory(Intent.CATEGORY_HOME)
                .setComponent(ComponentName(other.activityInfo.packageName, other.activityInfo.name))
                .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
            startActivity(launch)
            true
        } catch (e: Exception) {
            false
        }
    }

    /** Experiment: sets one exact alarm [seconds] from now.
     *  Replies with "scheduled" or "needs_permission". */
    private fun scheduleTestAlarm(seconds: Int): String {
        val alarmManager = getSystemService(AlarmManager::class.java)

        // Android 12 (API 31) and higher: the user must allow exact alarms.
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S &&
            !alarmManager.canScheduleExactAlarms()
        ) {
            startActivity(
                Intent(Settings.ACTION_REQUEST_SCHEDULE_EXACT_ALARM)
                    .setData(Uri.parse("package:$packageName"))
            )
            return "needs_permission"
        }

        val pending = PendingIntent.getBroadcast(
            this,
            1,
            Intent(this, AlarmReceiver::class.java),
            PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT
        )
        val triggerAt = System.currentTimeMillis() + seconds * 1000L
        alarmManager.setExactAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, triggerAt, pending)
        return "scheduled"
    }
}