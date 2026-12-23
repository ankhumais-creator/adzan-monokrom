import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../core/theme/app_theme.dart';

/// Animated falling Japanese sakura petals drawn purely with Flutter Canvas
/// Bezier paths. Isolated in a [RepaintBoundary] with pre-cached path & reused [Paint].
class SakuraPetalBackground extends StatefulWidget {
  const SakuraPetalBackground({super.key});

  @override
  State<SakuraPetalBackground> createState() => _SakuraPetalBackgroundState();
}

class _SakuraPetalBackgroundState extends State<SakuraPetalBackground>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  final math.Random _random = math.Random(42);
  final List<SakuraPetal> _petals = [];
  double _elapsedSeconds = 0.0;
  int _lastTargetCount = 0;

  @override
  void initState() {
    super.initState();
    _ensurePetalCount(20);
    _controller = AnimationController(
      duration: const Duration(seconds: 1),
      vsync: this,
    )
      ..addListener(_stepPetals)
      ..repeat();
  }

  void _ensurePetalCount(int targetCount) {
    if (targetCount == _lastTargetCount) return;
    _lastTargetCount = targetCount;

    while (_petals.length < targetCount) {
      final depth = _random.nextDouble(); // 0 = far, 1 = near
      _petals.add(
        SakuraPetal(
          x: _random.nextDouble(),
          y: _random.nextDouble(),
          size: 7.0 + depth * 8.5,
          fallSpeed: 0.00045 + depth * 0.00065,
          driftAmplitude: 0.00025 + depth * 0.00045,
          driftFrequency: 0.6 + _random.nextDouble() * 0.9,
          angle: _random.nextDouble() * math.pi * 2,
          spinSpeed: (_random.nextDouble() - 0.5) * 0.025,
          flutterPhase: _random.nextDouble() * math.pi * 2,
          flutterSpeed: 1.2 + _random.nextDouble() * 1.4,
          opacity: 0.16 + depth * 0.34,
          useSecondaryColor: _random.nextBool(),
        ),
      );
    }
    if (_petals.length > targetCount) {
      _petals.removeRange(targetCount, _petals.length);
    }
  }

  void _stepPetals() {
    _elapsedSeconds += 1.0 / 60.0;
    for (final petal in _petals) {
      petal.y += petal.fallSpeed;
      petal.x += math.sin(_elapsedSeconds * petal.driftFrequency + petal.flutterPhase) *
              petal.driftAmplitude +
          0.00008; // Gentle breeze toward right
      petal.angle += petal.spinSpeed;
      petal.flutter = math.cos(_elapsedSeconds * petal.flutterSpeed + petal.flutterPhase);

      if (petal.y > 1.06) {
        petal.y = -0.06;
        petal.x = _random.nextDouble();
      }
      if (petal.x > 1.08) {
        petal.x = -0.06;
      } else if (petal.x < -0.08) {
        petal.x = 1.06;
      }
    }
  }

  @override
  void dispose() {
    _controller
      ..removeListener(_stepPetals)
      ..dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    final tokens = AppThemeTokens.of(context);
    final responsiveCount = (size.width / 19).round().clamp(16, 26);
    _ensurePetalCount(responsiveCount);

    return RepaintBoundary(
      child: CustomPaint(
        size: size,
        painter: SakuraPetalPainter(
          petals: _petals,
          primaryColor: tokens.petalPrimary,
          secondaryColor: tokens.petalSecondary,
          repaint: _controller,
        ),
      ),
    );
  }
}

/// Data model for a single sakura petal.
class SakuraPetal {
  double x;
  double y;
  final double size;
  final double fallSpeed;
  final double driftAmplitude;
  final double driftFrequency;
  double angle;
  final double spinSpeed;
  final double flutterPhase;
  final double flutterSpeed;
  double flutter;
  final double opacity;
  final bool useSecondaryColor;

  SakuraPetal({
    required this.x,
    required this.y,
    required this.size,
    required this.fallSpeed,
    required this.driftAmplitude,
    required this.driftFrequency,
    required this.angle,
    required this.spinSpeed,
    required this.flutterPhase,
    required this.flutterSpeed,
    this.flutter = 1.0,
    required this.opacity,
    required this.useSecondaryColor,
  });
}

