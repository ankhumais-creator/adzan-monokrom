import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' as ui;
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_compass/flutter_compass.dart';
import 'package:geolocator/geolocator.dart';
import 'package:vibration/vibration.dart';

import '../../core/bahasa.dart';
import '../../core/theme/app_theme.dart';
import '../../services/adzan_channel.dart';

/// Computes the signed shortest angular delta in degrees `[-180, 180]`
/// from [deviceHeading] to [qiblaDirection].
/// Positive means turn clockwise (right); negative means turn counter-clockwise (left).
double computeQiblaAngularDelta(double qiblaDirection, double deviceHeading) {
  return ((qiblaDirection - deviceHeading + 540.0) % 360.0) - 180.0;
}

/// Heading dari utara sejati, 0-360. `flutter_compass` di Android memberi heading dari utara magnetik;
/// [deklinasi] positif berarti utara magnetik ada di timur utara sejati.
double headingSejati(double headingMagnetik, double deklinasi) => (headingMagnetik + deklinasi) % 360.0;

/// Evaluates whether Android/iOS compass accuracy indicates calibration is needed.
/// Matches `flutter_compass` Android mapping: 15 = high, 30 = medium, 45 = low, null = unreliable.
bool isCompassCalibrationNeeded({
  required bool hasReceivedEvent,
  required double? accuracy,
}) {
  if (!hasReceivedEvent) return false;
  return accuracy == null || accuracy >= 45.0;
}

/// Qibla compass view showing direction to Ka'bah with Haptic Qibla Lock
/// and magnetometer calibration status.
class QiblaCompassView extends StatefulWidget {
  final Position? currentPosition;
  final bool vibrationEnabled;
  final Stream<CompassEvent>? compassStream;

  const QiblaCompassView({
    super.key,
    this.currentPosition,
    this.vibrationEnabled = true,
    this.compassStream,
  });

  @override
  State<QiblaCompassView> createState() => _QiblaCompassViewState();
}

class _QiblaCompassViewState extends State<QiblaCompassView> {
  static const double _lockEnterThresholdDeg = 3.0;
  static const double _lockExitThresholdDeg = 5.0;
  static const Duration _hapticCooldown = Duration(milliseconds: 1500);

  double _qiblaDirection = 0;
  double _deviceHeading = 0;
  double _deklinasi = 0;
  double? _compassAccuracy;
  bool _hasReceivedCompassEvent = false;
  bool _isQiblaLocked = false;
  DateTime? _lastLockHapticAt;
  StreamSubscription<CompassEvent>? _compassSubscription;
  bool _hasCompassSupport = true;

  // Ka'bah coordinates
  static const double kaabaLat = 21.4225;
  static const double kaabaLng = 39.8262;

  @override
  void initState() {
    super.initState();
    _calculateQiblaDirection();
    _muatDeklinasi();
    _initCompass();
  }

  @override
  void didUpdateWidget(covariant QiblaCompassView oldWidget) {
    super.didUpdateWidget(oldWidget);
    final oldPos = oldWidget.currentPosition;
    final newPos = widget.currentPosition;
    if (oldPos?.latitude != newPos?.latitude ||
        oldPos?.longitude != newPos?.longitude) {
      _calculateQiblaDirection();
      _muatDeklinasi();
    }
    if (oldWidget.compassStream != widget.compassStream) {
      _compassSubscription?.cancel();
      _initCompass();
    }
  }

  /// Sekali per lokasi.
  Future<void> _muatDeklinasi() async {
    final posisi = widget.currentPosition;
    if (posisi == null) return;
    final deklinasi = await AdzanChannel.deklinasi(posisi.latitude, posisi.longitude);
    if (mounted) _deklinasi = deklinasi;
  }

  Future<void> _initCompass() async {
    final stream = widget.compassStream ?? FlutterCompass.events;
    if (stream == null) {
      if (mounted) {
        setState(() => _hasCompassSupport = false);
      }
      return;
    }

    _compassSubscription = stream.listen((CompassEvent event) {
      if (event.heading == null || !mounted) return;
      final newHeading = headingSejati(event.heading!, _deklinasi);
      final deltaAbs = computeQiblaAngularDelta(_qiblaDirection, newHeading).abs();
      final wasLocked = _isQiblaLocked;
      final nowLocked = widget.currentPosition != null &&
          (wasLocked
              ? deltaAbs <= _lockExitThresholdDeg
              : deltaAbs <= _lockEnterThresholdDeg);

      setState(() {
        _hasReceivedCompassEvent = true;
        _deviceHeading = newHeading;
        _compassAccuracy = event.accuracy;
        _isQiblaLocked = nowLocked;
      });

      if (!wasLocked && nowLocked) {
        _triggerQiblaLockHaptic();
      }
    });
  }

