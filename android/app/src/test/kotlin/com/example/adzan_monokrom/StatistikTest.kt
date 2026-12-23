package com.example.adzan_monokrom

import com.example.adzan_monokrom.helpers.Statistik
import com.example.adzan_monokrom.helpers.Statistik.Pakai
import org.junit.Assert.assertEquals
import org.junit.Test
import java.time.LocalDate

class StatistikTest {
    @Test
    fun `pertama kali mengirim pasang aktif dan bulan`() {
        assertEquals(listOf("pasang", "aktif", "bulan"), Statistik.perluDikirim(Pakai(), LocalDate.parse("2026-12-23")))
    }

    @Test
    fun `tetap dikirim sekali sesudah 7 hari`() {
        val p = Pakai(mulai = "2026-12-28", aktif = "2027-01-03", bulan = "2027-01")
        assertEquals(emptyList<String>(), Statistik.perluDikirim(p, LocalDate.parse("2027-01-03")))
        assertEquals(listOf("aktif", "tetap"), Statistik.perluDikirim(p, LocalDate.parse("2027-01-04")))
        assertEquals(listOf("aktif"), Statistik.perluDikirim(p.copy(tetap = true), LocalDate.parse("2027-01-04")))
    }
}