/// Renders notched sakura petals using a single pre-built unit Bezier [Path].
class SakuraPetalPainter extends CustomPainter {
  final List<SakuraPetal> petals;
  final Color primaryColor;
  final Color secondaryColor;
  final Paint _fillPaint = Paint()..style = PaintingStyle.fill;
  final Paint _veinPaint = Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = 0.6;

  static final Path _unitPetalPath = _buildUnitPetalPath();

  SakuraPetalPainter({
    required this.petals,
    required this.primaryColor,
    required this.secondaryColor,
    super.repaint,
  });

  /// Unit sakura petal centered around (0, 0) with signature apical notch.
  static Path _buildUnitPetalPath() {
    return Path()
      ..moveTo(0, 0.55)
      ..cubicTo(-0.46, 0.25, -0.52, -0.28, -0.18, -0.55)
      ..quadraticBezierTo(-0.04, -0.42, 0.0, -0.34)
      ..quadraticBezierTo(0.04, -0.42, 0.18, -0.55)
      ..cubicTo(0.52, -0.28, 0.46, 0.25, 0, 0.55)
      ..close();
  }

  @override
  void paint(Canvas canvas, Size size) {
    for (final petal in petals) {
      final baseColor = petal.useSecondaryColor ? secondaryColor : primaryColor;
      _fillPaint.color = baseColor.withAlpha((petal.opacity * 255).round());

      final px = petal.x * size.width;
      final py = petal.y * size.height;
      final scaleX = petal.size * (0.45 + 0.55 * petal.flutter.abs());
      final scaleY = petal.size;

      canvas.save();
      canvas.translate(px, py);
      canvas.rotate(petal.angle);
      canvas.scale(scaleX, scaleY);
      canvas.drawPath(_unitPetalPath, _fillPaint);

      // Subtle central petal vein
      _veinPaint.color = baseColor.withAlpha((petal.opacity * 110).round());
      canvas.drawLine(const Offset(0, 0.42), const Offset(0, -0.18), _veinPaint);
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(SakuraPetalPainter oldDelegate) =>
      oldDelegate.petals != petals ||
      oldDelegate.primaryColor != primaryColor ||
      oldDelegate.secondaryColor != secondaryColor;
}

/// Decorative vector layer blending Japanese minimalist sakura corner branches
/// with a subtle Islamic Rub el Hizb (8-pointed star) geometric halo behind the clock.
class SakuraIslamicOrnament extends StatelessWidget {
  final Animation<double> breathingAnimation;

  const SakuraIslamicOrnament({
    super.key,
    required this.breathingAnimation,
  });

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    final tokens = AppThemeTokens.of(context);

    return IgnorePointer(
      child: RepaintBoundary(
        child: CustomPaint(
          size: size,
          painter: SakuraIslamicOrnamentPainter(
            animation: breathingAnimation,
            ornamentColor: tokens.ornamentColor,
            petalColor: tokens.petalPrimary,
            accentColor: tokens.accent,
            accentSoftColor: tokens.accentSoft,
          ),
        ),
      ),
    );
  }
}

class SakuraIslamicOrnamentPainter extends CustomPainter {
  final Animation<double> animation;
  final Color ornamentColor;
  final Color petalColor;
  final Color accentColor;
  final Color accentSoftColor;

  final Paint _linePaint = Paint()..style = PaintingStyle.stroke;
  final Paint _fillPaint = Paint()..style = PaintingStyle.fill;

  SakuraIslamicOrnamentPainter({
    required this.animation,
    required this.ornamentColor,
    required this.petalColor,
    required this.accentColor,
    required this.accentSoftColor,
  }) : super(repaint: animation);

