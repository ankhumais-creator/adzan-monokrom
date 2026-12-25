import 'package:adhan/adhan.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../core/bahasa.dart';
import '../core/theme/app_theme.dart';

/// Application settings model with persistence
class AppSettings {
  String calculationMethod;
  String madhab;
  bool adzanSoundEnabled;
  bool vibrationEnabled;
  bool notificationEnabled;
  int adzanVolume;
  // Appearance
  String themeId;
  // Manual Location
  bool useManualLocation;
  double manualLatitude;
  double manualLongitude;
  String manualLocationName;

  AppSettings({
    this.calculationMethod = 'singapore',
    this.madhab = 'shafi',
    this.adzanSoundEnabled = true,
    this.vibrationEnabled = true,
    this.notificationEnabled = true,
    this.adzanVolume = 100,
    this.themeId = AppThemeIds.monochrome,
    this.useManualLocation = false,
    this.manualLatitude = -6.2088,
    this.manualLongitude = 106.8456,
    this.manualLocationName = 'Jakarta, Indonesia',
  });

  static List<Map<String, String>> get availableThemes => [
    {
      'id': AppThemeIds.monochrome,
      'name': t('Monokrom Obsidian', 'Obsidian Mono'),
      'description': t('Hitam pekat, polos', 'Pitch black, plain'),
    },
    {
      'id': AppThemeIds.sakuraIslamic,
      'name': t('Sakura Islami (Otomatis)', 'Islamic Sakura (Adaptive)'),
      'description': t(
        'Kelopak sakura dan kaligrafi Kufi, ganti suasana di 4 waktu sholat',
        'Sakura petals and Kufic art. Four looks that follow prayer times',
      ),
    },
  ];

  static List<Map<String, String>> get calculationMethods => [
    {'id': 'muslim_world_league', 'name': 'Muslim World League'},
    {'id': 'egyptian', 'name': 'Egyptian General Authority'},
    {'id': 'karachi', 'name': 'University of Islamic Sciences, Karachi'},
    {'id': 'umm_al_qura', 'name': 'Umm Al-Qura University, Makkah'},
    {'id': 'dubai', 'name': 'Dubai'},
    {'id': 'qatar', 'name': 'Qatar'},
    {'id': 'kuwait', 'name': 'Kuwait'},
    {'id': 'singapore', 'name': t('Singapura, Indonesia, Malaysia', 'Singapore, Indonesia, Malaysia')},
    {'id': 'turkey', 'name': 'Turkey'},
    {'id': 'tehran', 'name': 'Tehran'},
    {'id': 'north_america', 'name': 'ISNA (North America)'},
  ];

  static List<Map<String, String>> get madhabs => [
    {'id': 'shafi', 'name': t('Syafi\'i', 'Shafi’i (standard)')},
    {'id': 'hanafi', 'name': t('Hanafi', 'Hanafi (later)')},
  ];

  // Popular cities with coordinates
  static List<Map<String, dynamic>> get popularCities => inggris
      ? [..._tanahSuci, ..._kotaDunia, ..._kotaIndonesia]
      : [..._kotaIndonesia, ..._tanahSuci];

  static const List<Map<String, dynamic>> _kotaIndonesia = [
    {'name': 'Jakarta', 'lat': -6.2088, 'lng': 106.8456, 'country': 'Indonesia'},
    {'name': 'Surabaya', 'lat': -7.2575, 'lng': 112.7521, 'country': 'Indonesia'},
    {'name': 'Bandung', 'lat': -6.9175, 'lng': 107.6191, 'country': 'Indonesia'},
    {'name': 'Medan', 'lat': 3.5952, 'lng': 98.6722, 'country': 'Indonesia'},
    {'name': 'Semarang', 'lat': -6.9666, 'lng': 110.4196, 'country': 'Indonesia'},
    {'name': 'Makassar', 'lat': -5.1477, 'lng': 119.4327, 'country': 'Indonesia'},
    {'name': 'Palembang', 'lat': -2.9761, 'lng': 104.7754, 'country': 'Indonesia'},
    {'name': 'Yogyakarta', 'lat': -7.7956, 'lng': 110.3695, 'country': 'Indonesia'},
    {'name': 'Denpasar', 'lat': -8.6705, 'lng': 115.2126, 'country': 'Indonesia'},
    {'name': 'Balikpapan', 'lat': -1.2654, 'lng': 116.8311, 'country': 'Indonesia'},
  ];

