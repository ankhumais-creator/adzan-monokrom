import 'package:adzan_monokrom/core/bahasa.dart';
import 'package:adzan_monokrom/core/zona.dart';
import 'package:adzan_monokrom/models/app_settings.dart';
import 'package:adzan_monokrom/providers/location_provider.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('zona menurut koordinat', () {
    const contoh = {
      'Asia/Jakarta': (-6.2088, 106.8456),
      'Asia/Makassar': (-5.1477, 119.4327),
      'Asia/Jayapura': (-2.5916, 140.6690),
      'Asia/Riyadh': (21.4225, 39.8262),
      'America/New_York': (40.7128, -74.0060),
      'Europe/London': (51.5074, -0.1278),
    };
    contoh.forEach((id, p) => expect(zonaDari(p.$1, p.$2)?.name, id));
  });

  test('semua kota populer punya zona', () {
    addTearDown(() => inggris = false);
    for (final bahasa in [false, true]) {
      inggris = bahasa;
      for (final kota in AppSettings.popularCities) {
        expect(zonaDari(kota['lat'] as double, kota['lng'] as double), isNotNull, reason: '${kota['name']}');
      }
    }
  });

  test('jadwal memakai tanggal di kota itu', () {
    final zona = zonaDari(40.7128, -74.0060);
    // 26 Desember 01:00 UTC = masih 25 Desember malam di New York.
    final jadwal = jadwalPada(
      lat: 40.7128,
      lng: -74.0060,
      settings: AppSettings(calculationMethod: 'north_america'),
      sekarang: DateTime.utc(2026, 12, 26, 1),
      zona: zona,
    );
    final dzuhur = jamDi(zona, jadwal.dhuhr);
    expect(dzuhur.day, 25);
    expect(dzuhur.hour * 60 + dzuhur.minute, inInclusiveRange(11 * 60 + 45, 12 * 60 + 15));
  });

  test('hari pergantian DST New York', () {
    final zona = zonaDari(40.7128, -74.0060);
    final jadwal = jadwalPada(
      lat: 40.7128,
      lng: -74.0060,
      settings: AppSettings(calculationMethod: 'north_america'),
      sekarang: DateTime.utc(2026, 3, 8, 15),
      zona: zona,
    );
    final dzuhur = jamDi(zona, jadwal.dhuhr);
    expect(dzuhur.timeZoneOffset, const Duration(hours: -4));
    expect(dzuhur.day, 8);
    expect(dzuhur.hour * 60 + dzuhur.minute, inInclusiveRange(13 * 60, 13 * 60 + 15));
  });

  test('London di bulan Juli memakai BST', () {
    final jam = jamDi(zonaDari(51.5074, -0.1278), DateTime.utc(2026, 7, 1, 12));
    expect(jam.hour, 13);
    expect(jam.timeZoneOffset, const Duration(hours: 1));
  });

  test('lokasi manual punya zona kota, lokasi GPS ikut zona HP', () async {
    const geo = MethodChannel('flutter.baseflow.com/geolocator');
    final m = TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    m.setMockMethodCallHandler(
      geo,
      (call) async => switch (call.method) {
        'isLocationServiceEnabled' => true,
        'checkPermission' => 2,
        'getCurrentPosition' => {'latitude': -6.2088, 'longitude': 106.8456},
        _ => null,
      },
    );
    addTearDown(() => m.setMockMethodCallHandler(geo, null));

    final lokasi = LocationProvider();
    lokasi.setManualLocation(latitude: 40.7128, longitude: -74.0060, locationName: 'New York');
    expect(lokasi.zona?.name, 'America/New_York');

    await lokasi.getCurrentLocation();
    expect(lokasi.errorMessage, isNull);
    expect(lokasi.zona, isNull);
  });
}
