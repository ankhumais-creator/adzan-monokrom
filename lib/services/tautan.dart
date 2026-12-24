import 'package:url_launcher/url_launcher.dart';

const String alamatDukung = 'https://kodokapp.com/dukung';
const String alamatProyek = 'https://kodokapp.com/adzan';

String alamatSaran(String versi) => 'https://kodokapp.com/saran?app=adzan&v=$versi';

/// Membuka tautan di browser luar. Tidak crash kalau tidak ada browser.
Future<void> bukaTautan(String alamat) async {
  try {
    await launchUrl(Uri.parse(alamat), mode: LaunchMode.externalApplication);
  } catch (_) {
    // Tidak ada browser: diam.
  }
}
