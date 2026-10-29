package com.example.uilock

// IMPORTANT: keep the `package` line that is already in YOUR MainActivity.kt.
// If it differs from the line above, replace the line above with yours.

import android.content.Intent
import android.content.pm.PackageManager
import android.content.pm.ResolveInfo
import android.os.Build
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {

    // This name must match the MethodChannel name in lib/services/android_bridge.dart.
    private val channelName = "uilock/android_bridge"

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, channelName)
            .setMethodCallHandler { call, result ->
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

                    else -> result.notImplemented()
                }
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

        // Android 13 (API 33) added a new version of this call and
        // deprecated the old one, so both are handled.
        val resolved: List<ResolveInfo> =
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
                pm.queryIntentActivities(intent, PackageManager.ResolveInfoFlags.of(0))
            } else {
                @Suppress("DEPRECATION")
                pm.queryIntentActivities(intent, 0)
            }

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
}