  Future<void> _triggerQiblaLockHaptic() async {
    if (!widget.vibrationEnabled || kIsWeb) return;

    final now = DateTime.now();
    if (_lastLockHapticAt != null && now.difference(_lastLockHapticAt!) < _hapticCooldown) {
      return;
    }
    _lastLockHapticAt = now;

    try {
      await HapticFeedback.mediumImpact();
      final hasVibrator = await Vibration.hasVibrator();
      if (hasVibrator == true) {
        await Vibration.vibrate(duration: 45);
      }
    } catch (_) {
      // Ignore on unsupported devices or unit test environments
    }
  }

  void _calculateQiblaDirection() {
    if (widget.currentPosition == null) return;

    final lat1 = widget.currentPosition!.latitude * (math.pi / 180);
    final lng1 = widget.currentPosition!.longitude * (math.pi / 180);
    const lat2 = kaabaLat * (math.pi / 180);
    const lng2 = kaabaLng * (math.pi / 180);

    final dLng = lng2 - lng1;

    final y = math.sin(dLng) * math.cos(lat2);
    final x = math.cos(lat1) * math.sin(lat2) -
        math.sin(lat1) * math.cos(lat2) * math.cos(dLng);

    var bearing = math.atan2(y, x);
    bearing = bearing * (180 / math.pi);
    bearing = (bearing + 360) % 360;

    setState(() => _qiblaDirection = bearing);
  }

  @override
  void dispose() {
    _compassSubscription?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final tokens = AppThemeTokens.of(context);
    final qiblaRelative = (_qiblaDirection - _deviceHeading + 360) % 360;
    final signedDelta = computeQiblaAngularDelta(_qiblaDirection, _deviceHeading);
    final needsCalibration = isCompassCalibrationNeeded(
      hasReceivedEvent: _hasReceivedCompassEvent,
      accuracy: _compassAccuracy,
    );
    final lockColor = tokens.isDark ? const Color(0xFF6EE7B7) : const Color(0xFF0F8A5F);
    final activePointerColor = _isQiblaLocked ? lockColor : tokens.accent;

    return SingleChildScrollView(
      child: Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 12),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                t('ARAH KIBLAT', 'QIBLA COMPASS'),
                style: tokens.headingStyle(
                  color: tokens.isSakura ? tokens.accent : tokens.textPrimary,
                  fontSize: tokens.isSakura ? 18 : 14,
                  letterSpacing: 6,
                  fontWeight: tokens.isSakura ? FontWeight.w500 : FontWeight.w300,
                ),
              ),
              const SizedBox(height: 16),