  @override
  void paint(Canvas canvas, Size size) {
    final shortest = size.shortestSide;
    final breath = animation.value; // 0.3..0.7

    // 1. Subtle Islamic Rub el Hizb (8-point star) & concentric mihrab rings around center
    final center = Offset(size.width * 0.5, size.height * 0.42);
    final starRadius = shortest * (0.31 + (breath - 0.5) * 0.025);

    _linePaint
      ..color = ornamentColor
      ..strokeWidth = 1.0;

    // Outer dashed-feel ring & inner solid ring
    canvas.drawCircle(center, starRadius * 1.12, _linePaint);
    _linePaint.color = ornamentColor.withAlpha((ornamentColor.a * 170).round());
    canvas.drawCircle(center, starRadius * 0.96, _linePaint);

    // Two overlapping rotated squares = Rub el Hizb
    final squareSide = starRadius * 1.32;
    _drawRotatedSquare(canvas, center, squareSide, 0);
    _drawRotatedSquare(canvas, center, squareSide, math.pi / 4);

    // 2. Minimalist Japanese sakura branch curving gently from top-right edge
    _drawSakuraCornerBranch(canvas, size, shortest);
  }

  void _drawRotatedSquare(Canvas canvas, Offset center, double side, double rotation) {
    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.rotate(rotation);
    final rect = Rect.fromCenter(center: Offset.zero, width: side, height: side);
    canvas.drawRect(rect, _linePaint);
    canvas.restore();
  }

  void _drawSakuraCornerBranch(Canvas canvas, Size size, double shortest) {
    final scale = (shortest / 390.0).clamp(0.75, 1.35);
    final branchColor = accentColor.withAlpha(55);

    _linePaint
      ..color = branchColor
      ..strokeWidth = 1.5 * scale
      ..strokeCap = StrokeCap.round;

    // Main curved branch entering from top-right margin
    final start = Offset(size.width + 6, size.height * 0.11);
    final cp1 = Offset(size.width - 56 * scale, size.height * 0.14);
    final cp2 = Offset(size.width - 96 * scale, size.height * 0.19);
    final tip = Offset(size.width - 134 * scale, size.height * 0.22);

    final mainBranch = Path()
      ..moveTo(start.dx, start.dy)
      ..cubicTo(cp1.dx, cp1.dy, cp2.dx, cp2.dy, tip.dx, tip.dy);
    canvas.drawPath(mainBranch, _linePaint);

    // Secondary twig
    final twigStart = Offset(size.width - 68 * scale, size.height * 0.155);
    final twigEnd = Offset(size.width - 94 * scale, size.height * 0.125);
    final twig = Path()
      ..moveTo(twigStart.dx, twigStart.dy)
      ..quadraticBezierTo(
        size.width - 84 * scale,
        size.height * 0.145,
        twigEnd.dx,
        twigEnd.dy,
      );
    canvas.drawPath(twig, _linePaint);

    // Three subtle 5-petal sakura blossoms along the branch
    _drawBlossom(canvas, Offset(size.width - 50 * scale, size.height * 0.145), 11.5 * scale, 0.25);
    _drawBlossom(canvas, Offset(size.width - 94 * scale, size.height * 0.125), 8.5 * scale, -0.4);
    _drawBlossom(canvas, Offset(size.width - 122 * scale, size.height * 0.212), 10.0 * scale, 0.6);

    // Tiny bud at tip
    _fillPaint.color = petalColor.withAlpha(115);
    canvas.drawCircle(tip, 3.2 * scale, _fillPaint);
  }

  void _drawBlossom(Canvas canvas, Offset center, double radius, double rotation) {
    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.rotate(rotation);

    _fillPaint.color = petalColor.withAlpha(78);
    for (int i = 0; i < 5; i++) {
      canvas.save();
      canvas.rotate(i * (2 * math.pi / 5));
      canvas.translate(0, -radius * 0.62);
      canvas.scale(radius * 0.82, radius * 0.92);
      canvas.drawPath(SakuraPetalPainter._unitPetalPath, _fillPaint);
      canvas.restore();
    }

    // Soft golden-rose stamen center
    _fillPaint.color = accentSoftColor.withAlpha(140);
    canvas.drawCircle(Offset.zero, radius * 0.22, _fillPaint);
    canvas.restore();
  }

  @override
  bool shouldRepaint(SakuraIslamicOrnamentPainter oldDelegate) =>
      oldDelegate.ornamentColor != ornamentColor ||
      oldDelegate.petalColor != petalColor ||
      oldDelegate.accentColor != accentColor ||
      oldDelegate.accentSoftColor != accentSoftColor;
}
