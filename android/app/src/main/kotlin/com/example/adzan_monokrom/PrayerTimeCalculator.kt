package com.example.adzan_monokrom

import java.util.Calendar
import java.util.Locale
import java.util.TimeZone
import kotlin.math.abs
import kotlin.math.acos
import kotlin.math.asin
import kotlin.math.atan
import kotlin.math.atan2
import kotlin.math.cos
import kotlin.math.floor
import kotlin.math.roundToLong
import kotlin.math.sin
import kotlin.math.tan

class PrayerTimeCalculator {
    private data class MethodSpec(
        val fajrAngle: Double,
        val ishaAngle: Double,
        val ishaIntervalMinutes: Double? = null,
        val maghribAngle: Double? = null,
        val sunriseAdjustMin: Double = 0.0,
        val dhuhrAdjustMin: Double = 0.0,
        val asrAdjustMin: Double = 0.0,
        val maghribAdjustMin: Double = 0.0,
    )

    private data class SunPosition(
        val equationOfTime: Double,
        val declination: Double,
    )

    companion object {
        // Calculation methods (aligned with Flutter AppSettings & adhan package)
        const val METHOD_SINGAPORE = 0
        const val METHOD_MUSLIM_WORLD_LEAGUE = 1
        const val METHOD_EGYPTIAN = 2
        const val METHOD_UMM_AL_QURA = 3
        const val METHOD_DUBAI = 4
        const val METHOD_MOON_SIGHTING_COMMITTEE = 5
        const val METHOD_NORTH_AMERICA = 6
        const val METHOD_KUWAIT = 7
        const val METHOD_QATAR = 8
        const val METHOD_KARACHI = 9
        const val METHOD_TURKEY = 10
        const val METHOD_TEHRAN = 11

        // Madhabs
        const val MADHAB_SHAFI = 0
        const val MADHAB_HANAFI = 1

        // Prayer indices
        const val FAJR = 0
        const val SUNRISE = 1
        const val DHUHR = 2
        const val ASR = 3
        const val MAGHRIB = 4
        const val ISHA = 5

        private const val MINUTES_PER_HOUR = 60.0
        private const val SECONDS_PER_MINUTE = 60.0
        private const val MILLIS_PER_HOUR = 3_600_000.0
        private const val HOURS_PER_DAY = 24.0
        private const val DEGREES_PER_HOUR = 15.0
        private const val DEGREES_PER_CIRCLE = 360.0
        private const val HALF_DAY_HOURS = 12.0
        private const val SUNRISE_SUNSET_ALTITUDE = -0.833

        // Approximate local day-fractions for single-pass astronomical evaluation
        private const val APPROX_FAJR_DAY = 5.0 / 24.0
        private const val APPROX_SUNRISE_DAY = 6.0 / 24.0
        private const val APPROX_DHUHR_DAY = 12.0 / 24.0
        private const val APPROX_ASR_DAY = 13.0 / 24.0
        private const val APPROX_MAGHRIB_DAY = 18.0 / 24.0
        private const val APPROX_ISHA_DAY = 18.0 / 24.0

        private val METHOD_SPECS =
            arrayOf(
                // 0: Singapore / Indonesia / Malaysia
                MethodSpec(fajrAngle = 20.0, ishaAngle = 18.0, dhuhrAdjustMin = 1.0),
                // 1: Muslim World League
                MethodSpec(fajrAngle = 18.0, ishaAngle = 17.0, dhuhrAdjustMin = 1.0),
                // 2: Egyptian General Authority
                MethodSpec(fajrAngle = 19.5, ishaAngle = 17.5, dhuhrAdjustMin = 1.0),
                // 3: Umm Al-Qura University, Makkah (Isha = Maghrib + 90 min)
                MethodSpec(fajrAngle = 18.5, ishaAngle = 0.0, ishaIntervalMinutes = 90.0),
                // 4: Dubai
                MethodSpec(
                    fajrAngle = 18.2,
                    ishaAngle = 18.2,
                    sunriseAdjustMin = -3.0,
                    dhuhrAdjustMin = 3.0,
                    asrAdjustMin = 3.0,
                    maghribAdjustMin = 3.0,
                ),
                // 5: Moon Sighting Committee
                MethodSpec(
                    fajrAngle = 18.0,
                    ishaAngle = 18.0,
                    dhuhrAdjustMin = 5.0,
                    maghribAdjustMin = 3.0,
                ),
                // 6: North America (ISNA)
                MethodSpec(fajrAngle = 15.0, ishaAngle = 15.0, dhuhrAdjustMin = 1.0),
                // 7: Kuwait
                MethodSpec(fajrAngle = 18.0, ishaAngle = 17.5),
                // 8: Qatar (Isha = Maghrib + 90 min)
                MethodSpec(fajrAngle = 18.0, ishaAngle = 0.0, ishaIntervalMinutes = 90.0),
                // 9: University of Islamic Sciences, Karachi
                MethodSpec(fajrAngle = 18.0, ishaAngle = 18.0, dhuhrAdjustMin = 1.0),
                // 10: Turkey (Diyanet)
                MethodSpec(
                    fajrAngle = 18.0,
                    ishaAngle = 17.0,
                    sunriseAdjustMin = -7.0,
                    dhuhrAdjustMin = 5.0,
                    asrAdjustMin = 4.0,
                    maghribAdjustMin = 7.0,
                ),
                // 11: Tehran
                MethodSpec(fajrAngle = 17.7, ishaAngle = 14.0, maghribAngle = 4.5),
            )

        fun methodFromId(methodId: String): Int =
            when (methodId.lowercase(Locale.US)) {
                "muslim_world_league" -> METHOD_MUSLIM_WORLD_LEAGUE
                "egyptian" -> METHOD_EGYPTIAN
                "karachi" -> METHOD_KARACHI
                "umm_al_qura" -> METHOD_UMM_AL_QURA
                "dubai" -> METHOD_DUBAI
                "moon_sighting_committee" -> METHOD_MOON_SIGHTING_COMMITTEE
                "north_america" -> METHOD_NORTH_AMERICA
                "kuwait" -> METHOD_KUWAIT
                "qatar" -> METHOD_QATAR
                "turkey" -> METHOD_TURKEY
                "tehran" -> METHOD_TEHRAN
                "singapore" -> METHOD_SINGAPORE
                else -> METHOD_SINGAPORE
            }

        fun madhabFromId(madhabId: String): Int =
            when (madhabId.lowercase(Locale.US)) {
                "hanafi" -> MADHAB_HANAFI
                else -> MADHAB_SHAFI
            }
    }

