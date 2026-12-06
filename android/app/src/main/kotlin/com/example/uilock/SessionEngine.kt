package com.example.uilock

import android.app.AlarmManager
import android.app.PendingIntent
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.os.Build
import android.os.Handler
import android.os.Looper

object SessionEngine {
    @Volatile
    var onChanged: (() -> Unit)? = null

    fun evaluate(context: Context, openFocus: Boolean, announce: Boolean) {
        val store = SessionStore(context)
        val now = System.currentTimeMillis()
        val active = store.activeAt(now)

        if (active?.session?.id != store.lastActiveId) {
            val endedName = store.lastActiveName
            store.rememberActive(active)

            if (active != null) {
                Notifications.showFocusOn(context, active)
                if (openFocus) Launchers.openFocus(context)
            } else {
                Notifications.cancelFocusOn(context)
                if (announce && endedName != null) Notifications.showSessionEnded(context, endedName)
            }
            Handler(Looper.getMainLooper()).post { onChanged?.invoke() }
        } else if (active != null && !announce) {
            Notifications.showFocusOn(context, active)
        }

        maybeWarn(context, store, now, active)
    }

    private fun maybeWarn(context: Context, store: SessionStore, now: Long, active: Occurrence?) {
        val warnMs = store.warningMinutes * 60_000L
        if (warnMs <= 0) return
        val next = store.nextStart(now) ?: return
        val untilStart = next.startMillis - now
        if (untilStart in 1..(warnMs + 30_000) &&
            next.startMillis != store.lastWarnedStart &&
            active?.session?.id != next.session.id
        ) {
            store.lastWarnedStart = next.startMillis
            Notifications.showStartingSoon(context, next)
        }
    }

    fun scheduleNext(context: Context) {
        val am = context.getSystemService(AlarmManager::class.java) ?: return
        val pending = alarmIntent(context)
        val next = SessionStore(context).nextEventAt(System.currentTimeMillis())

        if (next == null) {
            am.cancel(pending)
            return
        }
        try {
            if (canUseExactAlarms(context)) {
                am.setExactAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, next, pending)
            } else {
                am.setAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, next, pending)
            }
        } catch (e: SecurityException) {
            am.setAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, next, pending)
        }
    }

    fun canUseExactAlarms(context: Context): Boolean {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.S) return true
        val am = context.getSystemService(AlarmManager::class.java) ?: return false
        return am.canScheduleExactAlarms()
    }

    private fun alarmIntent(context: Context): PendingIntent =
        PendingIntent.getBroadcast(
            context,
            REQUEST_ALARM,
            Intent(context, SessionAlarmReceiver::class.java),
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
        )

    private const val REQUEST_ALARM = 7001
}

class SessionAlarmReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        SessionEngine.evaluate(context, openFocus = true, announce = true)
        SessionEngine.scheduleNext(context)
    }
}

class BootReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        SessionEngine.evaluate(context, openFocus = false, announce = false)
        SessionEngine.scheduleNext(context)
    }
}
