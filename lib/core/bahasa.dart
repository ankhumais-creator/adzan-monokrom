import 'package:flutter/foundation.dart';

import '../services/adzan_channel.dart';

/// Bahasa yang sedang dipakai. Yang menentukan sisi Kotlin (Bahasa.kt), karena notifikasi adzan
/// muncul saat aplikasinya tertutup. Tanpa channel (tes, web): Indonesia.
bool inggris = false;

/// auto, id, atau en.
String pilihanBahasa = 'auto';

/// Kunci di atas MaterialApp: nilainya berubah berarti seluruh pohon widget dibangun ulang.
final ValueNotifier<bool> bahasaPohon = ValueNotifier(false);

/// Teks dua bahasa: t('Simpan', 'Save'). Dipanggil saat dipakai, jangan disimpan di const atau static final.
String t(String id, String en) => inggris ? en : id;

/// Locale untuk intl.
String get lokal => inggris ? 'en_US' : 'id_ID';

/// Label nama sholat. [kunci] tetap: dipakai sebagai kunci antara Dart dan Kotlin.
String namaSholat(String kunci) => switch (kunci) {
      'Subuh' => t('Subuh', 'Fajr'),
      'Terbit' => t('Terbit', 'Sunrise'),
      'Dzuhur' => t('Dzuhur', 'Dhuhr'),
      'Ashar' => t('Ashar', 'Asr'),
      'Isya' => t('Isya', 'Isha'),
      'Sholat' => t('Sholat', 'Prayer'),
      'Tes Adzan' => t('Tes Adzan', 'Test adhan'),
      _ => kunci,
    };

Future<void> muatBahasa() async {
  _pakai(await AdzanChannel.bahasa());
  bahasaPohon.value = inggris;
}

/// Simpan pilihan baru. Pohon widget baru dibangun ulang saat [bahasaPohon] diisi.
Future<void> gantiBahasa(String pilihan) async => _pakai(await AdzanChannel.setBahasa(pilihan));

void _pakai(Map<dynamic, dynamic>? jawab) {
  if (jawab == null) return;
  inggris = jawab['kode'] == 'en';
  pilihanBahasa = jawab['pilihan']?.toString() ?? 'auto';
}
