package com.example.adzan_monokrom

import android.app.Service
import android.content.Intent
import android.content.pm.ServiceInfo
import android.os.Build
import android.os.IBinder
import android.util.Log
import androidx.core.app.ServiceCompat
import com.example.adzan_monokrom.helpers.AdzanPrefs
import com.example.adzan_monokrom.helpers.AudioHelper
import com.example.adzan_monokrom.helpers.NotificationHelper
import com.example.adzan_monokrom.helpers.Statistik
import com.example.adzan_monokrom.helpers.VibrationHelper
import com.example.adzan_monokrom.helpers.WakeLockHelper
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.Job
import kotlinx.coroutines.SupervisorJob
import kotlinx.coroutines.cancel
import kotlinx.coroutines.delay
import kotlinx.coroutines.launch

class AdzanService : Service() {
    companion object {
        private const val TAG = "AdzanService"
        const val ACTION_PLAY_ADZAN = "PLAY_ADZAN"
        const val ACTION_STOP_ADZAN = "STOP_ADZAN"
        const val ACTION_STOP_SOUND = "STOP_SOUND"
        const val EXTRA_OVERRIDE_SOUND_ENABLED = "override_sound_enabled"
        const val EXTRA_OVERRIDE_VOLUME = "override_volume"
        const val EXTRA_OVERRIDE_VIBRATION_ENABLED = "override_vibration_enabled"
        const val EXTRA_IS_TEST = "is_test"
        private const val MAX_PLAYBACK_WAIT_MS = 6 * 60 * 1000L
        private const val SILENT_ALERT_HOLD_MS = 4_000L

        @Volatile
        var isRunning: Boolean = false
            private set

        @Volatile
        var currentPrayerName: String? = null
            private set

        @Volatile
        var statusListener: ((Boolean, String?) -> Unit)? = null

        private fun publishState(
            running: Boolean,
            prayerName: String?,
        ) {
            isRunning = running
            currentPrayerName = if (running) prayerName else null
            statusListener?.invoke(running, currentPrayerName)
        }
    }

    private lateinit var notif: NotificationHelper
    private lateinit var audio: AudioHelper
    private lateinit var wakeLock: WakeLockHelper
    private lateinit var vibration: VibrationHelper

    private val serviceScope = CoroutineScope(Dispatchers.Main + SupervisorJob())
    private var monitorJob: Job? = null
    private var activePrayerName: String = "Sholat"
    private var activeIsTest: Boolean = false
    private var finishedNaturally: Boolean = false

    override fun onCreate() {
        super.onCreate()
        Bahasa.muat(this)
        isRunning = true
        notif = NotificationHelper(this)
        audio = AudioHelper(this)
        wakeLock = WakeLockHelper(this)
        vibration = VibrationHelper(this)
        notif.createChannel()
        wakeLock.acquirePartial()
        Log.d(TAG, "Service Created")
    }

    override fun onBind(intent: Intent?): IBinder? = null

    override fun onDestroy() {
        publishState(running = false, prayerName = null)
        monitorJob?.cancel()
        serviceScope.cancel()
        audio.stop()
        wakeLock.releaseAll()
        vibration.cancel()
        if (!finishedNaturally) {
            notif.cancelAlert()
        }
        Log.d(TAG, "Service Destroyed (natural=$finishedNaturally)")
        super.onDestroy()
    }

