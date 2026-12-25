import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../../core/bahasa.dart';
import '../../core/services/battery_optimization_helper.dart';
import '../../core/theme/app_theme.dart';
import '../../services/adzan_channel.dart';

/// Settings page section for configuring reliable notifications.
/// Includes battery optimization and exact alarm permission guidance.
class NotificationSettingsSection extends StatefulWidget {
  const NotificationSettingsSection({super.key});

  @override
  State<NotificationSettingsSection> createState() => _NotificationSettingsSectionState();
}

class _NotificationSettingsSectionState extends State<NotificationSettingsSection>
    with WidgetsBindingObserver {
  bool _isIgnoringBatteryOptimization = false;
  bool _canScheduleExactAlarms = true;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _checkPermissions();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _checkPermissions();
    }
  }

  Future<void> _checkPermissions() async {
    if (kIsWeb) {
      if (mounted) {
        setState(() {
          _isIgnoringBatteryOptimization = true;
          _canScheduleExactAlarms = true;
          _isLoading = false;
        });
      }
      return;
    }

    final ignoring = await BatteryOptimizationHelper.isIgnoringBatteryOptimizations();
    final canSchedule = await AdzanChannel.canScheduleExactAlarms();

    if (mounted) {
      setState(() {
        _isIgnoringBatteryOptimization = ignoring;
        _canScheduleExactAlarms = canSchedule;
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (kIsWeb || _isLoading) {
      return const SizedBox.shrink();
    }

    final tokens = AppThemeTokens.of(context);
    final needsAttention = !_isIgnoringBatteryOptimization || !_canScheduleExactAlarms;

    if (!needsAttention) {
      return _buildAllGoodCard(tokens);
    }

    final warnColor = tokens.isDark ? Colors.orange.shade300 : Colors.orange.shade800;
    final errorColor = tokens.isDark ? Colors.red.shade300 : Colors.red.shade700;

    return Container(
      margin: const EdgeInsets.symmetric(vertical: 4),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.orange.withAlpha(tokens.isDark ? 30 : 22),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.orange.withAlpha(100)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.warning_amber_rounded,
                color: warnColor,
                size: 24,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  t('Pengaturan Notifikasi', 'Notification setup'),
                  style: tokens.bodyStyle(
                    color: tokens.textPrimary,
                    fontSize: 16,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            t('Biar notifikasi sholat tepat waktu, nyalakan ini:', 'For on-time prayer alerts, turn these on:'),
            style: tokens.bodyStyle(
              color: tokens.textSecondary,
              fontSize: 13,
            ),
          ),
          const SizedBox(height: 16),

          // Battery Optimization
          if (!_isIgnoringBatteryOptimization)
            _buildPermissionCard(
              tokens: tokens,
              icon: Icons.battery_saver,
              title: t('Penghemat Baterai', 'Battery saver'),
              description: t('Izinkan aplikasi jalan di latar belakang', 'Let the app run in the background'),
              status: t('Belum Diizinkan', 'Not allowed'),
              statusColor: errorColor,
              onTap: () async {
                await BatteryOptimizationHelper.requestIgnoreBatteryOptimization();
                await Future.delayed(const Duration(seconds: 1));
                _checkPermissions();
              },
            ),

          // Exact Alarm Permission
          if (!_canScheduleExactAlarms)
            _buildPermissionCard(
              tokens: tokens,
              icon: Icons.alarm,
              title: t('Alarm Tepat Waktu', 'Exact alarms'),
              description: t('Izinkan alarm biar waktunya tepat', 'Allow alarms so they ring on time'),
              status: t('Belum Diizinkan', 'Not allowed'),
              statusColor: errorColor,
              onTap: () async {
                await AdzanChannel.openExactAlarmSettings();
                await Future.delayed(const Duration(seconds: 1));
                _checkPermissions();
              },
            ),

          const SizedBox(height: 12),

          // Show detailed instructions
          GestureDetector(
            onTap: () => _showDetailedInstructions(tokens),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  Icons.help_outline,
                  color: tokens.textMuted,
                  size: 16,
                ),
                const SizedBox(width: 8),
                Text(
                  t('Lihat petunjuk lengkap', 'See full instructions'),
                  style: tokens.bodyStyle(
                    color: tokens.textMuted,
                    fontSize: 12,
                    decoration: TextDecoration.underline,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    )
        .animate()
        .fadeIn(duration: 400.ms)
        .slideY(begin: -0.1);
  }

  Widget _buildAllGoodCard(AppThemeTokens tokens) {
    final okColor = tokens.isDark ? Colors.green.shade300 : Colors.green.shade700;

    return Container(
      margin: const EdgeInsets.symmetric(vertical: 4),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.green.withAlpha(tokens.isDark ? 30 : 20),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.green.withAlpha(100)),
      ),
      child: Row(
        children: [
          Icon(
            Icons.check_circle,
            color: okColor,
            size: 24,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              t('Notifikasi sudah beres diatur', 'Notifications are all set'),
              style: tokens.bodyStyle(
                color: tokens.textSecondary,
                fontSize: 13,
              ),
            ),
          ),
        ],
      ),
    ).animate().fadeIn(duration: 400.ms);
  }

  Widget _buildPermissionCard({
    required AppThemeTokens tokens,
    required IconData icon,
    required String title,
    required String description,
    required String status,
    required Color statusColor,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: tokens.surface.withAlpha(tokens.isDark ? 160 : 220),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: tokens.border),
        ),
        child: Row(
          children: [
            Icon(icon, color: tokens.textSecondary, size: 24),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: tokens.bodyStyle(
                      color: tokens.textPrimary,
                      fontSize: 14,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    description,
                    style: tokens.bodyStyle(
                      color: tokens.textMuted,
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: statusColor.withAlpha(45),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(
                status,
                style: tokens.bodyStyle(
                  color: statusColor,
                  fontSize: 11,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showDetailedInstructions(AppThemeTokens tokens) {
    showModalBottomSheet(
      context: context,
      backgroundColor: tokens.surface,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => DraggableScrollableSheet(
        initialChildSize: 0.7,
        minChildSize: 0.5,
        maxChildSize: 0.9,
        expand: false,
        builder: (context, scrollController) => SingleChildScrollView(
          controller: scrollController,
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: tokens.borderStrong,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 24),
              Text(
                t('Petunjuk Pengaturan', 'Setup guide'),
                style: tokens.headingStyle(
                  color: tokens.textPrimary,
                  fontSize: 20,
                  letterSpacing: 1,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 16),
              Text(
                BatteryOptimizationHelper.getManufacturerInstructions(),
                style: tokens.bodyStyle(
                  color: tokens.textSecondary,
                  fontSize: 14,
                  height: 1.6,
                ),
              ),
              const SizedBox(height: 24),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () async {
                    Navigator.pop(context);
                    await BatteryOptimizationHelper.openAppSettings();
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: tokens.surfaceElevated,
                    foregroundColor: tokens.textPrimary,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: Text(
                    t('Buka Pengaturan Aplikasi', 'Open app settings'),
                    style: tokens.bodyStyle(
                      color: tokens.textPrimary,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
