package com.example.adzan_monokrom

import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Test

class BahasaTest {
    @Test
    fun `otomatis Inggris hanya kalau bahasa HP dan zonanya bukan Indonesia`() {
        assertTrue(Bahasa.otomatisInggris(listOf("en"), "America/New_York"))
        assertTrue(Bahasa.otomatisInggris(listOf("ms", "ar"), "Asia/Kuala_Lumpur"))
        assertFalse(Bahasa.otomatisInggris(listOf("id"), "America/New_York"))
        assertFalse(Bahasa.otomatisInggris(listOf("en", "in"), "Europe/London"))
        assertFalse(Bahasa.otomatisInggris(listOf("en"), "Asia/Jakarta"))
        assertFalse(Bahasa.otomatisInggris(listOf("en"), "Asia/Jayapura"))
    }
}
