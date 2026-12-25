package com.example.adzan_monokrom

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.os.Build
import android.util.Log
import com.example.adzan_monokrom.helpers.AdzanPrefs
import com.example.adzan_monokrom.helpers.NotificationHelper

class AdzanAlarmReceiver : BroadcastReceiver() {
    companion object {
        private const val TAG = "AdzanAlarmReceiver"
    }

    override fun onReceive(
        context: Context,
        intent: Intent,
    ) {
        Bahasa.muat(context)
        when (intent.action) {
            AdzanAlarmScheduler.ACTION_ADZAN_TRIGGER,
            AdzanAlarmScheduler.LEGACY_ACTION_ADZAN_TRIGGER,
            -> handlePrayerTime(context, intent)
            AdzanAlarmScheduler.ACTION_MIDNIGHT_RESCHEDULE,
            AdzanAlarmScheduler.LEGACY_ACTION_MIDNIGHT_RESCHEDULE,
            -> handleMidnightReschedule(context)
            AdzanAlarmScheduler.ACTION_STOP_ADZAN -> handleStopAdzan(context)
        }
    }

    private fun handlePrayerTime(
        context: Context,
        intent: Intent,
    ) {
        if (!AdzanPrefs.isNotificationEnabled(context)) {
            Log.d(TAG, "Notifikasi nonaktif, mengabaikan trigger alarm.")
            return
        }

        val prayerName = intent.getStringExtra("prayer_name") ?: "Sholat"
        Log.d(TAG, "Alarm triggered: $prayerName")

        val serviceIntent =
            Intent(context, AdzanService::class.java).apply {
                action = AdzanService.ACTION_PLAY_ADZAN
                putExtra("prayer_name", prayerName)
            }

        try {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                context.startForegroundService(serviceIntent)
            } else {
                context.startService(serviceIntent)
            }
        } catch (e: Exception) {
            Log.e(TAG, "Gagal memulai AdzanService: ${e.message}", e)
            // Fallback: tetap tampilkan notifikasi pengingat jika FGS ditolak oleh OEM
            val notif = NotificationHelper(context)
            notif.createChannel()
            notif.showPostPlaybackReminder(prayerName)
        }
    }

    private fun handleMidnightReschedule(context: Context) {
        Log.d(TAG, "Midnight Reschedule")
        AdzanAlarmScheduler.scheduleAllPrayers(context)
    }

    private fun handleStopAdzan(context: Context) {
        Log.d(TAG, "Stop Adzan triggered from notification")
        context.stopService(Intent(context, AdzanService::class.java))
        NotificationHelper(context).cancelAlert()
    }
}
