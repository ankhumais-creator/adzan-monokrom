import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../../core/bahasa.dart';
import '../../core/theme/app_theme.dart';

/// Tasbih (Digital counter) view for dzikr counting
class TasbihView extends StatelessWidget {
  final int count;
  final int target;
  final VoidCallback onTap;
  final VoidCallback onReset;

  const TasbihView({
    super.key,
    required this.count,
    required this.target,
    required this.onTap,
    required this.onReset,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = AppThemeTokens.of(context);

    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            t('DZIKIR', 'DHIKR'),
            style: tokens.headingStyle(
              color: tokens.isSakura ? tokens.accent : tokens.textPrimary,
              fontSize: tokens.isSakura ? 18 : 14,
              letterSpacing: 6,
              fontWeight: tokens.isSakura ? FontWeight.w500 : FontWeight.w300,
            ),
          ),

          const SizedBox(height: 48),

          // Counter
          Stack(
            alignment: Alignment.center,
            children: [
              // Progress Ring (cycles every 33)
              SizedBox(
                width: 180,
                height: 180,
                child: CircularProgressIndicator(
                  value: (count % target) / target,
                  strokeWidth: tokens.isSakura ? 3 : 2,
                  backgroundColor: tokens.border,
                  valueColor: AlwaysStoppedAnimation<Color>(tokens.accent),
                ),
              ),

              // Count Text
              Column(
                children: [
                  Text(
                    count.toString(),
                    style: tokens.displayTimeStyle(
                      color: tokens.textPrimary,
                      fontSize: 72,
                      fontWeight: FontWeight.w100,
                    ),
                  )
                      .animate(key: ValueKey(count))
                      .scaleXY(
                        begin: 1.2,
                        end: 1.0,
                        duration: 150.ms,
                        curve: Curves.easeOut,
                      ),
                  Text(
                    'Set ${(count / target).floor() + 1} • ${count % target == 0 && count > 0 ? target : count % target}/$target',
                    style: tokens.bodyStyle(
                      color: tokens.textMuted,
                      fontSize: 14,
                    ),
                  ),
                ],
              ),
            ],
          ),

          const SizedBox(height: 48),

          Text(
            t('Pencet di mana aja buat hitung', 'Tap anywhere to count'),
            style: tokens.bodyStyle(
              color: tokens.textMuted,
              fontSize: 12,
              letterSpacing: 1,
            ),
          ),

          const SizedBox(height: 24),

          // Reset Button
          TextButton(
            onPressed: onReset,
            child: Text(
              'RESET',
              style: tokens.headingStyle(
                color: tokens.textMuted,
                fontSize: 12,
                letterSpacing: 4,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