    private var latitude = 0.0
    private var longitude = 0.0
    private var explicitTimeZone: Double? = null
    private var method = METHOD_SINGAPORE
    private var madhab = MADHAB_SHAFI
    private var zona: TimeZone = TimeZone.getDefault()
    private var date: Calendar = Calendar.getInstance()

    constructor(
        latitude: Double,
        longitude: Double,
        timeZone: Double,
        method: Int = METHOD_SINGAPORE,
        madhab: Int = MADHAB_SHAFI,
    ) {
        this.latitude = latitude
        this.longitude = longitude
        this.explicitTimeZone = timeZone
        this.method = method.coerceIn(0, METHOD_SPECS.lastIndex)
        this.madhab = madhab
    }

    constructor(
        latitude: Double,
        longitude: Double,
        method: Int = METHOD_SINGAPORE,
        madhab: Int = MADHAB_SHAFI,
        zona: TimeZone = TimeZone.getDefault(),
    ) {
        this.latitude = latitude
        this.longitude = longitude
        this.explicitTimeZone = null
        this.method = method.coerceIn(0, METHOD_SPECS.lastIndex)
        this.madhab = madhab
        this.zona = zona
        this.date = Calendar.getInstance(zona)
    }

    /**
     * Sets calculation date. [month] follows [Calendar.MONTH] (0-indexed: 0 = January).
     */
    fun setDate(
        year: Int,
        month: Int,
        day: Int,
    ) {
        date.set(Calendar.YEAR, year)
        date.set(Calendar.MONTH, month)
        date.set(Calendar.DAY_OF_MONTH, day)
    }

