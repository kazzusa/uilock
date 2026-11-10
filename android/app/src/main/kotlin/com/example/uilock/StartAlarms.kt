package com.example.uilock

import android.app.AlarmManager
import android.app.PendingIntent
import android.content.Context
import android.content.Intent
import android.os.Build
import android.util.Log

/**
 * Keeps the list of upcoming session start times and ONE alarm for the next one.
 * Used by MainActivity (new list from Dart), AlarmReceiver (after an alarm
 * fired) and BootReceiver (after a restart).
 */
object StartAlarms {
    private const val PREFS = "uilock_alarms"
    private const val KEY = "startTimes"
    private const val TAG = "UILockAlarm"

    /** Saves the start times (milliseconds since 1970) and sets the next alarm. */
    fun save(context: Context, times: List<Long>): String {
        val text = times.sorted().joinToString(",")
        context.getSharedPreferences(PREFS, Context.MODE_PRIVATE)
            .edit()
            .putString(KEY, text)
            .apply()
        return scheduleNext(context)
    }

    private fun load(context: Context): List<Long> {
        val text = context.getSharedPreferences(PREFS, Context.MODE_PRIVATE)
            .getString(KEY, "") ?: ""
        return text.split(",").mapNotNull { it.trim().toLongOrNull() }
    }

    /** Always the same PendingIntent (request code 2), so a new alarm
     *  replaces the old one and cancel() finds it. */
    private fun pendingIntent(context: Context): PendingIntent {
        return PendingIntent.getBroadcast(
            context,
            2,
            Intent(context, AlarmReceiver::class.java),
            PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT
        )
    }

    /** Sets the alarm for the first saved start time that is still in the future.
     *  Replies with "scheduled", "none" or "needs_permission". */
    fun scheduleNext(context: Context): String {
        val alarmManager = context.getSystemService(AlarmManager::class.java)

        // One second of margin: an alarm that fires a moment early must not
        // pick its own start time again.
        val limit = System.currentTimeMillis() + 1_000L
        val next = load(context).filter { it > limit }.minOrNull()

        if (next == null) {
            alarmManager.cancel(pendingIntent(context))
            Log.d(TAG, "No future start time, alarm cancelled")
            return "none"
        }

        // Android 12 (API 31) and higher: exact alarms need the permission.
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S &&
            !alarmManager.canScheduleExactAlarms()
        ) {
            Log.d(TAG, "Exact alarms are not allowed")
            return "needs_permission"
        }

        alarmManager.setExactAndAllowWhileIdle(
            AlarmManager.RTC_WAKEUP,
            next,
            pendingIntent(context)
        )
        Log.d(TAG, "Alarm set for $next")
        return "scheduled"
    }
}