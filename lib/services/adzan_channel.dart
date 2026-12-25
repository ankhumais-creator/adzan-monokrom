import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import '../models/app_settings.dart';

/// Result returned from native Android alarm scheduling.
class NativeScheduleResult {
  final String status;
  final int scheduledCount;
  final String? nextPrayer;
  final int? nextTriggerMs;
  final bool canScheduleExact;

  const NativeScheduleResult({
    required this.status,
    required this.scheduledCount,
    this.nextPrayer,
    this.nextTriggerMs,
    required this.canScheduleExact,
  });

  factory NativeScheduleResult.fromMap(Map<dynamic, dynamic> map) {
    return NativeScheduleResult(
      status: map['status']?.toString() ?? 'unknown',
      scheduledCount: (map['scheduledCount'] as num?)?.toInt() ?? 0,
      nextPrayer: map['nextPrayer']?.toString(),
      nextTriggerMs: (map['nextTriggerMs'] as num?)?.toInt(),
      canScheduleExact: map['canScheduleExact'] as bool? ?? true,
    );
  }
}

/// Live playback status of the native Android [AdzanService].
class NativeAdzanStatus {
  final bool isPlaying;
  final String prayerName;

  const NativeAdzanStatus({
    required this.isPlaying,
    this.prayerName = '',
  });

  factory NativeAdzanStatus.fromMap(Map<dynamic, dynamic> map) {
    return NativeAdzanStatus(
      isPlaying: map['isPlaying'] == true,
      prayerName: map['prayerName']?.toString() ?? '',
    );
  }
}

/// Unified MethodChannel bridge between Flutter and native Android Kotlin.
class AdzanChannel {
  static const MethodChannel _channel =
      MethodChannel('com.example.adzan_monokrom/adzan_control');

  /// Bahasa yang dipakai sisi native: {kode, pilihan}. null kalau channel gagal atau tidak ada.
  static Future<Map<dynamic, dynamic>?> bahasa() async => _peta(await _tanya('bahasa'));

  static Future<Map<dynamic, dynamic>?> setBahasa(String pilihan) async =>
      _peta(await _tanya('setBahasa', {'pilihan': pilihan}));

  /// {baru, negara}: pemasangan baru atau bukan, dan negara menurut zona waktu HP.
  static Future<Map<dynamic, dynamic>?> pemasangan() async => _peta(await _tanya('pemasangan'));

  /// Deklinasi magnetik di lokasi ini dalam derajat, positif = timur. 0 kalau gagal.
  static Future<double> deklinasi(double lat, double lon) async {
    final hasil = await _tanya('deklinasi', {'lat': lat, 'lon': lon});
    return hasil is num ? hasil.toDouble() : 0;
  }

  static Map<dynamic, dynamic>? _peta(Object? hasil) => hasil is Map ? hasil : null;

  static Future<Object?> _tanya(String metode, [Map<String, Object>? argumen]) async {
    if (kIsWeb) return null;

    try {
      return await _channel.invokeMethod<Object?>(metode, argumen);
    } on PlatformException catch (e) {
      debugPrint('AdzanChannel: $metode failed - ${e.message}');
      return null;
    } on MissingPluginException {
      return null;
    }
  }

  /// Register a listener for live native [AdzanService] playback state updates.
  /// Pass `null` to detach.
  static void setAdzanStateListener(void Function(NativeAdzanStatus status)? listener) {
    if (kIsWeb) return;
    if (listener == null) {
      _channel.setMethodCallHandler(null);
      return;
    }
    _channel.setMethodCallHandler((MethodCall call) async {
      if (call.method == 'onAdzanStateChanged' && call.arguments is Map) {
        listener(NativeAdzanStatus.fromMap(call.arguments as Map<dynamic, dynamic>));
      }
    });
  }

  /// Query whether native [AdzanService] is currently running and for which prayer.
  static Future<NativeAdzanStatus> getAdzanStatus() async {
    if (kIsWeb) return const NativeAdzanStatus(isPlaying: false);

    try {
      final raw = await _channel.invokeMethod<dynamic>('getAdzanStatus');
      if (raw is Map) {
        return NativeAdzanStatus.fromMap(raw);
      }
      return const NativeAdzanStatus(isPlaying: false);
    } on PlatformException catch (e) {
      debugPrint('AdzanChannel: Failed to get adzan status - ${e.message}');
      return const NativeAdzanStatus(isPlaying: false);
    } on MissingPluginException {
      return const NativeAdzanStatus(isPlaying: false);
    }
  }

  /// Schedule prayer alarms on native Android using the user's coordinates and settings.
  static Future<NativeScheduleResult?> scheduleAdzan({
    required double latitude,
    required double longitude,
    AppSettings? settings,
    String zona = '',
  }) async {
    if (kIsWeb) return null;

    final effectiveSettings = settings ?? AppSettings();

    try {
      final raw = await _channel.invokeMethod<dynamic>('scheduleAdzan', {
        'latitude': latitude,
        'longitude': longitude,
        'zona': zona,
        'calculationMethod': effectiveSettings.calculationMethod,
        'madhab': effectiveSettings.madhab,
        'adzanSoundEnabled': effectiveSettings.adzanSoundEnabled,
        'adzanVolume': effectiveSettings.adzanVolume,
        'vibrationEnabled': effectiveSettings.vibrationEnabled,
        'notificationEnabled': effectiveSettings.notificationEnabled,
      });

      if (raw is Map) {
        final result = NativeScheduleResult.fromMap(raw);
        debugPrint(
          'AdzanChannel: ${result.status} (${result.scheduledCount} alarms, next=${result.nextPrayer}, exact=${result.canScheduleExact})',
        );
        return result;
      }

      debugPrint('AdzanChannel: Alarm scheduled ($latitude, $longitude)');
      return const NativeScheduleResult(
        status: 'scheduled',
        scheduledCount: 0,
        canScheduleExact: true,
      );
    } on PlatformException catch (e) {
      debugPrint('AdzanChannel: Failed to schedule alarms - ${e.code}: ${e.message}');
      return null;
    } on MissingPluginException {
      debugPrint('AdzanChannel: Native plugin not available (scheduleAdzan)');
      return null;
    }
  }

