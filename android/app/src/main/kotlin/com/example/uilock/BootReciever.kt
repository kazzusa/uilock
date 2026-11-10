package com.example.uilock

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.util.Log

/** Android clears all alarms at a restart. This sets the next start alarm
 *  again from the saved list. */
class BootReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        if (intent.action == Intent.ACTION_BOOT_COMPLETED) {
            Log.d("UILockAlarm", "Boot completed, setting the next start alarm")
            StartAlarms.scheduleNext(context)
        }
    }
}