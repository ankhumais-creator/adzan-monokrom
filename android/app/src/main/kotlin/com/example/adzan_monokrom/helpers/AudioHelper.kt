package com.example.adzan_monokrom.helpers

import android.content.Context
import android.media.AudioAttributes
import android.media.AudioFocusRequest
import android.media.AudioManager
import android.media.MediaPlayer
import android.os.Build
import android.util.Log
import com.example.adzan_monokrom.R

class AudioHelper(context: Context) {
    private val audioManager = context.getSystemService(Context.AUDIO_SERVICE) as AudioManager
    private val appContext = context.applicationContext
    private var mediaPlayer: MediaPlayer? = null
    private var audioFocusRequest: AudioFocusRequest? = null
    private var hasAudioFocus = false
    private var completionCallback: (() -> Unit)? = null

    private val focusListener =
        AudioManager.OnAudioFocusChangeListener { focus ->
            when (focus) {
                AudioManager.AUDIOFOCUS_LOSS,
                AudioManager.AUDIOFOCUS_LOSS_TRANSIENT,
                AudioManager.AUDIOFOCUS_LOSS_TRANSIENT_CAN_DUCK,
                -> {
                    hasAudioFocus = false
                    stop()
                }
                AudioManager.AUDIOFOCUS_GAIN -> hasAudioFocus = true
            }
        }

    val isPlaying: Boolean
        get() =
            try {
                mediaPlayer?.isPlaying == true
            } catch (_: IllegalStateException) {
                false
            }

    private fun alarmAttributes() =
        AudioAttributes.Builder()
            .setUsage(AudioAttributes.USAGE_ALARM)
            .setContentType(AudioAttributes.CONTENT_TYPE_MUSIC)
            .build()

    private fun requestFocus(): Boolean {
        return if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            val request =
                AudioFocusRequest.Builder(AudioManager.AUDIOFOCUS_GAIN_TRANSIENT)
                    .setAudioAttributes(alarmAttributes())
                    .setOnAudioFocusChangeListener(focusListener)
                    .build()
            audioFocusRequest = request
            hasAudioFocus =
                audioManager.requestAudioFocus(request) ==
                AudioManager.AUDIOFOCUS_REQUEST_GRANTED
            hasAudioFocus
        } else {
            @Suppress("DEPRECATION")
            hasAudioFocus =
                audioManager.requestAudioFocus(
                    focusListener,
                    AudioManager.STREAM_ALARM,
                    AudioManager.AUDIOFOCUS_GAIN_TRANSIENT,
                ) == AudioManager.AUDIOFOCUS_REQUEST_GRANTED
            hasAudioFocus
        }
    }

    private fun abandonFocus() {
        if (!hasAudioFocus) return
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            audioFocusRequest?.let { audioManager.abandonAudioFocusRequest(it) }
        } else {
            @Suppress("DEPRECATION")
            audioManager.abandonAudioFocus(focusListener)
        }
        hasAudioFocus = false
    }

    /**
     * Plays adzan audio using user's sound & volume settings from [AdzanPrefs]
     * (or explicit one-shot overrides, e.g. from Settings test preview).
     * Returns true if playback started, false if sound is disabled or failed.
     */
    fun play(
        soundEnabled: Boolean = AdzanPrefs.isAdzanSoundEnabled(appContext),
        volumePercent: Int = AdzanPrefs.getAdzanVolume(appContext),
        onCompleted: (() -> Unit)? = null,
    ): Boolean {
        if (!soundEnabled) {
            Log.d("AudioHelper", "Adzan sound is disabled in settings.")
            return false
        }

        val clampedVolume = volumePercent.coerceIn(0, 100)
        if (clampedVolume <= 0) {
            Log.d("AudioHelper", "Adzan volume is 0%.")
            return false
        }

        completionCallback = onCompleted
        requestFocus()
        return try {
            mediaPlayer?.release()
            val volumeScalar = (clampedVolume / 100f).coerceIn(0f, 1f)
            val player =
                MediaPlayer().apply {
                    if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.LOLLIPOP) {
                        setAudioAttributes(alarmAttributes())
                    } else {
                        @Suppress("DEPRECATION")
                        setAudioStreamType(AudioManager.STREAM_ALARM)
                    }
                    val afd = appContext.resources.openRawResourceFd(R.raw.adzan)
                    afd.use {
                        setDataSource(it.fileDescriptor, it.startOffset, it.length)
                    }
                    setVolume(volumeScalar, volumeScalar)
                    setOnCompletionListener { mp ->
                        mp.release()
                        mediaPlayer = null
                        abandonFocus()
                        completionCallback?.invoke()
                        completionCallback = null
                    }
                    setOnErrorListener { mp, what, extra ->
                        Log.e("AudioHelper", "MediaPlayer error: what=$what extra=$extra")
                        mp.release()
                        mediaPlayer = null
                        abandonFocus()
                        completionCallback?.invoke()
                        completionCallback = null
                        true
                    }
                    prepare()
                    start()
                }
            mediaPlayer = player
            true
        } catch (e: Exception) {
            Log.e("AudioHelper", "Play error: ${e.message}", e)
            mediaPlayer?.release()
            mediaPlayer = null
            completionCallback = null
            abandonFocus()
            false
        }
    }

    fun stop() {
        completionCallback = null
        try {
            mediaPlayer?.let { mp ->
                if (mp.isPlaying) {
                    mp.stop()
                }
                mp.release()
            }
        } catch (_: Exception) {
            // Ignore IllegalStateException on already-released MediaPlayer
        }
        mediaPlayer = null
        abandonFocus()
    }
}
