package com.example.adzan_monokrom.helpers

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.os.Build
import androidx.core.app.NotificationCompat
import com.example.adzan_monokrom.AdzanAlarmReceiver
import com.example.adzan_monokrom.AdzanAlarmScheduler
import com.example.adzan_monokrom.MainActivity
import com.example.adzan_monokrom.R
import com.example.adzan_monokrom.namaSholat
import com.example.adzan_monokrom.t

class NotificationHelper(private val context: Context) {
    companion object {
        const val CHANNEL_ID = "adzan_native_channel_v2"
        private const val LEGACY_CHANNEL_ID = "adzan_native_channel"
        const val NOTIFICATION_ID = 999
        private const val STOP_ACTION_REQUEST_CODE = 1001
        private const val OPEN_APP_REQUEST_CODE = 1002
    }

    private val manager: NotificationManager =
        context.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager

    fun createChannel() {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            manager.deleteNotificationChannel(LEGACY_CHANNEL_ID)
            val channel =
                NotificationChannel(
                    CHANNEL_ID,
                    t("Adzan & Waktu Sholat", "Adhan & prayer times"),
                    NotificationManager.IMPORTANCE_HIGH,
                ).apply {
                    description = t("Notifikasi waktu sholat dan suara adzan", "Prayer time alerts and adhan sound")
                    setShowBadge(false)
                    setSound(null, null) // Audio dikelola langsung oleh AudioHelper (USAGE_ALARM)
                    enableVibration(false) // Getar dikelola langsung oleh VibrationHelper
                    lockscreenVisibility = Notification.VISIBILITY_PUBLIC
                }
            manager.createNotificationChannel(channel)
        }
    }

    fun buildAlert(
        prayerName: String,
        isPlayingAudio: Boolean = true,
        isTest: Boolean = false,
    ): Notification {
        val nama = namaSholat(prayerName)
        val title =
            if (isTest) {
                t("TES ADZAN & NOTIFIKASI", "ADHAN & NOTIFICATION TEST")
            } else {
                t("WAKTU SHOLAT $nama", "PRAYER TIME: $nama")
            }
        val body =
            when {
                isTest && isPlayingAudio ->
                    t(
                        "Lagi tes suara adzan • Ketuk Hentikan Adzan buat berhenti",
                        "Testing the adhan sound • Tap Stop adhan to end it",
                    )
                isTest ->
                    t(
                        "Tes notifikasi & getar (suara adzan lagi dimatikan)",
                        "Testing notifications and vibration (adhan sound is off)",
                    )
                isPlayingAudio ->
                    t("Waktunya sholat $nama • Ketuk buat buka", "It’s time for $nama • Tap to open")
                else ->
                    t("Waktunya sholat $nama", "It’s time for $nama")
            }

        val builder =
            NotificationCompat.Builder(context, CHANNEL_ID)
                .setContentTitle(title)
                .setContentText(body)
                .setSmallIcon(R.drawable.ic_notification)
                .setPriority(NotificationCompat.PRIORITY_MAX)
                .setCategory(NotificationCompat.CATEGORY_ALARM)
                .setVisibility(NotificationCompat.VISIBILITY_PUBLIC)
                .setContentIntent(createOpenAppIntent(prayerName))
                .setAutoCancel(!isPlayingAudio)
                .setOngoing(isPlayingAudio)

        if (isPlayingAudio) {
            builder.addAction(
                android.R.drawable.ic_media_pause,
                t("Hentikan Adzan", "Stop adhan"),
                createStopAdzanIntent(),
            )
        }

        return builder.build()
    }

    fun showPostPlaybackReminder(
        prayerName: String,
        isTest: Boolean = false,
    ) {
        val nama = namaSholat(prayerName)
        val title =
            if (isTest) {
                t("Tes Adzan Selesai", "Test adhan done")
            } else {
                t("Sudah masuk waktu $nama", "$nama time is here")
            }
        val body =
            if (isTest) {
                t("Notifikasi dan suara adzan aman", "Notifications and adhan sound work")
            } else {
                t("Waktunya sholat $nama", "It’s time for $nama")
            }
        val notification =
            NotificationCompat.Builder(context, CHANNEL_ID)
                .setContentTitle(title)
                .setContentText(body)
                .setSmallIcon(R.drawable.ic_notification)
                .setPriority(NotificationCompat.PRIORITY_HIGH)
                .setCategory(NotificationCompat.CATEGORY_REMINDER)
                .setVisibility(NotificationCompat.VISIBILITY_PUBLIC)
                .setContentIntent(createOpenAppIntent(prayerName))
                .setAutoCancel(true)
                .setOngoing(false)
                .build()
        manager.notify(NOTIFICATION_ID, notification)
    }

    fun cancelAlert() {
        manager.cancel(NOTIFICATION_ID)
    }

    private fun createStopAdzanIntent(): PendingIntent {
        val intent =
            Intent(context, AdzanAlarmReceiver::class.java).apply {
                action = AdzanAlarmScheduler.ACTION_STOP_ADZAN
            }
        val flags =
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
            } else {
                PendingIntent.FLAG_UPDATE_CURRENT
            }
        return PendingIntent.getBroadcast(context, STOP_ACTION_REQUEST_CODE, intent, flags)
    }

    private fun createOpenAppIntent(prayerName: String): PendingIntent {
        val intent =
            Intent().apply {
                component = ComponentName(context, MainActivity::class.java)
                flags = Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_SINGLE_TOP
                action = Intent.ACTION_MAIN
                addCategory(Intent.CATEGORY_LAUNCHER)
                putExtra("from_adzan_notification", true)
                putExtra("prayer_name", prayerName)
            }
        val flags =
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
            } else {
                PendingIntent.FLAG_UPDATE_CURRENT
            }
        return PendingIntent.getActivity(context, OPEN_APP_REQUEST_CODE, intent, flags)
    }
}