    fun getPrayerTimes(): DoubleArray {
        val year = date.get(Calendar.YEAR)
        val month = date.get(Calendar.MONTH) + 1
        val day = date.get(Calendar.DAY_OF_MONTH)
        val timeZoneHours = selisihJam()

        val julianDayBase = getJulianDay(year, month, day) - longitude / (DEGREES_PER_HOUR * HOURS_PER_DAY)
        val spec = METHOD_SPECS[method]

        val tzOffset = timeZoneHours - longitude / DEGREES_PER_HOUR

        val dhuhrSolar = computeMidDay(julianDayBase, APPROX_DHUHR_DAY)
        val sunriseSolar = computeSunAngleTime(julianDayBase, SUNRISE_SUNSET_ALTITUDE, APPROX_SUNRISE_DAY, isMorning = true)
        val sunsetSolar = computeSunAngleTime(julianDayBase, SUNRISE_SUNSET_ALTITUDE, APPROX_MAGHRIB_DAY, isMorning = false)
        val fajrSolar = computeSunAngleTime(julianDayBase, -spec.fajrAngle, APPROX_FAJR_DAY, isMorning = true)

        val asrFactor = if (madhab == MADHAB_HANAFI) 2.0 else 1.0
        val asrSolar = computeAsrTime(julianDayBase, asrFactor)

        val maghribSolar =
            if (spec.maghribAngle != null) {
                computeSunAngleTime(julianDayBase, -spec.maghribAngle, APPROX_MAGHRIB_DAY, isMorning = false)
            } else {
                sunsetSolar
            }

        val fajr = fajrSolar + tzOffset
        val sunrise = sunriseSolar + tzOffset + spec.sunriseAdjustMin / MINUTES_PER_HOUR
        val dhuhr = dhuhrSolar + tzOffset + spec.dhuhrAdjustMin / MINUTES_PER_HOUR
        val asr = asrSolar + tzOffset + spec.asrAdjustMin / MINUTES_PER_HOUR
        val maghrib = maghribSolar + tzOffset + spec.maghribAdjustMin / MINUTES_PER_HOUR
        val isha =
            if (spec.ishaIntervalMinutes != null) {
                maghrib + spec.ishaIntervalMinutes / MINUTES_PER_HOUR
            } else {
                computeSunAngleTime(julianDayBase, -spec.ishaAngle, APPROX_ISHA_DAY, isMorning = false) + tzOffset
            }

        return doubleArrayOf(fajr, sunrise, dhuhr, asr, maghrib, isha)
    }

    /** Selisih jam dari UTC untuk tanggal yang sedang dipakai. */
    private fun selisihJam(): Double = explicitTimeZone ?: (zona.getOffset(date.timeInMillis) / MILLIS_PER_HOUR)

    /**
     * Saat sebenarnya dari [jam] hasil [getPrayerTimes] pada tanggal yang sama. Selisih jamnya
     * dikurangkan lagi, jadi tetap tepat di hari pergantian DST.
     */
    fun keMillis(jam: Double): Long {
        val tengahMalamUtc =
            Calendar.getInstance(TimeZone.getTimeZone("UTC")).apply {
                clear()
                set(date.get(Calendar.YEAR), date.get(Calendar.MONTH), date.get(Calendar.DAY_OF_MONTH))
            }.timeInMillis
        val detik = ((jam - selisihJam()) * MINUTES_PER_HOUR * SECONDS_PER_MINUTE).roundToLong()
        return tengahMalamUtc + detik * 1000L
    }

    fun getNextPrayerTime(): Pair<Int, Double> {
        val prayerTimes = getPrayerTimes()
        val currentTime = getCurrentTime()

        for (i in prayerTimes.indices) {
            if (i == SUNRISE) continue
            if (prayerTimes[i] > currentTime) {
                return Pair(i, prayerTimes[i])
            }
        }

        date.add(Calendar.DAY_OF_MONTH, 1)
        val nextDayPrayerTimes = getPrayerTimes()
        date.add(Calendar.DAY_OF_MONTH, -1)
        return Pair(FAJR, nextDayPrayerTimes[FAJR])
    }

    private fun getJulianDay(
        year: Int,
        month: Int,
        day: Int,
    ): Double {
        var y = year
        var m = month
        if (m <= 2) {
            y -= 1
            m += 12
        }
        val a = floor(y / 100.0)
        val b = 2.0 - a + floor(a / 4.0)
        return floor(365.25 * (y + 4716)) + floor(30.6001 * (m + 1)) + day + b - 1524.5
    }

    private fun computeSunPosition(julianDay: Double): SunPosition {
        val d = julianDay - 2451545.0
        val g = fixAngle(357.529 + 0.98560028 * d)
        val q = fixAngle(280.459 + 0.98564736 * d)
        val eclipticLon = fixAngle(q + 1.915 * sinDeg(g) + 0.020 * sinDeg(2.0 * g))
        val obliquity = 23.439 - 0.00000036 * d

        val rightAscensionHours =
            fixHour(atan2Deg(cosDeg(obliquity) * sinDeg(eclipticLon), cosDeg(eclipticLon)) / DEGREES_PER_HOUR)
        val declination = asinDeg(sinDeg(obliquity) * sinDeg(eclipticLon))
        val equationOfTime = fixHour(q / DEGREES_PER_HOUR - rightAscensionHours + HALF_DAY_HOURS) - HALF_DAY_HOURS

        return SunPosition(equationOfTime = equationOfTime, declination = declination)
    }

