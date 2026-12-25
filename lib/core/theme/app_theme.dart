import 'package:adhan/adhan.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../bahasa.dart';

/// Bundled offline font family names registered in `pubspec.yaml`.
class AppFontFamilies {
  static const String inter = 'Inter';
  static const String reemKufi = 'ReemKufi';
  static const String amiri = 'Amiri';
}

/// Supported theme identifiers persisted in [AppSettings.themeId].
class AppThemeIds {
  static const String monochrome = 'monochrome';
  static const String sakuraIslamic = 'sakura_islamic';
}

/// Adaptive time-of-day phases aligned with Islamic prayer windows.
enum PrayerPhase {
  fajr,
  daylight,
  maghrib,
  night,
}

/// Resolves the current adaptive [PrayerPhase] using today's [PrayerTimes],
/// falling back to local wall-clock hour when coordinates are not ready yet.
PrayerPhase resolvePrayerPhase({
  required DateTime now,
  PrayerTimes? prayerTimes,
}) {
  if (prayerTimes != null) {
    if (now.isBefore(prayerTimes.fajr)) return PrayerPhase.night;
    if (now.isBefore(prayerTimes.sunrise)) return PrayerPhase.fajr;
    if (now.isBefore(prayerTimes.maghrib)) return PrayerPhase.daylight;
    if (now.isBefore(prayerTimes.isha)) return PrayerPhase.maghrib;
    return PrayerPhase.night;
  }

  final hour = now.hour;
  if (hour >= 4 && hour < 6) return PrayerPhase.fajr;
  if (hour >= 6 && hour < 18) return PrayerPhase.daylight;
  if (hour >= 18 && hour < 20) return PrayerPhase.maghrib;
  return PrayerPhase.night;
}

/// Semantic theme tokens shared across every view and custom painter.
@immutable
class AppThemeTokens extends ThemeExtension<AppThemeTokens> {
  final String themeId;
  final Brightness brightness;
  final bool isSakura;
  final String phaseLabel;
  final Color backgroundTop;
  final Color backgroundBottom;
  final Color surface;
  final Color surfaceElevated;
  final Color border;
  final Color borderStrong;
  final Color textPrimary;
  final Color textSecondary;
  final Color textMuted;
  final Color accent;
  final Color accentSoft;
  final Color petalPrimary;
  final Color petalSecondary;
  final Color ornamentColor;
  final Color breathingGlow;

  const AppThemeTokens({
    required this.themeId,
    required this.brightness,
    required this.isSakura,
    required this.phaseLabel,
    required this.backgroundTop,
    required this.backgroundBottom,
    required this.surface,
    required this.surfaceElevated,
    required this.border,
    required this.borderStrong,
    required this.textPrimary,
    required this.textSecondary,
    required this.textMuted,
    required this.accent,
    required this.accentSoft,
    required this.petalPrimary,
    required this.petalSecondary,
    required this.ornamentColor,
    required this.breathingGlow,
  });

  bool get isDark => brightness == Brightness.dark;

  /// [phaseLabel] dalam bahasa yang sedang dipakai.
  String get labelSuasana => switch (phaseLabel) {
        'Asa-zakura • Fajar' => t('Asa-zakura • Fajar', 'Asa-zakura • Dawn'),
        'Haru • Siang' => t('Haru • Siang', 'Haru • Day'),
        'Yūyake • Senja' => t('Yūyake • Senja', 'Yūyake • Dusk'),
        'Yozakura • Malam' => t('Yozakura • Malam', 'Yozakura • Night'),
        _ => phaseLabel,
      };

  /// Safe lookup that falls back to monochrome tokens for standalone widget tests.
  static AppThemeTokens of(BuildContext context) {
    return Theme.of(context).extension<AppThemeTokens>() ?? AppThemes.monochromeTokens;
  }

  /// Heading style: geometric Modern Kufi (`ReemKufi`) for Sakura Islamic, `Inter` for Monochrome.
  TextStyle headingStyle({
    double fontSize = 16,
    FontWeight fontWeight = FontWeight.w400,
    double letterSpacing = 4,
    Color? color,
    double? height,
  }) {
    final resolvedColor = color ?? textPrimary;
    return TextStyle(
      fontFamily: isSakura ? AppFontFamilies.reemKufi : AppFontFamilies.inter,
      color: resolvedColor,
      fontSize: fontSize,
      fontWeight: fontWeight,
      letterSpacing: letterSpacing,
      height: height,
    );
  }

