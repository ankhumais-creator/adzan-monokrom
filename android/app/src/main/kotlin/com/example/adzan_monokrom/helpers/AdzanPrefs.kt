package com.example.adzan_monokrom.helpers

import android.content.Context
import android.content.SharedPreferences
import androidx.core.content.edit
import java.util.TimeZone

object AdzanPrefs {
    private const val PREFS_NAME = "AdzanAppPrefs"

    private const val KEY_LAT_BITS = "saved_lat_bits"
    private const val KEY_LON_BITS = "saved_lon_bits"
    private const val KEY_LEGACY_LAT = "saved_lat"
    private const val KEY_LEGACY_LON = "saved_lon"
    private const val KEY_CALCULATION_METHOD = "calculation_method"
    private const val KEY_MADHAB = "madhab"
    private const val KEY_ADZAN_SOUND_ENABLED = "adzan_sound_enabled"
    private const val KEY_ADZAN_VOLUME = "adzan_volume"
    private const val KEY_VIBRATION_ENABLED = "vibration_enabled"
    private const val KEY_NOTIFICATION_ENABLED = "notification_enabled"
    private const val KEY_ZONA = "zona"

    const val DEFAULT_METHOD = "singapore"
    const val DEFAULT_MADHAB = "shafi"
    const val DEFAULT_VOLUME = 100

    fun getPrefs(context: Context): SharedPreferences = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)

    fun saveSettings(
        context: Context,
        latitude: Double,
        longitude: Double,
        calculationMethod: String = DEFAULT_METHOD,
        madhab: String = DEFAULT_MADHAB,
        adzanSoundEnabled: Boolean = true,
        adzanVolume: Int = DEFAULT_VOLUME,
        vibrationEnabled: Boolean = true,
        notificationEnabled: Boolean = true,
        zona: String = "",
    ) {
        getPrefs(context).edit {
            putLong(KEY_LAT_BITS, java.lang.Double.doubleToRawLongBits(latitude))
            putLong(KEY_LON_BITS, java.lang.Double.doubleToRawLongBits(longitude))
            // Keep legacy float keys updated for backward compatibility
            putFloat(KEY_LEGACY_LAT, latitude.toFloat())
            putFloat(KEY_LEGACY_LON, longitude.toFloat())
            putString(KEY_CALCULATION_METHOD, calculationMethod)
            putString(KEY_MADHAB, madhab)
            putBoolean(KEY_ADZAN_SOUND_ENABLED, adzanSoundEnabled)
            putInt(KEY_ADZAN_VOLUME, adzanVolume.coerceIn(0, 100))
            putBoolean(KEY_VIBRATION_ENABLED, vibrationEnabled)
            putBoolean(KEY_NOTIFICATION_ENABLED, notificationEnabled)
            putString(KEY_ZONA, zona)
        }
    }

    fun getCoordinates(context: Context): Pair<Double, Double>? {
        val prefs = getPrefs(context)
        val lat: Double
        val lon: Double

        if (prefs.contains(KEY_LAT_BITS) && prefs.contains(KEY_LON_BITS)) {
            lat = java.lang.Double.longBitsToDouble(prefs.getLong(KEY_LAT_BITS, 0L))
            lon = java.lang.Double.longBitsToDouble(prefs.getLong(KEY_LON_BITS, 0L))
        } else {
            lat = prefs.getFloat(KEY_LEGACY_LAT, 0f).toDouble()
            lon = prefs.getFloat(KEY_LEGACY_LON, 0f).toDouble()
        }

        val isInvalid =
            lat.isNaN() ||
                lon.isNaN() ||
                (lat == 0.0 && lon == 0.0) ||
                lat !in -90.0..90.0 ||
                lon !in -180.0..180.0

        return if (isInvalid) null else Pair(lat, lon)
    }

    /** Zona kota yang dipilih. Kosong atau tidak dikenal = zona HP. */
    fun getZona(context: Context): TimeZone {
        val id = getPrefs(context).getString(KEY_ZONA, "").orEmpty()
        val zona = TimeZone.getTimeZone(id)
        // Id asing (termasuk kosong) dibalas GMT, jadi id-nya tidak sama.
        return if (zona.id == id) zona else TimeZone.getDefault()
    }

    fun getCalculationMethod(context: Context): String =
        getPrefs(context).getString(KEY_CALCULATION_METHOD, DEFAULT_METHOD) ?: DEFAULT_METHOD

    fun getMadhab(context: Context): String = getPrefs(context).getString(KEY_MADHAB, DEFAULT_MADHAB) ?: DEFAULT_MADHAB

    fun isAdzanSoundEnabled(context: Context): Boolean = getPrefs(context).getBoolean(KEY_ADZAN_SOUND_ENABLED, true)

    fun getAdzanVolume(context: Context): Int = getPrefs(context).getInt(KEY_ADZAN_VOLUME, DEFAULT_VOLUME).coerceIn(0, 100)

    fun isVibrationEnabled(context: Context): Boolean = getPrefs(context).getBoolean(KEY_VIBRATION_ENABLED, true)

    fun isNotificationEnabled(context: Context): Boolean = getPrefs(context).getBoolean(KEY_NOTIFICATION_ENABLED, true)

    fun setNotificationEnabled(
        context: Context,
        enabled: Boolean,
    ) {
        getPrefs(context).edit {
            putBoolean(KEY_NOTIFICATION_ENABLED, enabled)
        }
    }
}
