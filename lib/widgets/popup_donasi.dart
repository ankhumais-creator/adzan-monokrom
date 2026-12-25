import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../core/bahasa.dart';
import '../core/theme/app_theme.dart';
import '../services/tautan.dart';

const String kunciSudahDonasi = 'sudah_donasi';

/// Popup donasi: sekali tiap aplikasi dibuka, sampai pengguna menekan "Aku sudah donasi".
class PopupDonasi {
  bool _boleh = false;
  bool _selesai = false; // sudah ditanggapi pada pembukaan ini
  bool _membaca = false;
  DialogRoute<void>? _rute;

  /// Panggil setiap keadaan layar berubah. [boleh] = false menutup popup yang sedang tampil
  /// (supaya tombol berhenti adzan terlihat); popup muncul lagi begitu boleh.
  Future<void> perbarui(BuildContext context, {required bool boleh}) async {
    // Donasi cuma lewat QRIS: di versi Inggris popup nggak pernah muncul.
    _boleh = boleh && !inggris;
    if (!_boleh) {
      _tutup();
      return;
    }
    if (_selesai || _membaca || _rute != null) return;

    _membaca = true;
    var sudah = false;
    try {
      final simpanan = await SharedPreferences.getInstance();
      sudah = simpanan.getString(kunciSudahDonasi) == '1';
    } catch (_) {
      // Penyimpanan tidak terbaca: anggap belum berdonasi.
    }
    _membaca = false;

    if (sudah) {
      _selesai = true;
      return;
    }
    // Keadaan bisa berubah selama membaca; layar lain (mis. Pengaturan) juga didahulukan.
    if (!context.mounted || !_boleh || _rute != null) return;
    if (ModalRoute.of(context)?.isCurrent == false) return;

    final rute = DialogRoute<void>(context: context, builder: (_) => const _IsiPopup());
    _rute = rute;
    Navigator.of(context).push(rute).then((_) {
      // Kalau bukan kita yang menutup, berarti pengguna sudah menanggapi.
      if (identical(_rute, rute)) {
        _rute = null;
        _selesai = true;
      }
    });
  }

  void _tutup() {
    final rute = _rute;
    _rute = null;
    if (rute != null && rute.isActive) rute.navigator?.removeRoute(rute);
  }
}

class _IsiPopup extends StatelessWidget {
  const _IsiPopup();

  Future<void> _tandai(BuildContext context) async {
    Navigator.of(context).pop();
    try {
      final simpanan = await SharedPreferences.getInstance();
      await simpanan.setString(kunciSudahDonasi, '1');
    } catch (_) {
      // Gagal menyimpan: popup muncul lagi lain kali.
    }
  }

  @override
  Widget build(BuildContext context) {
    final tokens = AppThemeTokens.of(context);
    final bentuk = RoundedRectangleBorder(borderRadius: BorderRadius.circular(12));
    const ukuran = Size.fromHeight(48);
    TextStyle gaya(Color warna) => tokens.bodyStyle(color: warna, fontSize: 14, fontWeight: FontWeight.w600);

    return Dialog(
      backgroundColor: tokens.isDark ? Color.alphaBlend(tokens.surface, Colors.black) : Colors.white,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: BorderSide(color: tokens.borderStrong),
      ),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 360),
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(22),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Aplikasi ini gratis',
                textAlign: TextAlign.center,
                style: tokens.headingStyle(
                  color: tokens.textPrimary,
                  fontSize: 18,
                  letterSpacing: 0.5,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 10),
              Text(
                'Kalau kepake, boleh dukung pakai donasi. Jumlahnya bebas.',
                textAlign: TextAlign.center,
                style: tokens.bodyStyle(color: tokens.textSecondary, fontSize: 14, height: 1.5),
              ),
              const SizedBox(height: 20),
              FilledButton(
                autofocus: true,
                onPressed: () {
                  Navigator.of(context).pop();
                  bukaTautan(alamatDukung);
                },
                style: FilledButton.styleFrom(
                  backgroundColor: tokens.accent,
                  foregroundColor: tokens.isDark ? Colors.black : Colors.white,
                  minimumSize: ukuran,
                  shape: bentuk,
                ),
                child: Text('Donasi lewat QRIS', style: gaya(tokens.isDark ? Colors.black : Colors.white)),
              ),
              const SizedBox(height: 10),
              OutlinedButton(
                onPressed: () => Navigator.of(context).pop(),
                style: OutlinedButton.styleFrom(
                  side: BorderSide(color: tokens.borderStrong),
                  minimumSize: ukuran,
                  shape: bentuk,
                ),
                child: Text('Nanti aja', style: gaya(tokens.textPrimary)),
              ),
              const SizedBox(height: 6),
              TextButton(
                onPressed: () => _tandai(context),
                style: TextButton.styleFrom(minimumSize: ukuran, shape: bentuk),
                child: Text(
                  'Aku sudah donasi',
                  style: tokens.bodyStyle(color: tokens.textSecondary, fontSize: 13),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