    override fun onStartCommand(
        intent: Intent?,
        flags: Int,
        startId: Int,
    ): Int {
        val action = intent?.action
        val prayerName = intent?.getStringExtra("prayer_name") ?: "Sholat"

        when (action) {
            ACTION_PLAY_ADZAN -> {
                val soundEnabled =
                    if (intent.hasExtra(EXTRA_OVERRIDE_SOUND_ENABLED)) {
                        intent.getBooleanExtra(EXTRA_OVERRIDE_SOUND_ENABLED, true)
                    } else {
                        AdzanPrefs.isAdzanSoundEnabled(this)
                    }
                val volumePercent =
                    if (intent.hasExtra(EXTRA_OVERRIDE_VOLUME)) {
                        intent.getIntExtra(EXTRA_OVERRIDE_VOLUME, AdzanPrefs.DEFAULT_VOLUME).coerceIn(0, 100)
                    } else {
                        AdzanPrefs.getAdzanVolume(this)
                    }
                val vibrationEnabled =
                    if (intent.hasExtra(EXTRA_OVERRIDE_VIBRATION_ENABLED)) {
                        intent.getBooleanExtra(EXTRA_OVERRIDE_VIBRATION_ENABLED, true)
                    } else {
                        AdzanPrefs.isVibrationEnabled(this)
                    }
                val isTest = intent.getBooleanExtra(EXTRA_IS_TEST, false)
                Log.d(
                    TAG,
                    "Command: PLAY_ADZAN ($prayerName, test=$isTest, sound=$soundEnabled, vol=$volumePercent%, vib=$vibrationEnabled)",
                )
                startAdzanSequence(
                    prayerName = prayerName,
                    isTest = isTest,
                    soundEnabled = soundEnabled,
                    volumePercent = volumePercent,
                    vibrationEnabled = vibrationEnabled,
                )
                // Adzan dipakai tanpa dibuka, jadi adzan sungguhan juga dihitung.
                if (!isTest) Statistik.catat(this)
            }
            ACTION_STOP_ADZAN, ACTION_STOP_SOUND -> {
                Log.d(TAG, "Command: $action")
                stopAdzanExplicitly()
            }
            else -> {
                Log.w(TAG, "Unknown action: $action")
                stopAdzanExplicitly()
            }
        }

        return START_NOT_STICKY
    }

    private fun startAdzanSequence(
        prayerName: String,
        isTest: Boolean,
        soundEnabled: Boolean,
        volumePercent: Int,
        vibrationEnabled: Boolean,
    ) {
        activePrayerName = prayerName
        activeIsTest = isTest
        finishedNaturally = false
        monitorJob?.cancel()
        publishState(running = true, prayerName = prayerName)

        val shouldPlaySound = soundEnabled && volumePercent > 0
        val alertNotification =
            notif.buildAlert(
                prayerName = prayerName,
                isPlayingAudio = shouldPlaySound,
                isTest = isTest,
            )

        val fgsType =
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
                ServiceInfo.FOREGROUND_SERVICE_TYPE_MEDIA_PLAYBACK
            } else {
                0
            }
        ServiceCompat.startForeground(this, NotificationHelper.NOTIFICATION_ID, alertNotification, fgsType)

        wakeLock.acquireScreen()
        vibration.vibrate(enabled = vibrationEnabled)

        val startedPlayback =
            audio.play(
                soundEnabled = soundEnabled,
                volumePercent = volumePercent,
                onCompleted = {
                    Log.d(TAG, "Audio playback completed naturally for $prayerName")
                    finishNaturally()
                },
            )

        monitorJob =
            serviceScope.launch {
                if (startedPlayback) {
                    delay(MAX_PLAYBACK_WAIT_MS)
                    Log.d(TAG, "Playback reached max timeout, stopping service.")
                    finishNaturally()
                } else {
                    // Sound disabled or volume 0: keep vibration/alert briefly then convert to reminder
                    delay(SILENT_ALERT_HOLD_MS)
                    finishNaturally()
                }
            }
    }

    private fun finishNaturally() {
        finishedNaturally = true
        publishState(running = false, prayerName = null)
        monitorJob?.cancel()
        audio.stop()
        wakeLock.releaseScreen()
        vibration.cancel()
        ServiceCompat.stopForeground(this, ServiceCompat.STOP_FOREGROUND_REMOVE)
        notif.showPostPlaybackReminder(activePrayerName, isTest = activeIsTest)
        stopSelf()
    }

    private fun stopAdzanExplicitly() {
        finishedNaturally = false
        publishState(running = false, prayerName = null)
        monitorJob?.cancel()
        audio.stop()
        wakeLock.releaseScreen()
        vibration.cancel()
        ServiceCompat.stopForeground(this, ServiceCompat.STOP_FOREGROUND_REMOVE)
        notif.cancelAlert()
        stopSelf()
    }
}