  static const List<Map<String, dynamic>> _tanahSuci = [
    {'name': 'Makkah', 'lat': 21.4225, 'lng': 39.8262, 'country': 'Saudi Arabia'},
    {'name': 'Madinah', 'lat': 24.5247, 'lng': 39.5692, 'country': 'Saudi Arabia'},
  ];

  static const List<Map<String, dynamic>> _kotaDunia = [
    {'name': 'Istanbul', 'lat': 41.0082, 'lng': 28.9784, 'country': 'Turkey'},
    {'name': 'Cairo', 'lat': 30.0444, 'lng': 31.2357, 'country': 'Egypt'},
    {'name': 'Dubai', 'lat': 25.2048, 'lng': 55.2708, 'country': 'United Arab Emirates'},
    {'name': 'Karachi', 'lat': 24.8607, 'lng': 67.0011, 'country': 'Pakistan'},
    {'name': 'Dhaka', 'lat': 23.8103, 'lng': 90.4125, 'country': 'Bangladesh'},
    {'name': 'Delhi', 'lat': 28.6139, 'lng': 77.2090, 'country': 'India'},
    {'name': 'Kuala Lumpur', 'lat': 3.1390, 'lng': 101.6869, 'country': 'Malaysia'},
    {'name': 'Singapore', 'lat': 1.3521, 'lng': 103.8198, 'country': 'Singapore'},
    {'name': 'London', 'lat': 51.5074, 'lng': -0.1278, 'country': 'United Kingdom'},
    {'name': 'Paris', 'lat': 48.8566, 'lng': 2.3522, 'country': 'France'},
    {'name': 'Berlin', 'lat': 52.5200, 'lng': 13.4050, 'country': 'Germany'},
    {'name': 'New York', 'lat': 40.7128, 'lng': -74.0060, 'country': 'United States'},
    {'name': 'Los Angeles', 'lat': 34.0522, 'lng': -118.2437, 'country': 'United States'},
    {'name': 'Toronto', 'lat': 43.6532, 'lng': -79.3832, 'country': 'Canada'},
    {'name': 'Sydney', 'lat': -33.8688, 'lng': 151.2093, 'country': 'Australia'},
  ];

  /// Metode hitung bawaan menurut kode negara, untuk pemasangan baru.
  static String metodeUntukNegara(String negara, {required bool bahasaInggris}) => switch (negara) {
        'ID' || 'MY' || 'SG' || 'BN' => 'singapore',
        'US' || 'CA' => 'north_america',
        'EG' || 'SD' || 'SY' || 'LB' || 'IQ' || 'LY' => 'egyptian',
        'PK' || 'IN' || 'BD' || 'AF' || 'NP' || 'LK' => 'karachi',
        'SA' || 'YE' => 'umm_al_qura',
        'AE' || 'BH' => 'dubai',
        'QA' => 'qatar',
        'KW' => 'kuwait',
        'TR' => 'turkey',
        'IR' => 'tehran',
        // Kosong atau "001" (zona tanpa negara) = tidak diketahui.
        '' || '001' => bahasaInggris ? 'muslim_world_league' : 'singapore',
        _ => 'muslim_world_league',
      };