  /// Cancel all scheduled prayer alarms.
  static Future<bool> cancelAdzan() async {
    if (kIsWeb) return false;

    try {
      await _channel.invokeMethod<dynamic>('cancelAdzan');
      debugPrint('AdzanChannel: All alarms cancelled');
      return true;
    } on PlatformException catch (e) {
      debugPrint('AdzanChannel: Failed to cancel alarms - ${e.message}');
      return false;
    } on MissingPluginException {
      debugPrint('AdzanChannel: Native plugin not available (cancelAdzan)');
      return false;
    }
  }

  /// Stop any currently playing native adzan audio and dismiss active alert.
  static Future<bool> stopService() async {
    if (kIsWeb) return false;

    try {
      final result = await _channel.invokeMethod<dynamic>('stopAdzanService');
      debugPrint('AdzanChannel: Stop adzan service requested (wasRunning=$result)');
      return result == true;
    } on PlatformException catch (e) {
      debugPrint('AdzanChannel: Failed to stop adzan service - ${e.message}');
      return false;
    } on MissingPluginException {
      debugPrint('AdzanChannel: Native plugin not available (stopAdzanService)');
      return false;
    }
  }

  /// Trigger an immediate native adzan & notification test using the provided audio settings.
  static Future<bool> testAdzan({
    AppSettings? settings,
    String prayerName = 'Tes Adzan',
  }) async {
    if (kIsWeb) return false;

    final effectiveSettings = settings ?? AppSettings();

    try {
      final result = await _channel.invokeMethod<dynamic>('testAdzan', {
        'adzanSoundEnabled': effectiveSettings.adzanSoundEnabled,
        'adzanVolume': effectiveSettings.adzanVolume,
        'vibrationEnabled': effectiveSettings.vibrationEnabled,
        'prayerName': prayerName,
      });
      debugPrint('AdzanChannel: Test adzan triggered (volume=${effectiveSettings.adzanVolume}%)');
      return result == true;
    } on PlatformException catch (e) {
      debugPrint('AdzanChannel: Failed to trigger test adzan - ${e.message}');
      return false;
    } on MissingPluginException {
      debugPrint('AdzanChannel: Native plugin not available (testAdzan)');
      return false;
    }
  }

  /// Check whether the app can schedule exact alarms (Android 12+).
  static Future<bool> canScheduleExactAlarms() async {
    if (kIsWeb) return true;

    try {
      final result = await _channel.invokeMethod<bool>('canScheduleExactAlarms');
      return result ?? true;
    } on PlatformException catch (e) {
      debugPrint('AdzanChannel: Failed to check exact alarm permission - ${e.message}');
      return true;
    } on MissingPluginException {
      return true;
    }
  }

  /// Open Android Exact Alarm settings screen (Android 12+).
  static Future<void> openExactAlarmSettings() async {
    if (kIsWeb) return;

    try {
      await _channel.invokeMethod<dynamic>('openExactAlarmSettings');
    } on PlatformException catch (e) {
      debugPrint('AdzanChannel: Failed to open exact alarm settings - ${e.message}');
    } on MissingPluginException {
      debugPrint('AdzanChannel: Native plugin not available (openExactAlarmSettings)');
    }
  }

  /// Check if the app is exempt from Android battery optimizations.
  static Future<bool> isIgnoringBatteryOptimizations() async {
    if (kIsWeb) return true;

    try {
      final result = await _channel.invokeMethod<bool>('isIgnoringBatteryOptimizations');
      return result ?? false;
    } on PlatformException catch (e) {
      debugPrint('AdzanChannel: Failed to check battery optimization - ${e.message}');
      return false;
    } on MissingPluginException {
      return false;
    }
  }

  /// Request system dialog to exempt app from battery optimizations.
  static Future<bool> requestIgnoreBatteryOptimization() async {
    if (kIsWeb) return true;

    try {
      final result = await _channel.invokeMethod<bool>('requestIgnoreBatteryOptimization');
      return result ?? false;
    } on PlatformException catch (e) {
      debugPrint('AdzanChannel: Failed to request battery exemption - ${e.message}');
      return false;
    } on MissingPluginException {
      return false;
    }
  }

  /// Open system battery optimization settings screen.
  static Future<void> openBatterySettings() async {
    if (kIsWeb) return;

    try {
      await _channel.invokeMethod<dynamic>('openBatterySettings');
    } on PlatformException catch (e) {
      debugPrint('AdzanChannel: Failed to open battery settings - ${e.message}');
    } on MissingPluginException {
      debugPrint('AdzanChannel: Native plugin not available (openBatterySettings)');
    }
  }

  /// Open Android App Info settings screen.
  static Future<void> openAppSettings() async {
    if (kIsWeb) return;

    try {
      await _channel.invokeMethod<dynamic>('openAppSettings');
    } on PlatformException catch (e) {
      debugPrint('AdzanChannel: Failed to open app settings - ${e.message}');
    } on MissingPluginException {
      debugPrint('AdzanChannel: Native plugin not available (openAppSettings)');
    }
  }
}
