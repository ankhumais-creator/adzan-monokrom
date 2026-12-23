package com.example.adzan_monokrom

import android.app.AlarmManager
import android.app.PendingIntent
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.os.Build
import android.util.Log
import com.example.adzan_monokrom.helpers.AdzanPrefs
import java.util.Calendar
import kotlin.math.roundToInt

object AdzanAlarmScheduler {
    private const val TAG = "AdzanAlarmScheduler"
    private const val BASE_REQUEST_CODE = 1000
    private const val TOMORROW_FAJR_REQUEST_CODE = 1010
    private const val MIDNIGHT_REQUEST_CODE = 9999
    private const val SHOW_APP_REQUEST_CODE = 2000

    const val ACTION_ADZAN_TRIGGER = "com.example.adzan_monokrom.ACTION_ADZAN_TRIGGER"
    const val ACTION_MIDNIGHT_RESCHEDULE = "com.example.adzan_monokrom.ACTION_MIDNIGHT_RESCHEDULE"
    const val ACTION_STOP_ADZAN = "com.example.adzan_monokrom.ACTION_STOP_ADZAN"

    // Legacy action names from earlier builds (cleaned up during cancelAllAlarms)
    const val LEGACY_ACTION_ADZAN_TRIGGER = "ACTION_ADZAN_TRIGGER"
    const val LEGACY_ACTION_MIDNIGHT_RESCHEDULE = "ACTION_MIDNIGHT_RESCHEDULE"

    data class ScheduleResult(
        val scheduledCount: Int,
        val nextPrayer: String?,
        val nextTriggerMs: Long?,
        val canScheduleExact: Boolean,
    )

