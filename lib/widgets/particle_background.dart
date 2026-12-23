import 'dart:math' as math;
import 'package:flutter/material.dart';

/// Floating particle background animation
class ParticleBackground extends StatefulWidget {
  const ParticleBackground({super.key});

  @override
  State<ParticleBackground> createState() => _ParticleBackgroundState();
}

class _ParticleBackgroundState extends State<ParticleBackground>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  final math.Random _random = math.Random();
  final List<Particle> _particles = [];
  static const int _particleCount = 50;

  @override
  void initState() {
    super.initState();
    _initParticles();
    _controller = AnimationController(
      duration: const Duration(seconds: 1),
      vsync: this,
    )
      ..addListener(_stepParticles)
      ..repeat();
  }

  void _initParticles() {
    for (int i = 0; i < _particleCount; i++) {
      _particles.add(Particle(
        x: _random.nextDouble(),
        y: _random.nextDouble(),
        size: _random.nextDouble() * 2 + 0.5,
        speed: _random.nextDouble() * 0.0005 + 0.0002,
        opacity: _random.nextDouble() * 0.3 + 0.1,
      ));
    }
  }

  void _stepParticles() {
    for (final particle in _particles) {
      particle.y -= particle.speed;
      if (particle.y < 0) {
        particle.y = 1;
        particle.x = _random.nextDouble();
      }
    }
  }

  @override
  void dispose() {
    _controller
      ..removeListener(_stepParticles)
      ..dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      child: CustomPaint(
        size: MediaQuery.sizeOf(context),
        painter: ParticlePainter(_particles, repaint: _controller),
      ),
    );
  }
}

/// Data model for a single particle
class Particle {
  double x;
  double y;
  double size;
  double speed;
  double opacity;

  Particle({
    required this.x,
    required this.y,
    required this.size,
    required this.speed,
    required this.opacity,
  });
}

/// CustomPainter for rendering particles
class ParticlePainter extends CustomPainter {
  final List<Particle> particles;
  final Paint _paint = Paint()..style = PaintingStyle.fill;

  ParticlePainter(this.particles, {super.repaint});

  @override
  void paint(Canvas canvas, Size size) {
    for (final particle in particles) {
      _paint.color = Colors.white.withAlpha((particle.opacity * 255).round());
      canvas.drawCircle(
        Offset(particle.x * size.width, particle.y * size.height),
        particle.size,
        _paint,
      );
    }
  }

  @override
  bool shouldRepaint(ParticlePainter oldDelegate) =>
      oldDelegate.particles != particles;
}
