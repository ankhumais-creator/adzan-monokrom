import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../../core/bahasa.dart';
import '../../core/theme/app_theme.dart';

/// Clock view showing countdown to next prayer time
class ClockView extends StatefulWidget {
  final String nextPrayer;
  final Duration countdown;

  const ClockView({
    super.key,
    required this.nextPrayer,
    required this.countdown,
  });

  @override
  State<ClockView> createState() => _ClockViewState();
}

class _ClockViewState extends State<ClockView> with SingleTickerProviderStateMixin {
  late AnimationController _breathController;
  late Animation<double> _breathAnimation;

  @override
  void initState() {
    super.initState();
    _breathController = AnimationController(
      duration: const Duration(milliseconds: 3000),
      vsync: this,
    )..repeat(reverse: true);

    _breathAnimation = Tween<double>(begin: 0.95, end: 1.05).animate(
      CurvedAnimation(
        parent: _breathController,
        curve: Curves.easeInOut,
      ),
    );
  }

  @override
  void dispose() {
    _breathController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final tokens = AppThemeTokens.of(context);
    final hours = widget.countdown.inHours;
    final minutes = widget.countdown.inMinutes.remainder(60);
    final seconds = widget.countdown.inSeconds.remainder(60);

    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        // Next Prayer Name with Glow / Modern Kufi in Sakura theme
        Text(
          namaSholat(widget.nextPrayer).toUpperCase(),
          style: tokens.headingStyle(
            color: tokens.isSakura ? tokens.accent : tokens.textPrimary,
            fontSize: tokens.isSakura ? 20 : 16,
            letterSpacing: tokens.isSakura ? 6 : 8,
            fontWeight: tokens.isSakura ? FontWeight.w500 : FontWeight.w300,
          ),
        )
            .animate(onPlay: (controller) => controller.repeat())
            .shimmer(
              color: tokens.accentSoft,
              duration: 2000.ms,
            ),

        const SizedBox(height: 24),

        // Countdown Timer with Breath Animation
        AnimatedBuilder(
          animation: _breathAnimation,
          builder: (context, child) {
            return Transform.scale(
              scale: _breathAnimation.value,
              child: Opacity(
                opacity: 0.7 + (_breathAnimation.value - 0.95) * 3, // 0.7 to 1.0
                child: child,
              ),
            );
          },
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              _buildTimeUnit(tokens, hours.toString().padLeft(2, '0'), t('JAM', 'HOURS')),
              _buildSeparator(tokens),
              _buildTimeUnit(tokens, minutes.toString().padLeft(2, '0'), t('MENIT', 'MINUTES')),
              _buildSeparator(tokens),
              _buildTimeUnit(tokens, seconds.toString().padLeft(2, '0'), t('DETIK', 'SECONDS')),
            ],
          ),
        ),

        const SizedBox(height: 16),

        Text(
          t('menuju waktu sholat', 'until prayer time'),
          style: tokens.bodyStyle(
            color: tokens.textMuted,
            fontSize: 12,
            letterSpacing: 2,
          ),
        ),
      ],
    );
  }

  Widget _buildTimeUnit(AppThemeTokens tokens, String value, String label) {
    return Column(
      children: [
        Text(
          value,
          style: tokens.displayTimeStyle(
            color: tokens.textPrimary,
            fontSize: tokens.isSakura ? 58 : 64,
            fontWeight: FontWeight.w200,
            letterSpacing: 4,
          ),
        ),
        Text(
          label,
          style: tokens.headingStyle(
            color: tokens.textMuted,
            fontSize: 10,
            letterSpacing: 3,
          ),
        ),
      ],
    );
  }

  Widget _buildSeparator(AppThemeTokens tokens) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8),
      child: Text(
        ':',
        style: tokens.displayTimeStyle(
          color: tokens.accent.withAlpha(90),
          fontSize: 48,
          fontWeight: FontWeight.w100,
        ),
      )
          .animate(onPlay: (controller) => controller.repeat())
          .fadeIn(duration: 500.ms)
          .then()
          .fadeOut(duration: 500.ms),
    );
  }
}
