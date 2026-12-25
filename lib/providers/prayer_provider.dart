import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:adhan/adhan.dart';
import 'package:audioplayers/audioplayers.dart';
import 'package:vibration/vibration.dart';
import 'package:http/http.dart' as http;
import 'package:hijri/hijri_calendar.dart';
import 'package:timezone/timezone.dart' as tz;

import '../core/bahasa.dart';
import '../core/zona.dart';
import '../models/app_settings.dart';

/// Provider for managing prayer times state
class PrayerProvider extends ChangeNotifier {
  PrayerTimes? _prayerTimes;
  String _nextPrayer = '';
  DateTime? _nextPrayerTime;
  Duration _countdown = Duration.zero;
  String _hijriDate = '';

  // Active coordinates & settings used by periodic timers
  double _latitude = -6.1751; // Default: Jakarta
  double _longitude = 106.8650;
  AppSettings _activeSettings = AppSettings();
  tz.Location? _zona; // zona kota; null = zona HP

  // Daily verse
  String _dailyVerse = '';
  String _dailyVerseTranslation = '';
  String _dailyVerseSource = '';

  // Tasbih
  int _tasbihCount = 0;
  final int _tasbihTarget = 33;

  // Audio (used for Web fallback; Android playback is handled by native AdzanService)
  final AudioPlayer _audioPlayer = AudioPlayer();
  String? _lastPlayedMinuteKey;

  // Timers
  Timer? _countdownTimer;
  Timer? _prayerCheckTimer;

  // Getters
  PrayerTimes? get prayerTimes => _prayerTimes;
  String get nextPrayer => _nextPrayer;
  DateTime? get nextPrayerTime => _nextPrayerTime;
  Duration get countdown => _countdown;
  String get hijriDate => _hijriDate;
  String get dailyVerse => _dailyVerse;
  String get dailyVerseTranslation => _dailyVerseTranslation;
  String get dailyVerseSource => _dailyVerseSource;
  int get tasbihCount => _tasbihCount;
  int get tasbihTarget => _tasbihTarget;
  double get latitude => _latitude;
  double get longitude => _longitude;

  /// Calculate prayer times based on coordinates and settings
  void calculatePrayerTimes({
    required double latitude,
    required double longitude,
    required AppSettings settings,
    tz.Location? zona,
  }) {
    _latitude = latitude;
    _longitude = longitude;
    _activeSettings = settings;
    _zona = zona;

    final sekarang = DateTime.now();
    _prayerTimes = jadwalPada(
      lat: latitude,
      lng: longitude,
      settings: settings,
      sekarang: sekarang,
      zona: zona,
    );

    _updateNextPrayer(sekarang, latitude, longitude, settings);
    _calculateHijriDate(sekarang);

    notifyListeners();
  }

  void _updateNextPrayer(DateTime now, double lat, double lng, AppSettings settings) {
    if (_prayerTimes == null) return;

    final prayers = {
      'Subuh': _prayerTimes!.fajr,
      'Terbit': _prayerTimes!.sunrise,
      'Dzuhur': _prayerTimes!.dhuhr,
      'Ashar': _prayerTimes!.asr,
      'Maghrib': _prayerTimes!.maghrib,
      'Isya': _prayerTimes!.isha,
    };

    String nextPrayerName = '';
    DateTime? nextTime;

    for (var entry in prayers.entries) {
      if (entry.value.isAfter(now)) {
        nextPrayerName = entry.key;
        nextTime = entry.value;
        break;
      }
    }

    // If no prayer left today, get tomorrow's Fajr
    if (nextPrayerName.isEmpty) {
      final tomorrowPrayers = jadwalPada(
        lat: lat,
        lng: lng,
        settings: settings,
        sekarang: now,
        zona: _zona,
        tambahHari: 1,
      );
      nextPrayerName = 'Subuh';
      nextTime = tomorrowPrayers.fajr;
    }

    _nextPrayer = nextPrayerName;
    _nextPrayerTime = nextTime;
    if (nextTime != null) {
      _countdown = nextTime.difference(now);
    }
  }

  void _calculateHijriDate(DateTime sekarang) {
    final hijriMonths = [
      'Muharram',
      'Safar',
      t('Rabiul Awal', 'Rabi’ al-Awwal'),
      t('Rabiul Akhir', 'Rabi’ al-Thani'),
      t('Jumadil Awal', 'Jumada al-Awwal'),
      t('Jumadil Akhir', 'Jumada al-Thani'),
      'Rajab',
      t('Syaban', 'Sha’ban'),
      t('Ramadhan', 'Ramadan'),
      t('Syawal', 'Shawwal'),
      t('Dzulqaidah', 'Dhu al-Qi’dah'),
      t('Dzulhijjah', 'Dhu al-Hijjah'),
    ];
    final tahun = t('H', 'AH');
    // Tanggal di kota itu, bukan tanggal HP.
    final kota = jamDi(_zona, sekarang);
    final hari = DateTime(kota.year, kota.month, kota.day);

    try {
      final hijri = HijriCalendar.fromDate(hari);
      final monthIndex = (hijri.hMonth - 1).clamp(0, 11);
      _hijriDate = '${hijri.hDay} ${hijriMonths[monthIndex]} ${hijri.hYear} $tahun';
    } catch (e) {
      // Fallback to simple calculation if library fails
      final hijriEpoch = DateTime(622, 7, 16);
      final daysSinceHijri = hari.difference(hijriEpoch).inDays;
      final hijriYear = (daysSinceHijri / 354.36667).floor();
      final hijriMonth = ((daysSinceHijri % 354.36667) / 29.53).floor() + 1;
      final hijriDay = ((daysSinceHijri % 354.36667) % 29.53).floor() + 1;

      _hijriDate = '$hijriDay ${hijriMonths[(hijriMonth - 1) % 12]} $hijriYear $tahun';
    }
  }

