package com.example.adzan_monokrom

import org.junit.Assert.assertEquals
import org.junit.Assert.assertTrue
import org.junit.Test
import java.util.Calendar
import java.util.TimeZone
import kotlin.math.abs

class PrayerTimeCalculatorTest {
    private fun assertWithinMinutes(
        label: String,
        expectedHours: Double,
        actualHours: Double,
        toleranceMinutes: Double = 2.0,
    ) {
        val diffMinutes = abs(expectedHours - actualHours) * 60.0
        assertTrue(
            "$label mismatch: expected=${hoursToStr(
                expectedHours,
            )} actual=${hoursToStr(actualHours)} (diff=${"%.2f".format(diffMinutes)} min)",
            diffMinutes <= toleranceMinutes,
        )
    }

    private fun hoursToStr(hours: Double): String {
        val h = hours.toInt()
        val m = ((hours - h) * 60.0).toInt()
        return "%02d:%02d".format(h, m)
    }

    private fun hm(
        hour: Int,
        minute: Int,
    ): Double = hour + minute / 60.0

    @Test
    fun `Jakarta June 15 2026 Singapore Shafi matches Flutter adhan package within 2 minutes`() {
        val calc =
            PrayerTimeCalculator(
                latitude = -6.2088,
                longitude = 106.8456,
                timeZone = 7.0,
                method = PrayerTimeCalculator.METHOD_SINGAPORE,
                madhab = PrayerTimeCalculator.MADHAB_SHAFI,
            )
        calc.setDate(2026, Calendar.JUNE, 15)
        val times = calc.getPrayerTimes()

        // Ground truth from Dart adhan 2.0.0+1 package:
        // Fajr=04:36, Sunrise=06:00, Dhuhr=11:54, Asr=15:15, Maghrib=17:46, Isha=19:01
        assertWithinMinutes("Fajr", hm(4, 36), times[PrayerTimeCalculator.FAJR])
        assertWithinMinutes("Sunrise", hm(6, 0), times[PrayerTimeCalculator.SUNRISE])
        assertWithinMinutes("Dhuhr", hm(11, 54), times[PrayerTimeCalculator.DHUHR])
        assertWithinMinutes("Asr", hm(15, 15), times[PrayerTimeCalculator.ASR])
        assertWithinMinutes("Maghrib", hm(17, 46), times[PrayerTimeCalculator.MAGHRIB])
        assertWithinMinutes("Isha", hm(19, 1), times[PrayerTimeCalculator.ISHA])
    }

    @Test
    fun `Jakarta June 15 2026 Singapore Hanafi produces later Asr matching adhan package`() {
        val calc =
            PrayerTimeCalculator(
                latitude = -6.2088,
                longitude = 106.8456,
                timeZone = 7.0,
                method = PrayerTimeCalculator.METHOD_SINGAPORE,
                madhab = PrayerTimeCalculator.MADHAB_HANAFI,
            )
        calc.setDate(2026, Calendar.JUNE, 15)
        val times = calc.getPrayerTimes()

        // Dart adhan Hanafi Asr = 16:08
        assertWithinMinutes("Hanafi Asr", hm(16, 8), times[PrayerTimeCalculator.ASR])
    }

    @Test
    fun `Jakarta January 15 2026 Singapore Shafi matches adhan package`() {
        val calc =
            PrayerTimeCalculator(
                latitude = -6.2088,
                longitude = 106.8456,
                timeZone = 7.0,
                method = PrayerTimeCalculator.METHOD_SINGAPORE,
                madhab = PrayerTimeCalculator.MADHAB_SHAFI,
            )
        calc.setDate(2026, Calendar.JANUARY, 15)
        val times = calc.getPrayerTimes()

        // Dart adhan: Fajr=04:25, Sunrise=05:49, Dhuhr=12:03, Asr=15:27, Maghrib=18:15, Isha=19:30
        assertWithinMinutes("Fajr", hm(4, 25), times[PrayerTimeCalculator.FAJR])
        assertWithinMinutes("Sunrise", hm(5, 49), times[PrayerTimeCalculator.SUNRISE])
        assertWithinMinutes("Dhuhr", hm(12, 3), times[PrayerTimeCalculator.DHUHR])
        assertWithinMinutes("Asr", hm(15, 27), times[PrayerTimeCalculator.ASR])
        assertWithinMinutes("Maghrib", hm(18, 15), times[PrayerTimeCalculator.MAGHRIB])
        assertWithinMinutes("Isha", hm(19, 30), times[PrayerTimeCalculator.ISHA])
    }

    @Test
    fun `Makkah Umm Al-Qura sets Isha exactly 90 minutes after Maghrib`() {
        val calc =
            PrayerTimeCalculator(
                latitude = 21.4225,
                longitude = 39.8262,
                timeZone = 3.0,
                method = PrayerTimeCalculator.METHOD_UMM_AL_QURA,
                madhab = PrayerTimeCalculator.MADHAB_SHAFI,
            )
        calc.setDate(2026, Calendar.JUNE, 15)
        val times = calc.getPrayerTimes()

        // Dart adhan: Fajr=04:10, Sunrise=05:38, Dhuhr=12:21, Asr=15:41, Maghrib=19:04, Isha=20:34
        assertWithinMinutes("Fajr", hm(4, 10), times[PrayerTimeCalculator.FAJR])
        assertWithinMinutes("Sunrise", hm(5, 38), times[PrayerTimeCalculator.SUNRISE])
        assertWithinMinutes("Dhuhr", hm(12, 21), times[PrayerTimeCalculator.DHUHR])
        assertWithinMinutes("Asr", hm(15, 41), times[PrayerTimeCalculator.ASR])
        assertWithinMinutes("Maghrib", hm(19, 4), times[PrayerTimeCalculator.MAGHRIB])
        assertWithinMinutes("Isha", hm(20, 34), times[PrayerTimeCalculator.ISHA])

        val diffMin = (times[PrayerTimeCalculator.ISHA] - times[PrayerTimeCalculator.MAGHRIB]) * 60.0
        assertEquals(90.0, diffMin, 0.01)
    }

    @Test
    fun `Dubai and Turkey methods apply minute adjustments matching adhan package`() {
        val dubai =
            PrayerTimeCalculator(
                latitude = 25.2048,
                longitude = 55.2708,
                timeZone = 4.0,
                method = PrayerTimeCalculator.METHOD_DUBAI,
            ).apply { setDate(2026, Calendar.JUNE, 15) }
        val dubaiTimes = dubai.getPrayerTimes()
        // Dart adhan: Fajr=03:58, Sunrise=05:25, Dhuhr=12:22, Asr=15:45, Maghrib=19:13, Isha=20:41
        assertWithinMinutes("Dubai Fajr", hm(3, 58), dubaiTimes[PrayerTimeCalculator.FAJR])
        assertWithinMinutes("Dubai Dhuhr", hm(12, 22), dubaiTimes[PrayerTimeCalculator.DHUHR])
        assertWithinMinutes("Dubai Maghrib", hm(19, 13), dubaiTimes[PrayerTimeCalculator.MAGHRIB])

        val istanbul =
            PrayerTimeCalculator(
                latitude = 41.0082,
                longitude = 28.9784,
                timeZone = 3.0,
                method = PrayerTimeCalculator.METHOD_TURKEY,
            ).apply { setDate(2026, Calendar.JUNE, 15) }
        val turkeyTimes = istanbul.getPrayerTimes()
        // Dart adhan: Fajr=03:24, Sunrise=05:24, Dhuhr=13:10, Asr=17:10, Maghrib=20:45, Isha=22:36
        assertWithinMinutes("Istanbul Fajr", hm(3, 24), turkeyTimes[PrayerTimeCalculator.FAJR], toleranceMinutes = 3.0)
        assertWithinMinutes("Istanbul Dhuhr", hm(13, 10), turkeyTimes[PrayerTimeCalculator.DHUHR])
        assertWithinMinutes("Istanbul Maghrib", hm(20, 45), turkeyTimes[PrayerTimeCalculator.MAGHRIB])
    }

    @Test
    fun `all calculation methods produce valid strictly increasing prayer times`() {
        val methodIds =
            listOf(
                "singapore",
                "muslim_world_league",
                "egyptian",
                "karachi",
                "umm_al_qura",
                "dubai",
                "qatar",
                "kuwait",
                "turkey",
                "tehran",
                "north_america",
            )

        for (id in methodIds) {
            val calc =
                PrayerTimeCalculator(
                    latitude = -6.2088,
                    longitude = 106.8456,
                    timeZone = 7.0,
                    method = PrayerTimeCalculator.methodFromId(id),
                )
            calc.setDate(2026, Calendar.JUNE, 15)
            val times = calc.getPrayerTimes()

            for (t in times) {
                assertTrue("Method $id produced NaN or out-of-range hour: $t", !t.isNaN() && t in 0.0..24.0)
            }
            for (i in 0 until times.size - 1) {
                assertTrue(
                    "Method $id out of order at index $i: ${times[i]} >= ${times[i + 1]}",
                    times[i] < times[i + 1],
                )
            }
        }
    }

    private fun dzuhurMillis(
        latitude: Double,
        longitude: Double,
        zona: String,
        month: Int,
        day: Int,
    ): Long {
        val calc = PrayerTimeCalculator(latitude, longitude, zona = TimeZone.getTimeZone(zona))
        calc.setDate(2026, month, day)
        return calc.keMillis(calc.getPrayerTimes()[PrayerTimeCalculator.DHUHR])
    }

    @Test
    fun `keMillis for a city zone is the same instant as UTC on DST change days`() {
        val newYork = dzuhurMillis(40.7128, -74.006, "America/New_York", Calendar.MARCH, 8)
        val newYorkUtc = dzuhurMillis(40.7128, -74.006, "UTC", Calendar.MARCH, 8)
        assertTrue("New York: $newYork vs $newYorkUtc", abs(newYork - newYorkUtc) <= 1000)

        val kairo = dzuhurMillis(30.0444, 31.2357, "Africa/Cairo", Calendar.APRIL, 24)
        val kairoUtc = dzuhurMillis(30.0444, 31.2357, "UTC", Calendar.APRIL, 24)
        assertTrue("Cairo: $kairo vs $kairoUtc", abs(kairo - kairoUtc) <= 1000)
    }

    @Test
    fun `keMillis for a city zone does not follow the phone zone`() {
        val asli = TimeZone.getDefault()
        try {
            val hasil =
                listOf("Asia/Jakarta", "America/Los_Angeles", "Pacific/Auckland").map {
                    TimeZone.setDefault(TimeZone.getTimeZone(it))
                    dzuhurMillis(40.7128, -74.006, "America/New_York", Calendar.MARCH, 8)
                }
            assertEquals(1, hasil.toSet().size)
        } finally {
            TimeZone.setDefault(asli)
        }
    }

    @Test
    fun `high latitude coordinates do not produce NaN`() {
        // Reykjavik in summer
        val calc =
            PrayerTimeCalculator(
                latitude = 64.1466,
                longitude = -21.9426,
                timeZone = 0.0,
                method = PrayerTimeCalculator.METHOD_MUSLIM_WORLD_LEAGUE,
            )
        calc.setDate(2026, Calendar.JUNE, 21)
        val times = calc.getPrayerTimes()

        for (t in times) {
            assertTrue("High latitude produced NaN", !t.isNaN())
        }
    }
}
