import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../core/bahasa.dart';
import '../core/theme/app_theme.dart';

/// Monochrome / theme-adaptive loading widget with pulse animation
class LoadingWidget extends StatelessWidget {
  const LoadingWidget({super.key});

  @override
  Widget build(BuildContext context) {
    final tokens = AppThemeTokens.of(context);

    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        SizedBox(
          width: 40,
          height: 40,
          child: CircularProgressIndicator(
            strokeWidth: 1.5,
            valueColor: AlwaysStoppedAnimation<Color>(tokens.accent),
          ),
        ),
        const SizedBox(height: 24),
        Text(
          t('MEMUAT...', 'LOADING...'),
          style: tokens.headingStyle(
            color: tokens.textMuted,
            fontSize: 12,
            letterSpacing: 6,
            fontWeight: FontWeight.w300,
          ),
        )
            .animate(onPlay: (controller) => controller.repeat())
            .fadeIn(duration: 1000.ms)
            .then()
            .fadeOut(duration: 1000.ms),
      ],
    );
  }
}
