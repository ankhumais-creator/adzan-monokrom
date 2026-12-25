import 'package:flutter/material.dart';

import '../core/bahasa.dart';
import '../core/theme/app_theme.dart';
import '../services/tautan.dart';

/// Satu baris kecil "Ada versi baru" di layar utama.
class BarisKabarVersi extends StatelessWidget {
  final String versi;
  final VoidCallback onTutup;

  const BarisKabarVersi({super.key, required this.versi, required this.onTutup});

  @override
  Widget build(BuildContext context) {
    final tokens = AppThemeTokens.of(context);

    return Container(
      margin: const EdgeInsets.fromLTRB(20, 0, 20, 8),
      padding: const EdgeInsets.only(left: 14),
      decoration: BoxDecoration(
        color: tokens.surface.withAlpha(tokens.isDark ? 150 : 210),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: tokens.border),
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              t('Ada versi baru: $versi', 'Version $versi is out'),
              style: tokens.bodyStyle(color: tokens.textSecondary, fontSize: 12.5),
              overflow: TextOverflow.ellipsis,
            ),
          ),
          TextButton(
            onPressed: () => bukaTautan(alamatProyek),
            child: Text(
              t('Unduh', 'Download'),
              style: tokens.bodyStyle(color: tokens.accent, fontSize: 13, fontWeight: FontWeight.w600),
            ),
          ),
          IconButton(
            tooltip: t('Tutup', 'Close'),
            onPressed: onTutup,
            icon: Icon(Icons.close_rounded, size: 18, color: tokens.textMuted),
          ),
        ],
      ),
    );
  }
}
