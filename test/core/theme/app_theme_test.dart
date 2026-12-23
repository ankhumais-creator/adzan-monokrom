import 'package:adhan/adhan.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:adzan_monokrom/core/theme/app_theme.dart';
import 'package:adzan_monokrom/models/app_settings.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  group('resolvePrayerPhase', () {
    final jakartaCoords = Coordinates(-6.2088, 106.8456);
    final params = CalculationMethod.singapore.getParameters();
    final prayerTimes = PrayerTimes(
      jakartaCoords,
      DateComponents(2026, 6, 15),
      params,
    );

    test('maps all 5 prayer boundaries to the 4 adaptive phases', () {
      expect(
        resolvePrayerPhase(
          now: prayerTimes.fajr.subtract(const Duration(minutes: 10)),
          prayerTimes: prayerTimes,
        ),
        PrayerPhase.night,
      );
      expect(
        resolvePrayerPhase(
          now: prayerTimes.fajr.add(const Duration(minutes: 10)),
          prayerTimes: prayerTimes,
        ),
        PrayerPhase.fajr,
      );
      expect(
        resolvePrayerPhase(
          now: prayerTimes.dhuhr,
          prayerTimes: prayerTimes,
        ),
        PrayerPhase.daylight,
      );
      expect(
        resolvePrayerPhase(
          now: prayerTimes.asr,
          prayerTimes: prayerTimes,
        ),
        PrayerPhase.daylight,
      );
      expect(
        resolvePrayerPhase(
          now: prayerTimes.maghrib.add(const Duration(minutes: 10)),
          prayerTimes: prayerTimes,
        ),
        PrayerPhase.maghrib,
      );
      expect(
        resolvePrayerPhase(
          now: prayerTimes.isha.add(const Duration(minutes: 10)),
          prayerTimes: prayerTimes,
        ),
        PrayerPhase.night,
      );
    });

    test('falls back cleanly to wall-clock hour when prayerTimes is null', () {
      expect(resolvePrayerPhase(now: DateTime(2026, 6, 15, 4, 30)), PrayerPhase.fajr);
      expect(resolvePrayerPhase(now: DateTime(2026, 6, 15, 12, 0)), PrayerPhase.daylight);
      expect(resolvePrayerPhase(now: DateTime(2026, 6, 15, 18, 30)), PrayerPhase.maghrib);
      expect(resolvePrayerPhase(now: DateTime(2026, 6, 15, 22, 0)), PrayerPhase.night);
      expect(resolvePrayerPhase(now: DateTime(2026, 6, 15, 2, 0)), PrayerPhase.night);
    });
  });

  group('AppThemes & AppThemeTokens', () {
    test('Sakura Daylight resolves Light tokens while Fajr/Maghrib/Night resolve Dark', () {
      final daylightTokens = AppThemes.resolveTokens(
        themeId: AppThemeIds.sakuraIslamic,
        phase: PrayerPhase.daylight,
      );
      expect(daylightTokens.brightness, Brightness.light);
      expect(daylightTokens.isSakura, isTrue);
      expect(daylightTokens.isDark, isFalse);
      expect(daylightTokens.phaseLabel, contains('Haru'));

      for (final darkPhase in [PrayerPhase.fajr, PrayerPhase.maghrib, PrayerPhase.night]) {
        final tokens = AppThemes.resolveTokens(
          themeId: AppThemeIds.sakuraIslamic,
          phase: darkPhase,
        );
        expect(tokens.brightness, Brightness.dark);
        expect(tokens.isSakura, isTrue);
      }
    });

    test('Monochrome stays dark obsidian regardless of prayer phase', () {
      for (final phase in PrayerPhase.values) {
        final tokens = AppThemes.resolveTokens(
          themeId: AppThemeIds.monochrome,
          phase: phase,
        );
        expect(tokens.isSakura, isFalse);
        expect(tokens.brightness, Brightness.dark);
        expect(tokens.backgroundTop, const Color(0xFF000000));
      }
    });

    test('AppThemeTokens.lerp interpolates cleanly across themes', () {
      final mid = AppThemes.monochromeTokens.lerp(AppThemes.sakuraDaylightTokens, 0.5);
      expect(mid.themeId, AppThemeIds.sakuraIslamic);
      expect(mid.isSakura, isTrue);
      expect(mid.backgroundTop, isNotNull);
    });

    test('AppSettings defaults to monochrome and supports sakura_islamic copyWith', () {
      final defaults = AppSettings();
      expect(defaults.themeId, AppThemeIds.monochrome);

      final sakura = defaults.copyWith(themeId: AppThemeIds.sakuraIslamic);
      expect(sakura.themeId, AppThemeIds.sakuraIslamic);
      expect(AppSettings.availableThemes.length, greaterThanOrEqualTo(2));
    });

    test('typography uses 100% offline bundled local font families', () {
      final mono = AppThemes.monochromeTokens;
      expect(mono.headingStyle().fontFamily, AppFontFamilies.inter);
      expect(mono.displayTimeStyle().fontFamily, AppFontFamilies.inter);
      expect(mono.bodyStyle().fontFamily, AppFontFamilies.inter);
      expect(mono.arabicStyle().fontFamily, AppFontFamilies.amiri);

      final sakura = AppThemes.sakuraNightTokens;
      expect(sakura.headingStyle().fontFamily, AppFontFamilies.reemKufi);
      expect(sakura.displayTimeStyle().fontFamily, AppFontFamilies.reemKufi);
      expect(sakura.bodyStyle().fontFamily, AppFontFamilies.inter);
      expect(sakura.arabicStyle().fontFamily, AppFontFamilies.amiri);
    });
  });
}
