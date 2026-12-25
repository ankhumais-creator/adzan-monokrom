package com.example.adzan_monokrom

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.util.Log

class BootReceiver : BroadcastReceiver() {
    companion object {
        private const val TAG = "BootReceiver"
    }

    override fun onReceive(
        context: Context,
        intent: Intent,
    ) {
        Bahasa.muat(context)
        val action = intent.action ?: return
        val shouldReschedule =
            action == Intent.ACTION_BOOT_COMPLETED ||
                action == "android.intent.action.QUICKBOOT_POWERON" ||
                action == "com.htc.intent.action.QUICKBOOT_POWERON" ||
                action == Intent.ACTION_TIMEZONE_CHANGED ||
                action == Intent.ACTION_TIME_CHANGED ||
                action == Intent.ACTION_MY_PACKAGE_REPLACED

        if (shouldReschedule) {
            Log.d(TAG, "System event received ($action). Rescheduling alarms...")
            try {
                AdzanAlarmScheduler.scheduleAllPrayers(context)
            } catch (e: Exception) {
                Log.e(TAG, "Failed to reschedule alarms on $action", e)
            }
        }
    }
}
