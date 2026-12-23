package com.example.adzan_monokrom.helpers

import android.content.Context
import android.os.PowerManager

class WakeLockHelper(context: Context) {
    private val powerManager = context.getSystemService(Context.POWER_SERVICE) as PowerManager
    private val pkgName = context.packageName
    private var partialWakeLock: PowerManager.WakeLock? = null
    private var screenWakeLock: PowerManager.WakeLock? = null

    companion object {
        private const val TIMEOUT = 5 * 60 * 1000L
    }

    fun acquirePartial() {
        partialWakeLock =
            powerManager.newWakeLock(PowerManager.PARTIAL_WAKE_LOCK, "$pkgName:Partial").apply {
                setReferenceCounted(false)
                acquire(TIMEOUT)
            }
    }

    fun acquireScreen() {
        releaseScreen()
        @Suppress("DEPRECATION")
        screenWakeLock =
            powerManager.newWakeLock(
                PowerManager.SCREEN_BRIGHT_WAKE_LOCK or
                    PowerManager.ACQUIRE_CAUSES_WAKEUP,
                "$pkgName:Screen",
            )
                .apply {
                    setReferenceCounted(false)
                    acquire(TIMEOUT)
                }
    }

    fun releaseScreen() {
        screenWakeLock?.let { if (it.isHeld) it.release() }
        screenWakeLock = null
    }

    fun releaseAll() {
        releaseScreen()
        partialWakeLock?.let { if (it.isHeld) it.release() }
        partialWakeLock = null
    }
}
