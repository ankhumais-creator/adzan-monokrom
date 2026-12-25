# Adzan Monokrom

[Bahasa Indonesia](#bahasa-indonesia)

A quiet, black-and-white prayer times app for Android. Prayer times are calculated on the phone, so they work without internet. Free, no ads, in English and Indonesian.

![Flutter](https://img.shields.io/badge/Flutter-3.38-02569B?style=for-the-badge&logo=flutter&logoColor=white)
![Kotlin](https://img.shields.io/badge/Kotlin-Native-7F52FF?style=for-the-badge&logo=kotlin&logoColor=white)
![Android](https://img.shields.io/badge/Android-7.0+-3DDC84?style=for-the-badge&logo=android&logoColor=white)
![License](https://img.shields.io/badge/License-MIT-green?style=for-the-badge)

Download the APK at [kodokapp.com/en/adzan](https://kodokapp.com/en/adzan). The package name is `id.adzan.monokrom`.

## What it does

- **Prayer times** anywhere in the world: Fajr, Sunrise, Dhuhr, Asr, Maghrib, Isha, plus Imsak, with a live countdown and the Hijri date. 11 calculation methods, Shafi’i and Hanafi Asr. New installs pick the method used in your country.
- **Adhan that fires on time:** exact alarms, a foreground service for playback, a "Stop adhan" button in the notification, and automatic rescheduling after a restart, time change, or update.
- **Qibla compass** corrected to true north, with a turn left/right hint, a vibration when you’re facing the qibla, and a calibration warning.
- **Tasbih counter** and a **daily verse** (Saheeh International in English).
- **Two themes:** plain black, and Islamic Sakura with four looks that follow the prayer times. All fonts are bundled.

If GPS is off, the app falls back to a saved place and says so at the top. Set your own under Settings, Manual location.

## Build it yourself

```bash
flutter pub get
flutter analyze
flutter test
cd android && ./gradlew :app:testDebugUnitTest && cd ..
flutter build apk --debug
```

For a release APK, create `android/key.properties` with `storeFile`, `storePassword`, `keyAlias`, and `keyPassword`. Without it, the release build uses the debug key.

Text in both languages sits side by side in the code, as `t('Indonesian', 'English')`. The file map is in the Indonesian section below.

## Data

The app sends an anonymous count to api.kodokapp.com: first use, once a day, once a month, and after 7 days, along with the phone brand, Android version, and app version. Your location is never sent there. The daily verse comes from alquran.cloud, and city names come from the phone’s own map service.

## License

- Code: MIT, see [LICENSE](LICENSE).
- Inter, Reem Kufi, and Amiri fonts: SIL Open Font License, see [lisensi](lisensi).
- The adhan recording (`assets/audio/adzan.mp3` and `android/app/src/main/res/raw/adzan.mp3`) isn’t covered by the MIT license. Use your own recording if you share a modified version.

## Bahasa Indonesia

Aplikasi jadwal waktu sholat dengan desain monokrom minimalis dan elegan. Dibangun dengan **Flutter + Native Android Kotlin (`AlarmManager` + Foreground Service)** untuk penjadwalan alarm adzan yang akurat, offline-first, dan andal di Android 12–16 (termasuk HyperOS/MIUI).

Unduh APK-nya di [kodokapp.com/adzan](https://kodokapp.com/adzan). Nama paketnya `id.adzan.monokrom`.

### Fitur Utama

#### Waktu Sholat
- Kalkulasi astronomi offline akurat untuk seluruh lokasi dunia (selaras antara package `adhan` di Flutter dan `PrayerTimeCalculator.kt` di Kotlin).
- 7 waktu: Imsak, Subuh, Terbit, Dzuhur, Ashar, Maghrib, Isya.
- Countdown timer real-time.
- 11 metode perhitungan (Singapore/Kemenag, MWL, Egyptian, Karachi, Umm Al-Qura, Dubai, Qatar, Kuwait, Turkey, Tehran, ISNA) + Madhab Syafi'i & Hanafi.
- Kalender Hijriah otomatis.

#### Native Android AlarmManager & Foreground Service
Menggunakan arsitektur native Kotlin yang hemat baterai dan tidak bergantung pada proses Flutter saat di background:
- **Exact Alarm (`AlarmClockInfo`)**: Bypass Doze mode dan Battery Saver, lengkap dengan fallback aman jika izin exact alarm dicabut di Android 12+.
- **After-Isya Safety Net**: Bila seluruh waktu sholat hari ini sudah lewat, Subuh besok langsung dijadwalkan sekaligus bersama midnight reschedule (`00:05`).
- **Sinkronisasi Pengaturan Penuh (`AdzanPrefs`)**: Koordinat presisi `Double`, metode perhitungan, madhab, status suara, volume adzan, getar, dan toggle notifikasi tersinkronisasi antara Flutter dan native Kotlin.
- **MediaPlayback Foreground Service (`AdzanService`)**: Pemutaran adzan native melalui `USAGE_ALARM`, `AudioFocusRequest`, `WakeLock`, getar, tombol aksi **"Hentikan Adzan"** langsung dari notifikasi, serta tombol **"Tes Adzan & Notifikasi"** di Pengaturan untuk menguji suara, volume, getar, dan notifikasi secara instan tanpa mengubah konfigurasi yang belum disimpan.
- **Auto-Reschedule (`BootReceiver`)**: Otomatis menjadwalkan ulang alarm saat perangkat restart, perubahan zona waktu/jam sistem, atau pembaruan aplikasi.
- **Panduan Izin Terintegrasi**: Kartu status izin Penghemat Baterai & Alarm Tepat Waktu langsung di halaman Pengaturan (dengan panduan khusus Xiaomi/HyperOS, OPPO, Samsung, Vivo, Huawei).

#### Tema Tampilan & Tipografi 100% Offline
- **Monokrom Obsidian (Default)**: Hitam pekat OLED minimalis dengan animasi partikel halus.
- **Sakura Islami (Otomatis)**: Perpaduan kelopak sakura jatuh (kurva Bézier `CustomPainter` murni), ranting sakura sudut minimalis, ornamen geometri Islam (*Rub el Hizb*), dan tipografi **Modern Kufi** (`Reem Kufi` + `Amiri`). Beradaptasi otomatis mengikuti **4 fase waktu sholat**: *Asa-zakura* (Fajar), *Haru* (Siang terang ala kertas *washi*), *Yūyake* (Senja Maghrib), dan *Yozakura* (Malam gelap AMOLED), dilengkapi panel **Coba 4 Suasana** langsung di halaman Pengaturan.
- **Bundled Fonts 100% Offline**: Seluruh font (`Inter`, `Reem Kufi`, `Amiri`) dibundel lokal di `assets/fonts/` tanpa bergantung pada koneksi internet saat runtime.

#### Kompas Kiblat, Tasbih, & Ayat Harian
- **Kompas Kiblat + Haptic Qibla Lock**: Arah kiblat berdasarkan koordinat GPS/manual, dikoreksi ke utara sejati, panduan arah putar (`Putar ke kanan/kiri X°`), **Qibla Lock** dengan getar haptic & glow saat presisi (±3° dengan hysteresis ±5°), serta **Indikator Kalibrasi Magnetometer** dengan panduan gerak angka 8 saat akurasi sensor rendah.
- **Tasbih Digital**: Counter dengan target 33/set, getar haptic, dan tombol reset.
- **Ayat Harian**: Ayat acak Al-Qur'an (Arab + terjemahan Indonesia atau Inggris) dengan fallback offline.
- **Hitungan Pemakaian**: Aplikasi mengirim hitungan tanpa identitas ke api.kodokapp.com (pertama dipakai, per hari, per bulan, dan setelah 7 hari), beserta merek HP, versi Android, dan versi aplikasi. Build debug tidak mengirim.
- **Swipe Navigation**: Navigasi geser antar tampilan Jam ↔ Kompas Kiblat ↔ Tasbih.

### Arsitektur

```text
lib/                                         # Flutter Layer
├── main.dart                                # Entry point, HomePage, banner kontrol Hentikan Adzan
├── core/
│   ├── bahasa.dart                          # Teks dua bahasa: t('Indonesia', 'English')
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
├── Bahasa.kt                                # Penentu bahasa (HP + zona waktu)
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

### Quick Start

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

### Tips Pengguna Xiaomi / HyperOS (MIUI)
Untuk keandalan maksimal saat layar mati atau setelah restart:
1. Buka **Pengaturan** di dalam aplikasi → ketuk kartu **Penghemat Baterai** → pilih **Tanpa Batasan**.
2. Aktifkan **Autostart** di *Pengaturan HP > Aplikasi > Adzan Monokrom*.
3. Pastikan izin **Notifikasi** dan **Alarm Tepat Waktu** aktif.

### Lisensi
- Kode: MIT, lihat [LICENSE](LICENSE).
- Font Inter, Reem Kufi, dan Amiri: SIL Open Font License, lihat folder [lisensi](lisensi).
- Rekaman suara adzan (`assets/audio/adzan.mp3` dan `android/app/src/main/res/raw/adzan.mp3`) tidak termasuk lisensi MIT. Ganti dengan rekamanmu sendiri kalau menyebarkan versi lain.