  /// Start countdown timer (always uses latest coordinates & settings stored on provider)
  void startCountdownTimer({
    required double latitude,
    required double longitude,
    required AppSettings settings,
    tz.Location? zona,
  }) {
    _latitude = latitude;
    _longitude = longitude;
    _activeSettings = settings;
    _zona = zona;

    _countdownTimer?.cancel();
    _countdownTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (_nextPrayerTime != null) {
        final now = DateTime.now();
        _countdown = _nextPrayerTime!.difference(now);

        if (_countdown.isNegative) {
          calculatePrayerTimes(
            latitude: _latitude,
            longitude: _longitude,
            settings: _activeSettings,
            zona: _zona,
          );
        }

        notifyListeners();
      }
    });
  }

  /// Start prayer check timer (Web fallback only; Android uses native AlarmManager + AdzanService
  /// to prevent duplicate overlapping audio when app is open in foreground).
  void startPrayerCheckTimer(AppSettings settings) {
    _activeSettings = settings;
    _prayerCheckTimer?.cancel();
    if (!kIsWeb) return;

    _prayerCheckTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      _checkPrayerTime(_activeSettings);
    });
  }

  void _checkPrayerTime(AppSettings settings) {
    if (_prayerTimes == null || !settings.notificationEnabled) return;

    final now = DateTime.now();
    final prayers = [
      _prayerTimes!.fajr,
      _prayerTimes!.dhuhr,
      _prayerTimes!.asr,
      _prayerTimes!.maghrib,
      _prayerTimes!.isha,
    ];

    for (var prayerTime in prayers) {
      if (now.hour == prayerTime.hour &&
          now.minute == prayerTime.minute &&
          now.second == 0) {
        final minuteKey = '${now.year}-${now.month}-${now.day}-${now.hour}-${now.minute}';
        if (_lastPlayedMinuteKey == minuteKey) return;
        _lastPlayedMinuteKey = minuteKey;
        _playAdzan(settings);
        break;
      }
    }
  }

  Future<void> _playAdzan(AppSettings settings) async {
    try {
      if (settings.adzanSoundEnabled && settings.adzanVolume > 0) {
        await _audioPlayer.setVolume(settings.adzanVolume / 100);
        await _audioPlayer.play(AssetSource('audio/adzan.mp3'));
      }
    } catch (e) {
      debugPrint('Error playing adzan: $e');
    }
  }

  /// Fetch daily verse from API
  Future<void> fetchDailyVerse() async {
    try {
      final random = math.Random();
      int attempts = 0;
      const maxAttempts = 5;
      const maxArabicLength = 200;
      const maxTranslationLength = 300;

      while (attempts < maxAttempts) {
        attempts++;
        final surah = random.nextInt(114) + 1;
        final response = await http
            .get(Uri.parse('https://api.alquran.cloud/v1/surah/$surah'))
            .timeout(const Duration(seconds: 10));

        if (response.statusCode == 200) {
          final data = json.decode(response.body);
          final ayahs = data['data']['ayahs'] as List;
          final ayahIndex = random.nextInt(ayahs.length);
          final ayah = ayahs[ayahIndex];
          final arabicText = ayah['text'] as String;

          if (arabicText.length > maxArabicLength) continue;

          final translationResponse = await http
              .get(Uri.parse('https://api.alquran.cloud/v1/ayah/${ayah['number']}/${t('id.indonesian', 'en.sahih')}'))
              .timeout(const Duration(seconds: 10));

          if (translationResponse.statusCode == 200) {
            final translationData = json.decode(translationResponse.body);
            final translationText = translationData['data']['text'] as String;

            if (translationText.length > maxTranslationLength) continue;

            _dailyVerse = arabicText;
            _dailyVerseTranslation = translationText;
            final nama = data['data']['englishName'];
            final nomor = ayah['numberInSurah'];
            _dailyVerseSource = t('QS. $nama : $nomor', 'Quran, $nama $surah:$nomor');
            notifyListeners();
            return;
          }
        }
      }

      _setDefaultVerse();
    } catch (e) {
      _setDefaultVerse();
    }
  }

  void _setDefaultVerse() {
    _dailyVerse = 'بِسْمِ اللَّهِ الرَّحْمَٰنِ الرَّحِيمِ';
    _dailyVerseTranslation = t(
      'Dengan nama Allah Yang Maha Pengasih, Maha Penyayang.',
      'In the name of Allah, the Entirely Merciful, the Especially Merciful.',
    );
    _dailyVerseSource = t('QS. Al-Fatihah : 1', 'Quran, Al-Fatihah 1:1');
    notifyListeners();
  }

  /// Increment tasbih count
  Future<void> incrementTasbih(AppSettings settings) async {
    _tasbihCount++;
    notifyListeners();

    if (settings.vibrationEnabled && !kIsWeb) {
      try {
        final hasVibrator = await Vibration.hasVibrator();
        if (hasVibrator == true) {
          Vibration.vibrate(duration: 50);
        }
      } catch (e) {
        debugPrint('Vibration not available: $e');
      }
    }
  }

  /// Reset tasbih count
  void resetTasbih() {
    _tasbihCount = 0;
    notifyListeners();
  }

  /// Stop all timers
  void stopTimers() {
    _countdownTimer?.cancel();
    _prayerCheckTimer?.cancel();
  }

  @override
  void dispose() {
    stopTimers();
    _audioPlayer.dispose();
    super.dispose();
  }
}