  /// Large countdown/display numerals with tabular figures to prevent horizontal jitter.
  TextStyle displayTimeStyle({
    double fontSize = 64,
    FontWeight fontWeight = FontWeight.w200,
    double letterSpacing = 4,
    Color? color,
  }) {
    final resolvedColor = color ?? textPrimary;
    const tabular = [FontFeature.tabularFigures()];
    return TextStyle(
      fontFamily: isSakura ? AppFontFamilies.reemKufi : AppFontFamilies.inter,
      color: resolvedColor,
      fontSize: fontSize,
      fontWeight: isSakura ? FontWeight.w400 : fontWeight,
      letterSpacing: letterSpacing,
      fontFeatures: tabular,
    );
  }

  /// Clean UI body text style.
  TextStyle bodyStyle({
    double fontSize = 14,
    FontWeight fontWeight = FontWeight.normal,
    double? letterSpacing,
    Color? color,
    FontStyle? fontStyle,
    double? height,
    TextDecoration? decoration,
  }) {
    return TextStyle(
      fontFamily: AppFontFamilies.inter,
      color: color ?? textPrimary,
      fontSize: fontSize,
      fontWeight: fontWeight,
      letterSpacing: letterSpacing,
      fontStyle: fontStyle,
      height: height,
      decoration: decoration,
    );
  }

  /// Classic Naskh Arabic style (`Amiri`) for Quranic verses.
  TextStyle arabicStyle({
    double fontSize = 20,
    Color? color,
    double height = 2.0,
  }) {
    return TextStyle(
      fontFamily: AppFontFamilies.amiri,
      color: color ?? textPrimary,
      fontSize: fontSize,
      height: height,
    );
  }

  SystemUiOverlayStyle get systemOverlayStyle => SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: isDark ? Brightness.light : Brightness.dark,
        statusBarBrightness: isDark ? Brightness.dark : Brightness.light,
        systemNavigationBarColor: backgroundBottom,
        systemNavigationBarIconBrightness: isDark ? Brightness.light : Brightness.dark,
      );

  @override
  AppThemeTokens copyWith({
    String? themeId,
    Brightness? brightness,
    bool? isSakura,
    String? phaseLabel,
    Color? backgroundTop,
    Color? backgroundBottom,
    Color? surface,
    Color? surfaceElevated,
    Color? border,
    Color? borderStrong,
    Color? textPrimary,
    Color? textSecondary,
    Color? textMuted,
    Color? accent,
    Color? accentSoft,
    Color? petalPrimary,
    Color? petalSecondary,
    Color? ornamentColor,
    Color? breathingGlow,
  }) {
    return AppThemeTokens(
      themeId: themeId ?? this.themeId,
      brightness: brightness ?? this.brightness,
      isSakura: isSakura ?? this.isSakura,
      phaseLabel: phaseLabel ?? this.phaseLabel,
      backgroundTop: backgroundTop ?? this.backgroundTop,
      backgroundBottom: backgroundBottom ?? this.backgroundBottom,
      surface: surface ?? this.surface,
      surfaceElevated: surfaceElevated ?? this.surfaceElevated,
      border: border ?? this.border,
      borderStrong: borderStrong ?? this.borderStrong,
      textPrimary: textPrimary ?? this.textPrimary,
      textSecondary: textSecondary ?? this.textSecondary,
      textMuted: textMuted ?? this.textMuted,
      accent: accent ?? this.accent,
      accentSoft: accentSoft ?? this.accentSoft,
      petalPrimary: petalPrimary ?? this.petalPrimary,
      petalSecondary: petalSecondary ?? this.petalSecondary,
      ornamentColor: ornamentColor ?? this.ornamentColor,
      breathingGlow: breathingGlow ?? this.breathingGlow,
    );
  }

  @override
  AppThemeTokens lerp(ThemeExtension<AppThemeTokens>? other, double t) {
    if (other is! AppThemeTokens) return this;
    return AppThemeTokens(
      themeId: t < 0.5 ? themeId : other.themeId,
      brightness: t < 0.5 ? brightness : other.brightness,
      isSakura: t < 0.5 ? isSakura : other.isSakura,
      phaseLabel: t < 0.5 ? phaseLabel : other.phaseLabel,
      backgroundTop: Color.lerp(backgroundTop, other.backgroundTop, t)!,
      backgroundBottom: Color.lerp(backgroundBottom, other.backgroundBottom, t)!,
      surface: Color.lerp(surface, other.surface, t)!,
      surfaceElevated: Color.lerp(surfaceElevated, other.surfaceElevated, t)!,
      border: Color.lerp(border, other.border, t)!,
      borderStrong: Color.lerp(borderStrong, other.borderStrong, t)!,
      textPrimary: Color.lerp(textPrimary, other.textPrimary, t)!,
      textSecondary: Color.lerp(textSecondary, other.textSecondary, t)!,
      textMuted: Color.lerp(textMuted, other.textMuted, t)!,
      accent: Color.lerp(accent, other.accent, t)!,
      accentSoft: Color.lerp(accentSoft, other.accentSoft, t)!,
      petalPrimary: Color.lerp(petalPrimary, other.petalPrimary, t)!,
      petalSecondary: Color.lerp(petalSecondary, other.petalSecondary, t)!,
      ornamentColor: Color.lerp(ornamentColor, other.ornamentColor, t)!,
      breathingGlow: Color.lerp(breathingGlow, other.breathingGlow, t)!,
    );
  }
}

