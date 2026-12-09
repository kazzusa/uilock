package com.example.uilock

import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.content.pm.ApplicationInfo
import android.content.pm.PackageManager
import android.content.pm.ResolveInfo
import android.graphics.Bitmap
import android.graphics.Canvas
import android.graphics.Color
import android.graphics.drawable.AdaptiveIconDrawable
import android.graphics.drawable.Drawable
import android.os.Build
import java.io.ByteArrayOutputStream

object Launchers {
    const val EXTRA_SHOW_FOCUS = "uilock.SHOW_FOCUS"

    fun queryActivities(context: Context, intent: Intent): List<ResolveInfo> {
        val pm = context.packageManager
        return if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            pm.queryIntentActivities(intent, PackageManager.ResolveInfoFlags.of(0))
        } else {
            @Suppress("DEPRECATION")
            pm.queryIntentActivities(intent, 0)
        }
    }

    fun launcherApps(context: Context): List<Map<String, Any>> {
        val pm = context.packageManager
        val intent = Intent(Intent.ACTION_MAIN).addCategory(Intent.CATEGORY_LAUNCHER)
        val seen = HashSet<String>()
        val apps = ArrayList<Map<String, Any>>()
        for (info in queryActivities(context, intent)) {
            val pkg = info.activityInfo.packageName
            if (!seen.add(pkg)) continue
            apps.add(
                mapOf(
                    "name" to info.loadLabel(pm).toString(),
                    "packageName" to pkg,
                    "isSelf" to (pkg == context.packageName),
                )
            )
        }
        return apps
    }

    fun launchApp(context: Context, targetPackage: String): Boolean {
        val intent = context.packageManager.getLaunchIntentForPackage(targetPackage) ?: return false
        return try {
            context.startActivity(intent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK))
            true
        } catch (e: Exception) {
            false
        }
    }

    fun otherLaunchers(context: Context): List<ResolveInfo> {
        val homeIntent = Intent(Intent.ACTION_MAIN).addCategory(Intent.CATEGORY_HOME)
        return queryActivities(context, homeIntent).filter {
            val pkg = it.activityInfo.packageName
            pkg != context.packageName && pkg != "com.android.settings"
        }
    }

    fun launcherChoices(context: Context): List<Map<String, Any>> {
        val pm = context.packageManager
        val chosen = normalLauncherInfo(context)
        return otherLaunchers(context).map {
            val component = ComponentName(it.activityInfo.packageName, it.activityInfo.name)
            mapOf(
                "name" to it.loadLabel(pm).toString(),
                "id" to component.flattenToString(),
                "selected" to (chosen != null && component == chosen),
            )
        }
    }

    private fun normalLauncherInfo(context: Context): ComponentName? {
        val others = otherLaunchers(context)
        val saved = SessionStore(context).normalLauncher?.let { ComponentName.unflattenFromString(it) }
        val pick = others.firstOrNull { saved != null && it.activityInfo.packageName == saved.packageName && it.activityInfo.name == saved.className }
            ?: others.firstOrNull { (it.activityInfo.applicationInfo.flags and ApplicationInfo.FLAG_SYSTEM) != 0 }
            ?: others.firstOrNull()
            ?: return null
        return ComponentName(pick.activityInfo.packageName, pick.activityInfo.name)
    }

    fun openNormalLauncher(context: Context): Boolean {
        val component = normalLauncherInfo(context) ?: return false
        return try {
            val launch = Intent(Intent.ACTION_MAIN)
                .addCategory(Intent.CATEGORY_HOME)
                .setComponent(component)
                .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
            context.startActivity(launch)
            true
        } catch (e: Exception) {
            false
        }
    }

    fun focusIntent(context: Context, showFocus: Boolean): Intent =
        Intent(context, MainActivity::class.java)
            .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_SINGLE_TOP)
            .putExtra(EXTRA_SHOW_FOCUS, showFocus)

    fun openFocus(context: Context) {
        try {
            context.startActivity(focusIntent(context, true))
        } catch (e: Exception) {
        }
    }

    /** The home app the Home button goes to now, or null if Android would ask ("android" chooser). */
    fun currentDefaultHome(context: Context): ComponentName? {
        val homeIntent = Intent(Intent.ACTION_MAIN).addCategory(Intent.CATEGORY_HOME)
        val info = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            context.packageManager.resolveActivity(
                homeIntent, PackageManager.ResolveInfoFlags.of(PackageManager.MATCH_DEFAULT_ONLY.toLong())
            )
        } else {
            @Suppress("DEPRECATION")
            context.packageManager.resolveActivity(homeIntent, PackageManager.MATCH_DEFAULT_ONLY)
        }
        val activity = info?.activityInfo ?: return null
        if (activity.packageName == "android") return null
        return ComponentName(activity.packageName, activity.name)
    }

    fun isDefaultHome(context: Context): Boolean =
        currentDefaultHome(context)?.packageName == context.packageName

    /**
     * Before UILock becomes the home app, remember the launcher the user had, so the
     * Home button hands off to that one and not to whichever system HOME app is listed first.
     */
    fun rememberCurrentLauncher(context: Context) {
        val store = SessionStore(context)
        if (store.normalLauncher != null) return
        val current = currentDefaultHome(context) ?: return
        if (current.packageName == context.packageName || current.packageName == "com.android.settings") return
        store.normalLauncher = current.flattenToString()
    }

    fun iconPng(context: Context, pkg: String, size: Int): ByteArray? {
        val drawable: Drawable = try {
            context.packageManager.getApplicationIcon(pkg)
        } catch (e: PackageManager.NameNotFoundException) {
            return null
        }
        val bitmap = Bitmap.createBitmap(size, size, Bitmap.Config.ARGB_8888)
        val canvas = Canvas(bitmap)

        if (drawable is AdaptiveIconDrawable) {
            val pad = size / 4
            drawable.background?.apply { setBounds(-pad, -pad, size + pad, size + pad); draw(canvas) }
            drawable.foreground?.apply { setBounds(-pad, -pad, size + pad, size + pad); draw(canvas) }
        } else {
            canvas.drawColor(Color.WHITE)
            val inset = size / 8
            drawable.setBounds(inset, inset, size - inset, size - inset)
            drawable.draw(canvas)
        }

        val out = ByteArrayOutputStream()
        bitmap.compress(Bitmap.CompressFormat.PNG, 100, out)
        bitmap.recycle()
        return out.toByteArray()
    }
}