  CalculationParameters getCalculationParams() {
    CalculationParameters params;
    switch (calculationMethod) {
      case 'muslim_world_league':
        params = CalculationMethod.muslim_world_league.getParameters();
        break;
      case 'egyptian':
        params = CalculationMethod.egyptian.getParameters();
        break;
      case 'karachi':
        params = CalculationMethod.karachi.getParameters();
        break;
      case 'umm_al_qura':
        params = CalculationMethod.umm_al_qura.getParameters();
        break;
      case 'dubai':
        params = CalculationMethod.dubai.getParameters();
        break;
      case 'qatar':
        params = CalculationMethod.qatar.getParameters();
        break;
      case 'kuwait':
        params = CalculationMethod.kuwait.getParameters();
        break;
      case 'turkey':
        params = CalculationMethod.turkey.getParameters();
        break;
      case 'tehran':
        params = CalculationMethod.tehran.getParameters();
        break;
      case 'north_america':
        params = CalculationMethod.north_america.getParameters();
        break;
      case 'singapore':
      default:
        params = CalculationMethod.singapore.getParameters();
    }
    params.madhab = madhab == 'hanafi' ? Madhab.hanafi : Madhab.shafi;
    return params;
  }

  Future<void> save() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('calculationMethod', calculationMethod);
    await prefs.setString('madhab', madhab);
    await prefs.setBool('adzanSoundEnabled', adzanSoundEnabled);
    await prefs.setBool('vibrationEnabled', vibrationEnabled);
    await prefs.setBool('notificationEnabled', notificationEnabled);
    await prefs.setInt('adzanVolume', adzanVolume);
    await prefs.setString('themeId', themeId);
    await prefs.setBool('useManualLocation', useManualLocation);
    await prefs.setDouble('manualLatitude', manualLatitude);
    await prefs.setDouble('manualLongitude', manualLongitude);
    await prefs.setString('manualLocationName', manualLocationName);
  }

  static Future<AppSettings> load() async {
    final prefs = await SharedPreferences.getInstance();
    return AppSettings(
      calculationMethod: prefs.getString('calculationMethod') ?? 'singapore',
      madhab: prefs.getString('madhab') ?? 'shafi',
      adzanSoundEnabled: prefs.getBool('adzanSoundEnabled') ?? true,
      vibrationEnabled: prefs.getBool('vibrationEnabled') ?? true,
      notificationEnabled: prefs.getBool('notificationEnabled') ?? true,
      adzanVolume: prefs.getInt('adzanVolume') ?? 100,
      themeId: prefs.getString('themeId') ?? AppThemeIds.monochrome,
      useManualLocation: prefs.getBool('useManualLocation') ?? false,
      manualLatitude: prefs.getDouble('manualLatitude') ?? -6.2088,
      manualLongitude: prefs.getDouble('manualLongitude') ?? 106.8456,
      manualLocationName: prefs.getString('manualLocationName') ?? 'Jakarta, Indonesia',
    );
  }

  /// Creates a copy with the same values
  AppSettings copyWith({
    String? calculationMethod,
    String? madhab,
    bool? adzanSoundEnabled,
    bool? vibrationEnabled,
    bool? notificationEnabled,
    int? adzanVolume,
    String? themeId,
    bool? useManualLocation,
    double? manualLatitude,
    double? manualLongitude,
    String? manualLocationName,
  }) {
    return AppSettings(
      calculationMethod: calculationMethod ?? this.calculationMethod,
      madhab: madhab ?? this.madhab,
      adzanSoundEnabled: adzanSoundEnabled ?? this.adzanSoundEnabled,
      vibrationEnabled: vibrationEnabled ?? this.vibrationEnabled,
      notificationEnabled: notificationEnabled ?? this.notificationEnabled,
      adzanVolume: adzanVolume ?? this.adzanVolume,
      themeId: themeId ?? this.themeId,
      useManualLocation: useManualLocation ?? this.useManualLocation,
      manualLatitude: manualLatitude ?? this.manualLatitude,
      manualLongitude: manualLongitude ?? this.manualLongitude,
      manualLocationName: manualLocationName ?? this.manualLocationName,
    );
  }
}