/// Factory for all application themes and adaptive Sakura Islamic phases.
class AppThemes {
  static const AppThemeTokens monochromeTokens = AppThemeTokens(
    themeId: AppThemeIds.monochrome,
    brightness: Brightness.dark,
    isSakura: false,
    phaseLabel: '',
    backgroundTop: Color(0xFF000000),
    backgroundBottom: Color(0xFF000000),
    surface: Color(0xFF121212),
    surfaceElevated: Color(0xFF1A1A1A),
    border: Color(0x1AFFFFFF),
    borderStrong: Color(0x3DFFFFFF),
    textPrimary: Color(0xFFFFFFFF),
    textSecondary: Color(0xB3FFFFFF),
    textMuted: Color(0x61FFFFFF),
    accent: Color(0xFFFFFFFF),
    accentSoft: Color(0x8AFFFFFF),
    petalPrimary: Color(0xFFFFFFFF),
    petalSecondary: Color(0xB3FFFFFF),
    ornamentColor: Color(0x1AFFFFFF),
    breathingGlow: Color(0xFFFFFFFF),
  );

  static const AppThemeTokens sakuraFajrTokens = AppThemeTokens(
    themeId: AppThemeIds.sakuraIslamic,
    brightness: Brightness.dark,
    isSakura: true,
    phaseLabel: 'Asa-zakura • Fajar',
    backgroundTop: Color(0xFF121126),
    backgroundBottom: Color(0xFF28172E),
    surface: Color(0xFF1D1833),
    surfaceElevated: Color(0xFF2E203F),
    border: Color(0x2EF7B2C6),
    borderStrong: Color(0x66F7B2C6),
    textPrimary: Color(0xFFFFF4F7),
    textSecondary: Color(0xFFDCC5D2),
    textMuted: Color(0xFF9F869B),
    accent: Color(0xFFF7B2C6),
    accentSoft: Color(0xFFEBD0A4),
    petalPrimary: Color(0xFFFFD6E3),
    petalSecondary: Color(0xFFF4A3BC),
    ornamentColor: Color(0x33F7B2C6),
    breathingGlow: Color(0xFFF7B2C6),
  );