    fun canScheduleExactAlarms(context: Context): Boolean {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.S) return true
        val alarmManager = context.getSystemService(Context.ALARM_SERVICE) as AlarmManager
        return alarmManager.canScheduleExactAlarms()
    }

    fun scheduleAllPrayers(context: Context): ScheduleResult {
        cancelAllAlarms(context)
        val canExact = canScheduleExactAlarms(context)

        if (!AdzanPrefs.isNotificationEnabled(context)) {
            Log.d(TAG, "Notifikasi dinonaktifkan. Semua alarm dibatalkan.")
            return ScheduleResult(0, null, null, canExact)
        }

        val coords = AdzanPrefs.getCoordinates(context)
        if (coords == null) {
            Log.w(TAG, "Lokasi belum diset atau tidak valid. Tidak bisa menjadwalkan alarm.")
            return ScheduleResult(0, null, null, canExact)
        }

        val (lat, lon) = coords
        val method = PrayerTimeCalculator.methodFromId(AdzanPrefs.getCalculationMethod(context))
        val madhab = PrayerTimeCalculator.madhabFromId(AdzanPrefs.getMadhab(context))

        val calculator = PrayerTimeCalculator(lat, lon, method = method, madhab = madhab)
        val times = calculator.getPrayerTimes()
        val names = listOf("Subuh", "Terbit", "Dzuhur", "Ashar", "Maghrib", "Isya")
        val skipIndices = setOf(PrayerTimeCalculator.SUNRISE)

        val alarmManager = context.getSystemService(Context.ALARM_SERVICE) as AlarmManager
        val nowMs = System.currentTimeMillis()
        var scheduledCount = 0
        var nextPrayer: String? = null
        var nextTriggerMs: Long? = null

        times.forEachIndexed { index, time ->
            if (index in skipIndices) return@forEachIndexed

            val triggerMs = convertToMillis(time, dayOffset = 0)
            if (triggerMs <= nowMs) {
                Log.d(TAG, "Skip ${names[index]} (${calculator.formatTime(time)} sudah lewat)")
                return@forEachIndexed
            }

            if (schedulePrayerAlarm(context, alarmManager, BASE_REQUEST_CODE + index, names[index], triggerMs, canExact)) {
                scheduledCount++
                val currentNext = nextTriggerMs
                if (currentNext == null || triggerMs < currentNext) {
                    nextTriggerMs = triggerMs
                    nextPrayer = names[index]
                }
                Log.d(TAG, "Alarm ${names[index]} diset: ${calculator.formatTime(time)}")
            }
        }

        // Safety net after Isya: immediately arm tomorrow's Subuh in case midnight reschedule is delayed
        if (scheduledCount == 0) {
            val tomorrowCal = Calendar.getInstance().apply { add(Calendar.DAY_OF_MONTH, 1) }
            calculator.setDate(
                tomorrowCal.get(Calendar.YEAR),
                tomorrowCal.get(Calendar.MONTH),
                tomorrowCal.get(Calendar.DAY_OF_MONTH),
            )
            val tomorrowFajr = calculator.getPrayerTimes()[PrayerTimeCalculator.FAJR]
            val tomorrowTriggerMs = convertToMillis(tomorrowFajr, dayOffset = 1)
            if (tomorrowTriggerMs > nowMs &&
                schedulePrayerAlarm(
                    context,
                    alarmManager,
                    TOMORROW_FAJR_REQUEST_CODE,
                    "Subuh",
                    tomorrowTriggerMs,
                    canExact,
                )
            ) {
                scheduledCount++
                nextPrayer = "Subuh"
                nextTriggerMs = tomorrowTriggerMs
                Log.d(TAG, "Alarm Subuh besok diset: ${calculator.formatTime(tomorrowFajr)}")
            }
        }

        scheduleMidnightReschedule(context, alarmManager, canExact)
        return ScheduleResult(scheduledCount, nextPrayer, nextTriggerMs, canExact)
    }

    private fun schedulePrayerAlarm(
        context: Context,
        alarmManager: AlarmManager,
        requestCode: Int,
        prayerName: String,
        triggerMs: Long,
        canExact: Boolean,
    ): Boolean {
        val intent =
            Intent(context, AdzanAlarmReceiver::class.java).apply {
                action = ACTION_ADZAN_TRIGGER
                putExtra("prayer_name", prayerName)
            }

        val operationIntent =
            PendingIntent.getBroadcast(
                context,
                requestCode,
                intent,
                pendingIntentFlags(PendingIntent.FLAG_UPDATE_CURRENT),
            )

        return try {
            if (canExact) {
                val showIntent = createShowAppIntent(context)
                alarmManager.setAlarmClock(
                    AlarmManager.AlarmClockInfo(triggerMs, showIntent),
                    operationIntent,
                )
            } else {
                scheduleInexactFallback(alarmManager, triggerMs, operationIntent)
            }
            true
        } catch (e: SecurityException) {
            Log.w(TAG, "Exact alarm permission ditolak untuk $prayerName, fallback ke inexact: ${e.message}")
            scheduleInexactFallback(alarmManager, triggerMs, operationIntent)
            true
        } catch (e: Exception) {
            Log.e(TAG, "Gagal set alarm $prayerName: ${e.message}", e)
            false
        }
    }

    private fun scheduleMidnightReschedule(
        context: Context,
        alarmManager: AlarmManager,
        canExact: Boolean,
    ) {
        val calendar =
            Calendar.getInstance().apply {
                add(Calendar.DAY_OF_MONTH, 1)
                set(Calendar.HOUR_OF_DAY, 0)
                set(Calendar.MINUTE, 5)
                set(Calendar.SECOND, 0)
                set(Calendar.MILLISECOND, 0)
            }

        val intent =
            Intent(context, AdzanAlarmReceiver::class.java).apply {
                action = ACTION_MIDNIGHT_RESCHEDULE
            }

        val pendingIntent =
            PendingIntent.getBroadcast(
                context,
                MIDNIGHT_REQUEST_CODE,
                intent,
                pendingIntentFlags(PendingIntent.FLAG_UPDATE_CURRENT),
            )

        try {
            if (canExact) {
                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
                    alarmManager.setExactAndAllowWhileIdle(
                        AlarmManager.RTC_WAKEUP,
                        calendar.timeInMillis,
                        pendingIntent,
                    )
                } else {
                    alarmManager.setExact(AlarmManager.RTC_WAKEUP, calendar.timeInMillis, pendingIntent)
                }
            } else {
                scheduleInexactFallback(alarmManager, calendar.timeInMillis, pendingIntent)
            }
            Log.d(TAG, "Midnight reschedule diset: ${calendar.time}")
        } catch (e: SecurityException) {
            Log.w(TAG, "Exact alarm ditolak untuk midnight reschedule, fallback ke inexact: ${e.message}")
            scheduleInexactFallback(alarmManager, calendar.timeInMillis, pendingIntent)
        }
    }

    private fun scheduleInexactFallback(
        alarmManager: AlarmManager,
        triggerMs: Long,
        pendingIntent: PendingIntent,
    ) {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
            alarmManager.setAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, triggerMs, pendingIntent)
        } else {
            alarmManager.set(AlarmManager.RTC_WAKEUP, triggerMs, pendingIntent)
        }
    }

    fun cancelAllAlarms(context: Context) {
        val alarmManager = context.getSystemService(Context.ALARM_SERVICE) as AlarmManager

        for (action in listOf(ACTION_ADZAN_TRIGGER, LEGACY_ACTION_ADZAN_TRIGGER)) {
            for (i in 0..5) {
                cancelBroadcastAlarm(context, alarmManager, BASE_REQUEST_CODE + i, action)
            }
            cancelBroadcastAlarm(context, alarmManager, TOMORROW_FAJR_REQUEST_CODE, action)
        }

        for (action in listOf(ACTION_MIDNIGHT_RESCHEDULE, LEGACY_ACTION_MIDNIGHT_RESCHEDULE)) {
            cancelBroadcastAlarm(context, alarmManager, MIDNIGHT_REQUEST_CODE, action)
        }

        Log.d(TAG, "Semua alarm dibatalkan.")
    }

    private fun cancelBroadcastAlarm(
        context: Context,
        alarmManager: AlarmManager,
        requestCode: Int,
        action: String,
    ) {
        val intent =
            Intent(context, AdzanAlarmReceiver::class.java).apply {
                this.action = action
            }
        val pendingIntent =
            PendingIntent.getBroadcast(
                context,
                requestCode,
                intent,
                pendingIntentFlags(PendingIntent.FLAG_NO_CREATE),
            )
        pendingIntent?.let {
            alarmManager.cancel(it)
            it.cancel()
        }
    }

    private fun createShowAppIntent(context: Context): PendingIntent {
        val intent =
            Intent().apply {
                component = ComponentName(context, MainActivity::class.java)
                flags = Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_SINGLE_TOP
                action = Intent.ACTION_MAIN
                addCategory(Intent.CATEGORY_LAUNCHER)
            }
        return PendingIntent.getActivity(
            context,
            SHOW_APP_REQUEST_CODE,
            intent,
            pendingIntentFlags(PendingIntent.FLAG_UPDATE_CURRENT),
        )
    }

    private fun pendingIntentFlags(baseFlag: Int): Int =
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
            baseFlag or PendingIntent.FLAG_IMMUTABLE
        } else {
            baseFlag
        }

    internal fun convertToMillis(
        hours: Double,
        dayOffset: Int = 0,
    ): Long {
        val cal =
            Calendar.getInstance().apply {
                add(Calendar.DAY_OF_MONTH, dayOffset)
                set(Calendar.HOUR_OF_DAY, 0)
                set(Calendar.MINUTE, 0)
                set(Calendar.SECOND, 0)
                set(Calendar.MILLISECOND, 0)
            }
        val totalSeconds = (hours * 3600.0).roundToInt()
        cal.add(Calendar.SECOND, totalSeconds)
        return cal.timeInMillis
    }
}
