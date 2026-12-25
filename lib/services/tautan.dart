import 'package:url_launcher/url_launcher.dart';

import '../core/bahasa.dart';

const String alamatDukung = 'https://kodokapp.com/dukung';
String get alamatProyek => t('https://kodokapp.com/adzan', 'https://kodokapp.com/en/adzan');

String alamatSaran(String versi) =>
    '${t('https://kodokapp.com/saran', 'https://kodokapp.com/en/feedback')}?app=adzan&v=$versi';

/// Membuka tautan di browser luar. Tidak crash kalau tidak ada browser.
Future<void> bukaTautan(String alamat) async {
  try {
    await launchUrl(Uri.parse(alamat), mode: LaunchMode.externalApplication);
  } catch (_) {
    // Tidak ada browser: diam.
  }
}
