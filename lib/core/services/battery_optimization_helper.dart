import '../../services/adzan_channel.dart';

/// Helper for managing battery optimization settings.
/// Delegates platform channel calls to the unified [AdzanChannel].
class BatteryOptimizationHelper {
  /// Check if app is ignoring battery optimizations.
  static Future<bool> isIgnoringBatteryOptimizations() =>
      AdzanChannel.isIgnoringBatteryOptimizations();

  /// Request to ignore battery optimization (shows system dialog).
  static Future<bool> requestIgnoreBatteryOptimization() =>
      AdzanChannel.requestIgnoreBatteryOptimization();

  /// Open battery settings screen.
  static Future<void> openBatterySettings() =>
      AdzanChannel.openBatterySettings();

  /// Open app settings.
  static Future<void> openAppSettings() => AdzanChannel.openAppSettings();

  /// Get manufacturer-specific instructions for battery optimization.
  static String getManufacturerInstructions() {
    return '''
📱 Petunjuk Khusus Merek HP:

🔴 Xiaomi/Redmi:
• Buka Pengaturan > Aplikasi > Kelola Aplikasi
• Cari "Adzan Monokrom"
• Izinkan "Autostart"
• Penghemat Baterai > Tanpa Batasan

🟠 OPPO/Realme:
• Pengaturan > Manajemen Aplikasi
• Cari aplikasi > Izin > Latar Belakang
• Izinkan "Mulai Otomatis"

🟢 Samsung:
• Pengaturan > Aplikasi > Adzan Monokrom
• Baterai > Tidak Terbatas

🔵 Vivo:
• i Manager > Manajer Aplikasi
• Izin Autostart > Aktifkan

⚪ Huawei:
• Pengaturan > Baterai > Peluncuran Aplikasi
• Matikan "Kelola Otomatis" > Aktifkan semua toggle
''';
  }
}
