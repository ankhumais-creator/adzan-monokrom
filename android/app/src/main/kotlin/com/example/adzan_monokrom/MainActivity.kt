package com.example.adzan_monokrom

import android.annotation.SuppressLint
import android.content.Context
import android.content.Intent
import android.net.Uri
import android.os.Build
import android.os.PowerManager
import android.provider.Settings
import com.example.adzan_monokrom.helpers.AdzanPrefs
import com.example.adzan_monokrom.helpers.NotificationHelper
import com.example.adzan_monokrom.helpers.Statistik
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    companion object {
        private const val CHANNEL = "com.example.adzan_monokrom/adzan_control"
    }

    private var adzanChannel: MethodChannel? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        val channel = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL)
        adzanChannel = channel

        AdzanService.statusListener = { isPlaying, prayerName ->
            runOnUiThread {
                adzanChannel?.invokeMethod(
                    "onAdzanStateChanged",
                    mapOf(
                        "isPlaying" to isPlaying,
                        "prayerName" to (prayerName ?: ""),
                    ),
                )
            }
        }

        channel.setMethodCallHandler {
                call,
                result,
            ->
            when (call.method) {
                "scheduleAdzan" -> handleScheduleAdzan(call, result)
                "cancelAdzan" -> handleCancelAdzan(result)
                "stopAdzanService" -> handleStopAdzanService(result)
                "getAdzanStatus" -> {
                    result.success(
                        mapOf(
                            "isPlaying" to AdzanService.isRunning,
                            "prayerName" to (AdzanService.currentPrayerName ?: ""),
                        ),
                    )
                }
                "testAdzan" -> handleTestAdzan(call, result)
                "canScheduleExactAlarms" -> {
                    result.success(AdzanAlarmScheduler.canScheduleExactAlarms(this))
                }
                "openExactAlarmSettings" -> {
                    openExactAlarmSettings()
                    result.success(true)
                }
                "isIgnoringBatteryOptimizations" -> {
                    result.success(isIgnoringBatteryOptimizations())
                }
                "requestIgnoreBatteryOptimization" -> {
                    result.success(requestIgnoreBatteryOptimization())
                }
                "openBatterySettings" -> {
                    openBatterySettings()
                    result.success(true)
                }
                "openAppSettings" -> {
                    openAppDetailsSettings()
                    result.success(true)
                }
                else -> result.notImplemented()
            }
        }
    }

    override fun onStart() {
        super.onStart()
        Statistik.catat(this)
    }

    override fun onDestroy() {
        AdzanService.statusListener = null
        adzanChannel = null
        super.onDestroy()
    }

    private fun handleScheduleAdzan(
        call: MethodCall,
        result: MethodChannel.Result,
    ) {
        try {
            val lat = (call.argument<Number>("latitude"))?.toDouble() ?: 0.0
            val lon = (call.argument<Number>("longitude"))?.toDouble() ?: 0.0

            if ((lat == 0.0 && lon == 0.0) || lat !in -90.0..90.0 || lon !in -180.0..180.0) {
                result.error("INVALID_COORDS", "Koordinat lokasi belum diset atau tidak valid.", null)
                return
            }

            val calculationMethod =
                call.argument<String>("calculationMethod") ?: AdzanPrefs.DEFAULT_METHOD
            val madhab = call.argument<String>("madhab") ?: AdzanPrefs.DEFAULT_MADHAB
            val adzanSoundEnabled = call.argument<Boolean>("adzanSoundEnabled") ?: true
            val adzanVolume =
                (call.argument<Number>("adzanVolume"))?.toInt() ?: AdzanPrefs.DEFAULT_VOLUME
            val vibrationEnabled = call.argument<Boolean>("vibrationEnabled") ?: true
            val notificationEnabled = call.argument<Boolean>("notificationEnabled") ?: true

            AdzanPrefs.saveSettings(
                context = this,
                latitude = lat,
                longitude = lon,
                calculationMethod = calculationMethod,
                madhab = madhab,
                adzanSoundEnabled = adzanSoundEnabled,
                adzanVolume = adzanVolume,
                vibrationEnabled = vibrationEnabled,
                notificationEnabled = notificationEnabled,
            )

            val scheduleResult = AdzanAlarmScheduler.scheduleAllPrayers(this)
            result.success(
                mapOf(
                    "status" to if (notificationEnabled) "scheduled" else "cancelled",
                    "scheduledCount" to scheduleResult.scheduledCount,
                    "nextPrayer" to scheduleResult.nextPrayer,
                    "nextTriggerMs" to scheduleResult.nextTriggerMs,
                    "canScheduleExact" to scheduleResult.canScheduleExact,
                ),
            )
        } catch (e: Exception) {
            result.error("ERROR", "Gagal menjadwalkan alarm: ${e.message}", null)
        }
    }

    private fun handleCancelAdzan(result: MethodChannel.Result) {
        try {
            AdzanPrefs.setNotificationEnabled(this, false)
            AdzanAlarmScheduler.cancelAllAlarms(this)
            result.success("Cancelled")
        } catch (e: Exception) {
            result.error("ERROR", "Gagal membatalkan alarm: ${e.message}", null)
        }
    }

    private fun handleStopAdzanService(result: MethodChannel.Result) {
        try {
            val wasRunning = AdzanService.isRunning
            stopService(Intent(this, AdzanService::class.java))
            NotificationHelper(this).cancelAlert()
            result.success(wasRunning)
        } catch (e: Exception) {
            result.error("ERROR", "Gagal menghentikan adzan: ${e.message}", null)
        }
    }

    private fun handleTestAdzan(
        call: MethodCall,
        result: MethodChannel.Result,
    ) {
        try {
            val adzanSoundEnabled = call.argument<Boolean>("adzanSoundEnabled") ?: true
            val adzanVolume =
                ((call.argument<Number>("adzanVolume"))?.toInt() ?: AdzanPrefs.DEFAULT_VOLUME)
                    .coerceIn(0, 100)
            val vibrationEnabled = call.argument<Boolean>("vibrationEnabled") ?: true
            val prayerName = call.argument<String>("prayerName") ?: "Tes Adzan"

            // Pass one-shot audio/vibration overrides via Intent extras so unsaved
            // Settings changes never overwrite persisted AdzanPrefs before SIMPAN.
            val serviceIntent =
                Intent(this, AdzanService::class.java).apply {
                    action = AdzanService.ACTION_PLAY_ADZAN
                    putExtra("prayer_name", prayerName)
                    putExtra(AdzanService.EXTRA_IS_TEST, true)
                    putExtra(AdzanService.EXTRA_OVERRIDE_SOUND_ENABLED, adzanSoundEnabled)
                    putExtra(AdzanService.EXTRA_OVERRIDE_VOLUME, adzanVolume)
                    putExtra(AdzanService.EXTRA_OVERRIDE_VIBRATION_ENABLED, vibrationEnabled)
                }

            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                startForegroundService(serviceIntent)
            } else {
                startService(serviceIntent)
            }
            result.success(true)
        } catch (e: Exception) {
            result.error("ERROR", "Gagal menjalankan tes adzan: ${e.message}", null)
        }
    }

    private fun isIgnoringBatteryOptimizations(): Boolean {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.M) return true
        val powerManager = getSystemService(Context.POWER_SERVICE) as PowerManager
        return powerManager.isIgnoringBatteryOptimizations(packageName)
    }

    @SuppressLint("BatteryLife")
    private fun requestIgnoreBatteryOptimization(): Boolean {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.M) return true
        if (isIgnoringBatteryOptimizations()) return true
        return try {
            val intent =
                Intent(Settings.ACTION_REQUEST_IGNORE_BATTERY_OPTIMIZATIONS).apply {
                    data = Uri.parse("package:$packageName")
                }
            startActivity(intent)
            true
        } catch (_: Exception) {
            openBatterySettings()
            false
        }
    }

    private fun openExactAlarmSettings() {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
            try {
                val intent =
                    Intent(Settings.ACTION_REQUEST_SCHEDULE_EXACT_ALARM).apply {
                        data = Uri.parse("package:$packageName")
                    }
                startActivity(intent)
                return
            } catch (_: Exception) {
                // Fall back to app details settings below
            }
        }
        openAppDetailsSettings()
    }

    private fun openBatterySettings() {
        try {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
                startActivity(Intent(Settings.ACTION_IGNORE_BATTERY_OPTIMIZATION_SETTINGS))
                return
            }
        } catch (_: Exception) {
            // Fall back to app details settings below
        }
        openAppDetailsSettings()
    }

    private fun openAppDetailsSettings() {
        try {
            val intent =
                Intent(Settings.ACTION_APPLICATION_DETAILS_SETTINGS).apply {
                    data = Uri.parse("package:$packageName")
                }
            startActivity(intent)
        } catch (_: Exception) {
            // Ignore if settings activity cannot be resolved
        }
    }
}