    private fun computeMidDay(
        julianDayBase: Double,
        approxDayFraction: Double,
    ): Double {
        val eqt = computeSunPosition(julianDayBase + approxDayFraction).equationOfTime
        return fixHour(HALF_DAY_HOURS - eqt)
    }

    private fun computeSunAngleTime(
        julianDayBase: Double,
        altitudeDegrees: Double,
        approxDayFraction: Double,
        isMorning: Boolean,
    ): Double {
        val sunPos = computeSunPosition(julianDayBase + approxDayFraction)
        val noon = fixHour(HALF_DAY_HOURS - sunPos.equationOfTime)
        val hourAngleDeg = computeHourAngle(latitude, sunPos.declination, altitudeDegrees)
        val deltaHours = hourAngleDeg / DEGREES_PER_HOUR
        return if (isMorning) noon - deltaHours else noon + deltaHours
    }

    private fun computeAsrTime(
        julianDayBase: Double,
        shadowFactor: Double,
    ): Double {
        val sunPos = computeSunPosition(julianDayBase + APPROX_ASR_DAY)
        val angleDeg = atanDeg(1.0 / (shadowFactor + tanDeg(abs(latitude - sunPos.declination))))
        return computeSunAngleTime(julianDayBase, angleDeg, APPROX_ASR_DAY, isMorning = false)
    }

    private fun computeHourAngle(
        lat: Double,
        decl: Double,
        altitudeDeg: Double,
    ): Double {
        val denominator = cosDeg(lat) * cosDeg(decl)
        if (abs(denominator) < 1e-10) {
            return 0.0
        }
        val cosH = ((sinDeg(altitudeDeg) - sinDeg(lat) * sinDeg(decl)) / denominator).coerceIn(-1.0, 1.0)
        return acosDeg(cosH)
    }

    private fun fixAngle(angle: Double): Double {
        val normalized = angle - DEGREES_PER_CIRCLE * floor(angle / DEGREES_PER_CIRCLE)
        return if (normalized < 0.0) normalized + DEGREES_PER_CIRCLE else normalized
    }

    private fun fixHour(hour: Double): Double {
        val normalized = hour - HOURS_PER_DAY * floor(hour / HOURS_PER_DAY)
        return if (normalized < 0.0) normalized + HOURS_PER_DAY else normalized
    }

    private fun sinDeg(deg: Double): Double = sin(Math.toRadians(deg))

    private fun cosDeg(deg: Double): Double = cos(Math.toRadians(deg))

    private fun tanDeg(deg: Double): Double = tan(Math.toRadians(deg))

    private fun asinDeg(x: Double): Double = Math.toDegrees(asin(x.coerceIn(-1.0, 1.0)))

    private fun acosDeg(x: Double): Double = Math.toDegrees(acos(x.coerceIn(-1.0, 1.0)))

    private fun atanDeg(x: Double): Double = Math.toDegrees(atan(x))

    private fun atan2Deg(
        y: Double,
        x: Double,
    ): Double = Math.toDegrees(atan2(y, x))

    private fun getCurrentTime(): Double {
        val now = Calendar.getInstance(zona)
        val hours = now.get(Calendar.HOUR_OF_DAY)
        val minutes = now.get(Calendar.MINUTE)
        val seconds = now.get(Calendar.SECOND)
        return hours + minutes / MINUTES_PER_HOUR + seconds / (MINUTES_PER_HOUR * SECONDS_PER_MINUTE)
    }

    fun formatTime(time: Double): String {
        val normalized = fixHour(time)
        val hours = floor(normalized).toInt()
        val minutesFloat = (normalized - hours) * MINUTES_PER_HOUR
        val minutes = floor(minutesFloat).toInt()
        val seconds = floor((minutesFloat - minutes) * SECONDS_PER_MINUTE).toInt()
        return String.format(Locale.US, "%02d:%02d:%02d", hours, minutes, seconds)
    }

    fun getPrayerName(prayerIndex: Int): String =
        when (prayerIndex) {
            FAJR -> "Subuh"
            SUNRISE -> "Terbit"
            DHUHR -> "Dzuhur"
            ASR -> "Ashar"
            MAGHRIB -> "Maghrib"
            ISHA -> "Isya"
            else -> "Unknown"
        }
}
