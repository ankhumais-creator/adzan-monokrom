import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

/// Harus sama dengan `version` di pubspec.yaml (dijaga oleh tes).
const String versiAplikasi = '1.1.0';

const String _alamatVersi = 'https://kodokapp.com/downloads/versi.json';

/// Perbandingan per angka: 1.0.10 lebih baru dari 1.0.9. Isi tidak valid = false.
bool lebihBaru(String calon, String acuan) {
  final a = _angka(calon), b = _angka(acuan);
  if (a == null || b == null) return false;
  for (var i = 0; i < a.length || i < b.length; i++) {
    final x = i < a.length ? a[i] : 0;
    final y = i < b.length ? b[i] : 0;
    if (x != y) return x > y;
  }
  return false;
}

List<int>? _angka(String versi) {
  if (!RegExp(r'^\d{1,6}(\.\d{1,6})*$').hasMatch(versi)) return null;
  return versi.split('.').map(int.parse).toList();
}

/// Versi baru yang perlu dikabarkan, atau null. Internet dicek paling banyak sekali per hari;
/// semua kegagalan diam.
Future<String?> cekVersiBaru({http.Client? klien, DateTime? sekarang}) async {
  try {
    final simpanan = await SharedPreferences.getInstance();
    final hariIni = (sekarang ?? DateTime.now()).toIso8601String().substring(0, 10);

    if (simpanan.getString('kabar_versi_cek') != hariIni) {
      await simpanan.setString('kabar_versi_cek', hariIni);
      try {
        final uri = Uri.parse(_alamatVersi);
        final jawab = await (klien == null ? http.get(uri) : klien.get(uri))
            .timeout(const Duration(seconds: 8));
        if (jawab.statusCode == 200) {
          final versi = (jsonDecode(jawab.body) as Map)['adzan'];
          if (versi is String) await simpanan.setString('kabar_versi_terbaru', versi);
        }
      } catch (_) {
        // Tanpa internet atau isi tidak valid: pakai hasil sebelumnya.
      }
    }

    final terbaru = simpanan.getString('kabar_versi_terbaru');
    if (terbaru == null || !lebihBaru(terbaru, versiAplikasi)) return null;
    final ditutup = simpanan.getString('kabar_versi_ditutup');
    if (ditutup != null && !lebihBaru(terbaru, ditutup)) return null;
    return terbaru;
  } catch (_) {
    return null;
  }
}

Future<void> tutupKabarVersi(String versi) async {
  try {
    final simpanan = await SharedPreferences.getInstance();
    await simpanan.setString('kabar_versi_ditutup', versi);
  } catch (_) {
    // Penyimpanan gagal: baris hanya hilang untuk pembukaan ini.
  }
}