              // Calibration Warning Pill (only shown when sensor reports low/unreliable accuracy)
              if (needsCalibration) ...[
                GestureDetector(
                  onTap: () => _showCalibrationDialog(tokens),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
                    decoration: BoxDecoration(
                      color: Colors.amber.withAlpha(tokens.isDark ? 32 : 28),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: Colors.amber.withAlpha(130)),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.screen_rotation_alt_rounded,
                          size: 15,
                          color: tokens.isDark ? Colors.amber.shade300 : Colors.amber.shade800,
                        ),
                        const SizedBox(width: 8),
                        Text(
                          t('Sensor perlu dikalibrasi • Pencet buat panduan', 'Calibrate your sensor • Tap for help'),
                          style: tokens.bodyStyle(
                            color: tokens.isDark ? Colors.amber.shade200 : Colors.amber.shade900,
                            fontSize: 11.5,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 16),
              ] else
                const SizedBox(height: 12),

              if (!_hasCompassSupport)
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 32),
                  child: Text(
                    t('HP ini nggak punya sensor kompas', 'This phone has no compass sensor'),
                    style: tokens.bodyStyle(
                      color: tokens.textSecondary,
                      fontSize: 14,
                    ),
                    textAlign: TextAlign.center,
                  ),
                )
              else ...[
                // Compass Widget with Animated Qibla Lock Glow
                AnimatedContainer(
                  duration: const Duration(milliseconds: 260),
                  width: 258,
                  height: 258,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    boxShadow: _isQiblaLocked
                        ? [
                            BoxShadow(
                              color: lockColor.withAlpha(tokens.isDark ? 75 : 55),
                              blurRadius: 28,
                              spreadRadius: 3,
                            ),
                          ]
                        : null,
                  ),
                  child: Center(
                    child: SizedBox(
                      width: 250,
                      height: 250,
                      child: Stack(
                        alignment: Alignment.center,
                        children: [
                          // Fixed top alignment notch showing where top of phone points
                          Positioned(
                            top: 0,
                            child: Container(
                              width: 10,
                              height: 10,
                              decoration: BoxDecoration(
                                color: _isQiblaLocked ? lockColor : tokens.borderStrong,
                                shape: BoxShape.circle,
                              ),
                            ),
                          ),

                          // Compass Circle - rotates with device heading
                          Transform.rotate(
                            angle: -_deviceHeading * (math.pi / 180),
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 220),
                              width: 250,
                              height: 250,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: tokens.isSakura
                                    ? tokens.surface.withAlpha(tokens.isDark ? 110 : 170)
                                    : Colors.transparent,
                                border: Border.all(
                                  color: _isQiblaLocked ? lockColor : tokens.borderStrong,
                                  width: _isQiblaLocked ? 2.5 : 2,
                                ),
                              ),
                              child: CustomPaint(
                                painter: CompassPainter(
                                  tickColor: _isQiblaLocked
                                      ? lockColor.withAlpha(170)
                                      : tokens.borderStrong,
                                  labelColor: tokens.textSecondary,
                                  ornamentColor: tokens.ornamentColor,
                                  isSakura: tokens.isSakura,
                                ),
                              ),
                            ),
                          ),

                          // Qibla Arrow - points to Qibla relative to device
                          Transform.rotate(
                            angle: qiblaRelative * (math.pi / 180),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.mosque,
                                  color: activePointerColor,
                                  size: _isQiblaLocked ? 28 : 24,
                                ),
                                Container(
                                  width: _isQiblaLocked ? 5 : 4,
                                  height: 72,
                                  decoration: BoxDecoration(
                                    gradient: LinearGradient(
                                      begin: Alignment.topCenter,
                                      end: Alignment.bottomCenter,
                                      colors: [
                                        activePointerColor,
                                        activePointerColor.withAlpha(50),
                                      ],
                                    ),
                                    borderRadius: BorderRadius.circular(2.5),
                                  ),
                                ),
                                // Penyeimbang supaya jarum berputar di pusat kompas.
                                SizedBox(height: _isQiblaLocked ? 100 : 96),
                              ],
                            ),
                          ),

                          // Center dot
                          Container(
                            width: 12,
                            height: 12,
                            decoration: BoxDecoration(
                              color: activePointerColor,
                              shape: BoxShape.circle,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),

                const SizedBox(height: 24),

                // Qibla Lock Status Pill / Directional Turn Guide
                AnimatedSwitcher(
                  duration: const Duration(milliseconds: 220),
                  child: _isQiblaLocked
                      ? Container(
                          key: const ValueKey('qibla_locked'),
                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                          decoration: BoxDecoration(
                            color: lockColor.withAlpha(32),
                            borderRadius: BorderRadius.circular(24),
                            border: Border.all(color: lockColor.withAlpha(150)),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(Icons.check_circle_rounded, color: lockColor, size: 16),
                              const SizedBox(width: 8),
                              Text(
                                t('ARAH KIBLAT TEPAT', 'FACING QIBLA'),
                                style: tokens.headingStyle(
                                  color: lockColor,
                                  fontSize: 12,
                                  letterSpacing: 2,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        )
                      : widget.currentPosition != null && _hasReceivedCompassEvent
                          ? Text(
                              key: const ValueKey('qibla_turn_hint'),
                              signedDelta >= 0
                                  ? t('Putar ke kanan ${signedDelta.abs().round()}°', 'Turn right ${signedDelta.abs().round()}°')
                                  : t('Putar ke kiri ${signedDelta.abs().round()}°', 'Turn left ${signedDelta.abs().round()}°'),
                              style: tokens.bodyStyle(
                                color: tokens.textSecondary,
                                fontSize: 13,
                                letterSpacing: 0.6,
                              ),
                            )
                          : const SizedBox(key: ValueKey('qibla_idle'), height: 18),
                ),

                const SizedBox(height: 16),

                Text(
                  '${_qiblaDirection.toStringAsFixed(1)}°',
                  style: tokens.displayTimeStyle(
                    color: _isQiblaLocked ? lockColor : tokens.textPrimary,
                    fontSize: 32,
                    fontWeight: FontWeight.w200,
                    letterSpacing: 4,
                  ),
                ),

                const SizedBox(height: 6),

                Text(
                  t('dari arah utara', 'from north'),
                  style: tokens.bodyStyle(
                    color: tokens.textMuted,
                    fontSize: 12,
                    letterSpacing: 2,
                  ),
                ),

                const SizedBox(height: 12),

                Text(
                  _buildSensorSubtitle(),
                  style: tokens.bodyStyle(
                    color: tokens.textMuted.withAlpha(170),
                    fontSize: 10.5,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  String _buildSensorSubtitle() {
    final base = 'Heading: ${_deviceHeading.toStringAsFixed(0)}°';
    if (!_hasReceivedCompassEvent) return base;
    final acc = _compassAccuracy;
    if (acc == null || acc >= 45) return '$base • ${t('Akurasi: Rendah', 'Accuracy: Low')}';
    if (acc >= 30) return '$base • ${t('Akurasi: Sedang', 'Accuracy: Medium')}';
    return '$base • ${t('Akurasi: Tinggi', 'Accuracy: High')}';
  }

  void _showCalibrationDialog(AppThemeTokens tokens) {
    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: tokens.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text(
          t('KALIBRASI KOMPAS', 'CALIBRATE COMPASS'),
          style: tokens.headingStyle(
            color: tokens.textPrimary,
            fontSize: 15,
            letterSpacing: 3,
            fontWeight: FontWeight.w500,
          ),
        ),
        content: Text(
          t(
            '1. Jauhkan HP dari casing magnet, speaker, atau benda logam.\n'
                '2. Pegang HP, gerakkan membentuk angka 8 di udara 2–3 kali.\n'
                '3. HP-nya datar ya, pas nyari arah Kiblat.',
            '1. Keep your phone away from magnetic cases, speakers, or metal.\n'
                '2. Move it in a figure 8 in the air, 2–3 times.\n'
                '3. Hold your phone flat while you find the Qibla.',
          ),
          style: tokens.bodyStyle(
            color: tokens.textSecondary,
            fontSize: 13.5,
            height: 1.6,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(
              t('OKE', 'OK'),
              style: tokens.headingStyle(
                color: tokens.accent,
                fontSize: 12,
                letterSpacing: 2,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// CustomPainter for compass dial
class CompassPainter extends CustomPainter {
  final Color tickColor;
  final Color labelColor;
  final Color ornamentColor;
  final bool isSakura;

  CompassPainter({
    required this.tickColor,
    required this.labelColor,
    required this.ornamentColor,
    required this.isSakura,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width / 2 - 20;

    final paint = Paint()
      ..color = tickColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;

    // Subtle Islamic 8-point inner star inside compass dial in Sakura theme
    if (isSakura) {
      final starPaint = Paint()
        ..color = ornamentColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.9;
      final side = radius * 0.92;
      for (final rot in [0.0, math.pi / 4]) {
        canvas.save();
        canvas.translate(center.dx, center.dy);
        canvas.rotate(rot);
        canvas.drawRect(
          Rect.fromCenter(center: Offset.zero, width: side, height: side),
          starPaint,
        );
        canvas.restore();
      }
    }

    // Draw tick marks
    for (int i = 0; i < 360; i += 15) {
      final angle = i * (math.pi / 180);
      final isCardinal = i % 90 == 0;
      final tickLength = isCardinal ? 15.0 : 8.0;

      final start = Offset(
        center.dx + (radius - tickLength) * math.sin(angle),
        center.dy - (radius - tickLength) * math.cos(angle),
      );
      final end = Offset(
        center.dx + radius * math.sin(angle),
        center.dy - radius * math.cos(angle),
      );

      canvas.drawLine(start, end, paint);
    }

    // Draw cardinal directions
    final textPainter = TextPainter(
      textDirection: ui.TextDirection.ltr,
    );

    const directions = ['N', 'E', 'S', 'W'];
    for (int i = 0; i < 4; i++) {
      final angle = (i * 90) * (math.pi / 180);
      final textOffset = Offset(
        center.dx + (radius - 30) * math.sin(angle) - 6,
        center.dy - (radius - 30) * math.cos(angle) - 8,
      );

      textPainter.text = TextSpan(
        text: directions[i],
        style: TextStyle(
          fontFamily: AppFontFamilies.inter,
          color: labelColor,
          fontSize: 14,
          fontWeight: FontWeight.w500,
        ),
      );
      textPainter.layout();
      textPainter.paint(canvas, textOffset);
    }
  }

  @override
  bool shouldRepaint(CompassPainter oldDelegate) =>
      oldDelegate.tickColor != tickColor ||
      oldDelegate.labelColor != labelColor ||
      oldDelegate.ornamentColor != ornamentColor ||
      oldDelegate.isSakura != isSakura;
}
