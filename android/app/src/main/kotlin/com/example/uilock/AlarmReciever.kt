package com.example.uilock

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.util.Log

/** Runs when a start alarm fires: plans the next alarm, then opens UILock. */
class AlarmReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        Log.d("UILockAlarm", "Alarm fired")

        // Plan the next alarm first, so the chain goes on even if the
        // screen start below is blocked.
        StartAlarms.scheduleNext(context)

        val open = Intent(context, MainActivity::class.java)
            .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
        context.startActivity(open)
        Log.d("UILockAlarm", "startActivity returned (a blocked start does not throw)")
    }
}