import 'dart:io';

import 'package:adzan_monokrom/services/kabar_versi.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  MockClient jawab(String isi, [int status = 200]) => MockClient((_) async => http.Response(isi, status));

  test('perbandingan versi per angka', () {
    expect(lebihBaru('1.0.10', '1.0.9'), isTrue);
    expect(lebihBaru('1.1', '1.0.9'), isTrue);
    expect(lebihBaru('1.0.2', '1.0.2'), isFalse);
    expect(lebihBaru('1.0', '1.0.0'), isFalse);
    expect(lebihBaru('1.0.1', '1.0.2'), isFalse);
    expect(lebihBaru('2.0.0-beta', '1.0.0'), isFalse);
    expect(lebihBaru('', '1.0.0'), isFalse);
  });

  test('versi aplikasi sama dengan pubspec', () {
    expect(File('pubspec.yaml').readAsStringSync(), contains('version: $versiAplikasi+'));
  });

  test('isi tidak valid, kunci tidak ada, atau tanpa internet: diam', () async {
    for (final klien in [
      jawab('bukan json'),
      jawab('[1]'),
      jawab('{"kakas":"9.0.0"}'),
      jawab('{"adzan":9}'),
      jawab('{"adzan":"9.0.0"}', 500),
      MockClient((_) async => throw const SocketException('putus')),
    ]) {
      SharedPreferences.setMockInitialValues({});
      expect(await cekVersiBaru(klien: klien), isNull);
    }
  });

  test('dicek sekali sehari, ditutup sampai ada versi lebih baru', () async {
    var panggilan = 0;
    var versi = '9.0.0';
    final klien = MockClient((_) async {
      panggilan++;
      return http.Response('{"adzan":"$versi"}', 200);
    });
    final hari1 = DateTime(2026, 12, 24);

    expect(await cekVersiBaru(klien: klien, sekarang: hari1), '9.0.0');
    expect(await cekVersiBaru(klien: klien, sekarang: hari1), '9.0.0');
    expect(panggilan, 1);

    await tutupKabarVersi('9.0.0');
    expect(await cekVersiBaru(klien: klien, sekarang: DateTime(2026, 12, 25)), isNull);
    versi = '9.0.1';
    expect(await cekVersiBaru(klien: klien, sekarang: DateTime(2026, 12, 26)), '9.0.1');
    expect(panggilan, 3);
  });
}