  static const AppThemeTokens sakuraDaylightTokens = AppThemeTokens(
    themeId: AppThemeIds.sakuraIslamic,
    brightness: Brightness.light,
    isSakura: true,
    phaseLabel: 'Haru • Siang',
    backgroundTop: Color(0xFFFFF8FA),
    backgroundBottom: Color(0xFFFAEAEF),
    surface: Color(0xFFFFFFFF),
    surfaceElevated: Color(0xFFFBE0E9),
    border: Color(0x2CC94F75),
    borderStrong: Color(0x66C94F75),
    textPrimary: Color(0xFF361826),
    textSecondary: Color(0xFF6E4256),
    textMuted: Color(0xFF9C7084),
    accent: Color(0xFFC94F75),
    accentSoft: Color(0xFFE996B2),
    petalPrimary: Color(0xFFF4A0BA),
    petalSecondary: Color(0xFFFFD1E0),
    ornamentColor: Color(0x28C94F75),
    breathingGlow: Color(0xFFF3A3BC),
  );

  static const AppThemeTokens sakuraMaghribTokens = AppThemeTokens(
    themeId: AppThemeIds.sakuraIslamic,
    brightness: Brightness.dark,
    isSakura: true,
    phaseLabel: 'Yūyake • Senja',
    backgroundTop: Color(0xFF23101B),
    backgroundBottom: Color(0xFF3F1D2E),
    surface: Color(0xFF301725),
    surfaceElevated: Color(0xFF492336),
    border: Color(0x33F5A6BA),
    borderStrong: Color(0x70F7B5C6),
    textPrimary: Color(0xFFFFF3F5),
    textSecondary: Color(0xFFE8C5CE),
    textMuted: Color(0xFFB88B9B),
    accent: Color(0xFFF5A3B7),
    accentSoft: Color(0xFFF3CA9A),
    petalPrimary: Color(0xFFFFC7D5),
    petalSecondary: Color(0xFFF28CA6),
    ornamentColor: Color(0x36F5A3B7),
    breathingGlow: Color(0xFFF28DA8),
  );

  static const AppThemeTokens sakuraNightTokens = AppThemeTokens(
    themeId: AppThemeIds.sakuraIslamic,
    brightness: Brightness.dark,
    isSakura: true,
    phaseLabel: 'Yozakura • Malam',
    backgroundTop: Color(0xFF0A060E),
    backgroundBottom: Color(0xFF1A0F23),
    surface: Color(0xFF160E1E),
    surfaceElevated: Color(0xFF271834),
    border: Color(0x2BF6A9BE),
    borderStrong: Color(0x66F7B9CA),
    textPrimary: Color(0xFFFDF2F6),
    textSecondary: Color(0xFFD8C0CB),
    textMuted: Color(0xFF967B8C),
    accent: Color(0xFFF6A9BE),
    accentSoft: Color(0xFFEAC89F),
    petalPrimary: Color(0xFFFFCEDC),
    petalSecondary: Color(0xFFEE8FA9),
    ornamentColor: Color(0x2EF6A9BE),
    breathingGlow: Color(0xFFF49BB4),
  );

  static AppThemeTokens resolveTokens({
    required String themeId,
    required PrayerPhase phase,
  }) {
    if (themeId != AppThemeIds.sakuraIslamic) {
      return monochromeTokens;
    }

    switch (phase) {
      case PrayerPhase.fajr:
        return sakuraFajrTokens;
      case PrayerPhase.daylight:
        return sakuraDaylightTokens;
      case PrayerPhase.maghrib:
        return sakuraMaghribTokens;
      case PrayerPhase.night:
        return sakuraNightTokens;
    }
  }

  static ThemeData buildTheme({
    required String themeId,
    required PrayerPhase phase,
  }) {
    final tokens = resolveTokens(themeId: themeId, phase: phase);
    final base = tokens.isDark ? ThemeData.dark() : ThemeData.light();

    return base.copyWith(
      brightness: tokens.brightness,
      scaffoldBackgroundColor: tokens.backgroundTop,
      colorScheme: base.colorScheme.copyWith(
        brightness: tokens.brightness,
        primary: tokens.accent,
        secondary: tokens.accentSoft,
        surface: tokens.surface,
        onSurface: tokens.textPrimary,
      ),
      textTheme: base.textTheme.apply(
        fontFamily: AppFontFamilies.inter,
        bodyColor: tokens.textPrimary,
        displayColor: tokens.textPrimary,
      ),
      extensions: [tokens],
    );
  }
}
