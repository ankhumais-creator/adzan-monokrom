package com.example.adzan_monokrom.helpers

import android.content.Context
import android.content.pm.ApplicationInfo
import android.os.Build
import androidx.core.content.edit
import org.json.JSONObject
import java.net.HttpURLConnection
import java.net.URL
import java.time.LocalDate
import java.time.temporal.ChronoUnit
import java.util.concurrent.atomic.AtomicBoolean
import kotlin.concurrent.thread

/**
 * Hitungan pemakaian tanpa identitas: pasang dan tetap sekali seumur pemasangan, aktif per hari,
 * bulan per bulan. Penandanya hanya disimpan di HP.
 */
object Statistik {
    private const val ALAMAT = "https://api.kodokapp.com/api/events"
    private const val BATAS_MS = 10_000

    private val sedangKirim = AtomicBoolean(false)

    data class Pakai(
        val mulai: String? = null,
        val aktif: String? = null,
        val bulan: String? = null,
        val tetap: Boolean = false,
    )

    fun perluDikirim(
        p: Pakai,
        hariIni: LocalDate,
    ): List<String> =
        buildList {
            if (p.mulai == null) add("pasang")
            if (p.aktif != hariIni.toString()) add("aktif")
            if (p.bulan != hariIni.toString().take(7)) add("bulan")
            if (p.mulai != null && !p.tetap && ChronoUnit.DAYS.between(LocalDate.parse(p.mulai), hariIni) >= 7) {
                add("tetap")
            }
        }

    fun catat(context: Context) {
        val app = context.applicationContext
        // Build debug tidak ikut dihitung.
        if (app.applicationInfo.flags and ApplicationInfo.FLAG_DEBUGGABLE != 0) return
        if (!sedangKirim.compareAndSet(false, true)) return
        thread {
            try {
                kirimSemua(app)
            } catch (_: Exception) {
                // Diam: dicoba lagi pada pemakaian berikutnya.
            } finally {
                sedangKirim.set(false)
            }
        }
    }

    private fun kirimSemua(context: Context) {
        val simpanan = context.getSharedPreferences("statistik_pakai", Context.MODE_PRIVATE)
        val hariIni = LocalDate.now()
        val pakai =
            Pakai(
                mulai = simpanan.getString("mulai", null),
                aktif = simpanan.getString("aktif", null),
                bulan = simpanan.getString("bulan", null),
                tetap = simpanan.getBoolean("tetap", false),
            )
        val versi = context.packageManager.getPackageInfo(context.packageName, 0).versionName
        for (jenis in perluDikirim(pakai, hariIni)) {
            val isi =
                JSONObject()
                    .put("event", "${jenis}_adzan")
                    .put("brand", Build.BRAND)
                    .put("android", Build.VERSION.RELEASE)
                    .put("appVersion", versi)
            if (!kirim(isi.toString())) continue
            simpanan.edit {
                when (jenis) {
                    "pasang" -> putString("mulai", hariIni.toString())
                    "aktif" -> putString("aktif", hariIni.toString())
                    "bulan" -> putString("bulan", hariIni.toString().take(7))
                    else -> putBoolean("tetap", true)
                }
            }
        }
    }

    private fun kirim(isi: String): Boolean {
        val sambungan = URL(ALAMAT).openConnection() as HttpURLConnection
        return try {
            sambungan.connectTimeout = BATAS_MS
            sambungan.readTimeout = BATAS_MS
            sambungan.requestMethod = "POST"
            sambungan.doOutput = true
            sambungan.setRequestProperty("Content-Type", "text/plain")
            sambungan.outputStream.use { it.write(isi.toByteArray()) }
            sambungan.responseCode in 200..299
        } finally {
            sambungan.disconnect()
        }
    }
}
