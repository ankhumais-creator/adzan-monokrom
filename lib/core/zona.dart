import 'package:adhan/adhan.dart';
import 'package:lat_lng_to_timezone/lat_lng_to_timezone.dart';
import 'package:timezone/data/latest_all.dart' as data_zona;
import 'package:timezone/timezone.dart' as tz;

import '../models/app_settings.dart';

/// Jadwal ikut jam kota yang dipilih. zona null = ikut zona HP (lokasi dari GPS).

bool _siap = false;

/// Zona waktu menurut koordinat. null kalau tidak diketahui.
tz.Location? zonaDari(double lat, double lng) {
  try {
    final id = latLngToTimezoneString(lat, lng);
    if (id == 'unknown' || id == 'Etc/UTC') return null;
    // Harus latest_all: latest dan latest_10y kekurangan beberapa id.
    if (!_siap) {
      data_zona.initializeTimeZones();
      _siap = true;
    }
    return tz.getLocation(id);
  } catch (_) {
    return null;
  }
}

/// [saat] menurut jam dinding di [zona].
DateTime jamDi(tz.Location? zona, DateTime saat) =>
    zona == null ? saat.toLocal() : tz.TZDateTime.from(saat, zona);

/// true kalau pada [saat] itu jam di [zona] beda dari jam HP.
bool bedaJam(tz.Location? zona, DateTime saat) =>
    zona != null && jamDi(zona, saat).timeZoneOffset != saat.toLocal().timeZoneOffset;

/// Jadwal untuk tanggal di kota itu. Waktunya tetap saat sebenarnya.
PrayerTimes jadwalPada({
  required double lat,
  required double lng,
  required AppSettings settings,
  required DateTime sekarang,
  tz.Location? zona,
  int tambahHari = 0,
}) {
  final hari = jamDi(zona, sekarang);
  return PrayerTimes(
    Coordinates(lat, lng),
    DateComponents.from(DateTime(hari.year, hari.month, hari.day + tambahHari)),
    settings.getCalculationParams(),
  );
}
