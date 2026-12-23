# Adzan Monokrom

Aplikasi jadwal waktu sholat dengan desain monokrom minimalis dan elegan. Dibangun dengan **Flutter + Native Android Kotlin (`AlarmManager` + Foreground Service)** untuk penjadwalan alarm adzan yang akurat, offline-first, dan andal di Android 12–16 (termasuk HyperOS/MIUI).

![Flutter](https://img.shields.io/badge/Flutter-3.38-02569B?style=for-the-badge&logo=flutter&logoColor=white)
![Kotlin](https://img.shields.io/badge/Kotlin-Native-7F52FF?style=for-the-badge&logo=kotlin&logoColor=white)
![Android](https://img.shields.io/badge/Android-7.0+-3DDC84?style=for-the-badge&logo=android&logoColor=white)
![License](https://img.shields.io/badge/License-MIT-green?style=for-the-badge)

Unduh APK-nya di [kodokapp.com/adzan](https://kodokapp.com/adzan). Nama paketnya `id.adzan.monokrom`.

## Fitur Utama

### Waktu Sholat
- Kalkulasi astronomi offline akurat untuk seluruh lokasi dunia (selaras antara package `adhan` di Flutter dan `PrayerTimeCalculator.kt` di Kotlin).
- 7 waktu: Imsak, Subuh, Terbit, Dzuhur, Ashar, Maghrib, Isya.
- Countdown timer real-time.
- 11 metode perhitungan (Singapore/Kemenag, MWL, Egyptian, Karachi, Umm Al-Qura, Dubai, Qatar, Kuwait, Turkey, Tehran, ISNA) + Madhab Syafi'i & Hanafi.
- Kalender Hijriah otomatis.

### Native Android AlarmManager & Foreground Service
Menggunakan arsitektur native Kotlin yang hemat baterai dan tidak bergantung pada proses Flutter saat di background:
- **Exact Alarm (`AlarmClockInfo`)**: Bypass Doze mode dan Battery Saver, lengkap dengan fallback aman jika izin exact alarm dicabut di Android 12+.
- **After-Isya Safety Net**: Bila seluruh waktu sholat hari ini sudah lewat, Subuh besok langsung dijadwalkan sekaligus bersama midnight reschedule (`00:05`).
- **Sinkronisasi Pengaturan Penuh (`AdzanPrefs`)**: Koordinat presisi `Double`, metode perhitungan, madhab, status suara, volume adzan, getar, dan toggle notifikasi tersinkronisasi antara Flutter dan native Kotlin.
- **MediaPlayback Foreground Service (`AdzanService`)**: Pemutaran adzan native melalui `USAGE_ALARM`, `AudioFocusRequest`, `WakeLock`, getar, tombol aksi **"Hentikan Adzan"** langsung dari notifikasi, serta tombol **"Tes Adzan & Notifikasi"** di Pengaturan untuk menguji suara, volume, getar, dan notifikasi secara instan tanpa mengubah konfigurasi yang belum disimpan.
- **Auto-Reschedule (`BootReceiver`)**: Otomatis menjadwalkan ulang alarm saat perangkat restart, perubahan zona waktu/jam sistem, atau pembaruan aplikasi.
- **Panduan Izin Terintegrasi**: Kartu status izin Penghemat Baterai & Alarm Tepat Waktu langsung di halaman Pengaturan (dengan panduan khusus Xiaomi/HyperOS, OPPO, Samsung, Vivo, Huawei).

### Tema Tampilan & Tipografi 100% Offline
- **Monokrom Obsidian (Default)**: Hitam pekat OLED minimalis dengan animasi partikel halus.
- **Sakura Islami (Adaptive)**: Perpaduan kelopak sakura jatuh (kurva Bézier `CustomPainter` murni), ranting sakura sudut minimalis, ornamen geometri Islam (*Rub el Hizb*), dan tipografi **Modern Kufi** (`Reem Kufi` + `Amiri`). Beradaptasi otomatis mengikuti **4 fase waktu sholat**: *Asa-zakura* (Fajar), *Haru* (Siang terang ala kertas *washi*), *Yūyake* (Senja Maghrib), dan *Yozakura* (Malam gelap AMOLED), dilengkapi panel **Preview 4 Fase Adaptif** langsung di halaman Pengaturan.
- **Bundled Fonts 100% Offline**: Seluruh font (`Inter`, `Reem Kufi`, `Amiri`) dibundel lokal di `assets/fonts/` tanpa bergantung pada koneksi internet saat runtime.

### Kompas Kiblat, Tasbih, & Ayat Harian
- **Kompas Kiblat + Haptic Qibla Lock**: Arah kiblat berdasarkan koordinat GPS/manual, panduan arah putar (`Putar ke kanan/kiri X°`), **Qibla Lock** dengan getar haptic & glow saat presisi (±3° dengan hysteresis ±5°), serta **Indikator Kalibrasi Magnetometer** dengan panduan gerak angka 8 saat akurasi sensor rendah.
- **Tasbih Digital**: Counter dengan target 33/set, getar haptic, dan tombol reset.
- **Ayat Harian**: Ayat acak Al-Qur'an (Arab + terjemahan Indonesia) dengan fallback offline.
- **Hitungan Pemakaian**: Aplikasi mengirim hitungan tanpa identitas ke api.kodokapp.com (pertama dipakai, per hari, per bulan, dan setelah 7 hari), beserta merek HP, versi Android, dan versi aplikasi. Build debug tidak mengirim.
- **Swipe Navigation**: Navigasi geser antar tampilan Jam ↔ Kompas Kiblat ↔ Tasbih.

## Arsitektur

```text
lib/                                         # Flutter Layer
├── main.dart                                # Entry point, HomePage, banner kontrol Hentikan Adzan
├── core/
│   ├── services/
│   │   └── battery_optimization_helper.dart # Delegasi izin baterai & panduan OEM
│   └── theme/
│       └── app_theme.dart                   # ThemeExtension & 4-fase adaptive Sakura Islami
├── services/
│   └── adzan_channel.dart                   # Unified MethodChannel bridge ke Kotlin
├── features/
│   ├── adzan/full_screen_adzan_page.dart    # Halaman full-screen adzan (opsional)
│   ├── compass/qibla_compass_view.dart      # Kompas kiblat
│   ├── home/clock_view.dart                 # Countdown waktu sholat
│   ├── settings/
│   │   ├── settings_page.dart               # Pengaturan tema, metode, suara, lokasi, notifikasi
│   │   └── notification_settings_section.dart
│   └── tasbih/tasbih_view.dart              # Tasbih digital
├── models/app_settings.dart                 # Model preferensi user
├── providers/
│   ├── prayer_provider.dart                 # State waktu sholat & countdown
│   ├── location_provider.dart               # GPS & reverse geocoding
│   └── settings_provider.dart               # Persistensi pengaturan
└── widgets/
    ├── particle_background.dart             # Animasi partikel terisolasi RepaintBoundary
    ├── sakura_islamic_backdrop.dart         # CustomPainter kelopak sakura, ranting, & Rub el Hizb
    └── loading_widget.dart

android/app/src/main/kotlin/com/example/adzan_monokrom/
├── MainActivity.kt                          # Unified MethodChannel handler
├── AdzanAlarmScheduler.kt                   # AlarmManager scheduling & cancellation
├── AdzanAlarmReceiver.kt                    # Trigger alarm, midnight reschedule, stop action
├── AdzanService.kt                          # MediaPlayback Foreground Service
├── BootReceiver.kt                          # Reschedule setelah boot/timezone/update
├── PrayerTimeCalculator.kt                  # Kalkulasi astronomi offline (11 metode + 2 madhab)
└── helpers/
    ├── AdzanPrefs.kt                        # SharedPreferences terpadu
    ├── AudioHelper.kt                       # MediaPlayer USAGE_ALARM + AudioFocus + volume
    ├── NotificationHelper.kt                # Channel v2, heads-up alarm alert, tombol stop
    ├── VibrationHelper.kt                   # Haptic feedback (Android O–16)
    └── WakeLockHelper.kt                    # Partial & screen WakeLock
```

## Quick Start

```bash
# Install dependencies Flutter
flutter pub get

# Generate launcher & adaptive icons (bila mengubah assets/icon.png)
dart run tool/generate_icons.dart

# Analisis & unit test Flutter
flutter analyze
flutter test

# Unit test Kotlin (Android)
cd android && ./gradlew :app:testDebugUnitTest :app:ktlintCheck

# Build & install APK debug
flutter build apk --debug
flutter install --debug

# Build APK rilis per jenis prosesor
flutter build apk --release --split-per-abi --target-platform android-arm,android-arm64
```

APK rilis ditandatangani dengan kunci di `android/key.properties` (`storeFile`, `storePassword`, `keyAlias`, `keyPassword`). Tanpa berkas itu, rilis memakai kunci debug.

## Tips Pengguna Xiaomi / HyperOS (MIUI)
Untuk keandalan maksimal saat layar mati atau setelah restart:
1. Buka **Pengaturan** di dalam aplikasi → ketuk kartu **Penghemat Baterai** → pilih **Tanpa Batasan**.
2. Aktifkan **Autostart** di *Pengaturan HP > Aplikasi > Adzan Monokrom*.
3. Pastikan izin **Notifikasi** dan **Alarm Tepat Waktu** aktif.

## Lisensi
- Kode: MIT, lihat [LICENSE](LICENSE).
- Font Inter, Reem Kufi, dan Amiri: SIL Open Font License, lihat folder [lisensi](lisensi).
- Rekaman suara adzan (`assets/audio/adzan.mp3` dan `android/app/src/main/res/raw/adzan.mp3`) tidak termasuk lisensi MIT. Ganti dengan rekamanmu sendiri kalau menyebarkan versi lain.
