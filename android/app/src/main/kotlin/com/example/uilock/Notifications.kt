package com.example.uilock

import android.Manifest
import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.Context
import android.content.pm.PackageManager
import android.os.Build
import java.util.Date
import kotlin.math.ceil

object Notifications {
    private const val CHANNEL_REMINDERS = "session_reminders"
    private const val CHANNEL_STATUS = "focus_status"

    private const val ID_STARTING_SOON = 100
    private const val ID_FOCUS_ON = 101
    private const val ID_ENDED = 102

    private fun manager(context: Context): NotificationManager =
        context.getSystemService(NotificationManager::class.java)

    fun canPost(context: Context): Boolean {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU &&
            context.checkSelfPermission(Manifest.permission.POST_NOTIFICATIONS) !=
            PackageManager.PERMISSION_GRANTED
        ) return false
        return manager(context).areNotificationsEnabled()
    }

    fun createChannels(context: Context) {
        val reminders = NotificationChannel(
            CHANNEL_REMINDERS,
            "Session reminders",
            NotificationManager.IMPORTANCE_HIGH,
        ).apply { description = "A heads-up shortly before a Focus session starts." }

        val status = NotificationChannel(
            CHANNEL_STATUS,
            "Focus status",
            NotificationManager.IMPORTANCE_LOW,
        ).apply {
            description = "Shows when a Focus session is on or has ended."
            setShowBadge(false)
        }
        manager(context).createNotificationChannels(listOf(reminders, status))
    }

    fun showStartingSoon(context: Context, next: Occurrence) {
        if (!canPost(context)) return
        createChannels(context)
        val minutes = ceil((next.startMillis - System.currentTimeMillis()) / 60_000.0)
            .toInt().coerceAtLeast(1)
        val unit = if (minutes == 1) "minute" else "minutes"
        val notification = Notification.Builder(context, CHANNEL_REMINDERS)
            .setSmallIcon(R.drawable.ic_stat_uilock)
            .setColor(ACCENT)
            .setContentTitle("${next.session.name} starts in $minutes $unit")
            .setContentText("Your Focus Home Screen will turn on at ${time(context, next.startMillis)}.")
            .setCategory(Notification.CATEGORY_REMINDER)
            .setContentIntent(openAppIntent(context, showFocus = false))
            .setAutoCancel(true)
            .setTimeoutAfter((next.startMillis - System.currentTimeMillis()).coerceAtLeast(1_000L))
            .build()
        manager(context).notify(ID_STARTING_SOON, notification)
    }

    fun showFocusOn(context: Context, active: Occurrence) {
        manager(context).cancel(ID_STARTING_SOON)
        manager(context).cancel(ID_ENDED)
        if (!canPost(context)) return
        createChannels(context)
        val notification = Notification.Builder(context, CHANNEL_STATUS)
            .setSmallIcon(R.drawable.ic_stat_uilock)
            .setColor(ACCENT)
            .setContentTitle("Focus is on · ${active.session.name}")
            .setContentText("Until ${time(context, active.endMillis)}. Tap to open your Focus Home Screen.")
            .setCategory(Notification.CATEGORY_STATUS)
            .setContentIntent(openAppIntent(context, showFocus = true))
            .setOnlyAlertOnce(true)
            .setShowWhen(false)
            .setTimeoutAfter((active.endMillis - System.currentTimeMillis()).coerceAtLeast(1_000L))
            .build()
        manager(context).notify(ID_FOCUS_ON, notification)
    }

    fun cancelFocusOn(context: Context) {
        manager(context).cancel(ID_FOCUS_ON)
        manager(context).cancel(ID_STARTING_SOON)
    }

    fun showSessionEnded(context: Context, name: String) {
        if (!canPost(context)) return
        createChannels(context)
        val notification = Notification.Builder(context, CHANNEL_STATUS)
            .setSmallIcon(R.drawable.ic_stat_uilock)
            .setColor(ACCENT)
            .setContentTitle("$name has ended")
            .setContentText("Your normal Home Screen is back.")
            .setCategory(Notification.CATEGORY_STATUS)
            .setAutoCancel(true)
            .setTimeoutAfter(15 * 60_000L)
            .build()
        manager(context).notify(ID_ENDED, notification)
    }

    private fun openAppIntent(context: Context, showFocus: Boolean): PendingIntent =
        PendingIntent.getActivity(
            context,
            if (showFocus) 1 else 0,
            Launchers.focusIntent(context, showFocus),
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
        )

    private fun time(context: Context, millis: Long): String =
        android.text.format.DateFormat.getTimeFormat(context).format(Date(millis))

    private const val ACCENT = 0xFF5A5ABE.toInt()
}
