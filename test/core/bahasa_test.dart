import 'package:adzan_monokrom/features/compass/qibla_compass_view.dart';
import 'package:adzan_monokrom/models/app_settings.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('metode bawaan menurut negara', () {
    String metode(String negara, {bool inggris = true}) =>
        AppSettings.metodeUntukNegara(negara, bahasaInggris: inggris);

    const harapan = {
      'singapore': ['ID', 'MY', 'SG', 'BN'],
      'north_america': ['US', 'CA'],
      'egyptian': ['EG', 'SD', 'SY', 'LB', 'IQ', 'LY'],
      'karachi': ['PK', 'IN', 'BD', 'AF', 'NP', 'LK'],
      'umm_al_qura': ['SA', 'YE'],
      'dubai': ['AE', 'BH'],
      'qatar': ['QA'],
      'kuwait': ['KW'],
      'turkey': ['TR'],
      'tehran': ['IR'],
      'muslim_world_league': ['GB', 'FR', 'AU'],
    };
    for (final entri in harapan.entries) {
      for (final negara in entri.value) {
        expect(metode(negara), entri.key, reason: negara);
        expect(metode(negara, inggris: false), entri.key, reason: negara);
      }
    }

    for (final kosong in ['', '001']) {
      expect(metode(kosong, inggris: false), 'singapore');
      expect(metode(kosong), 'muslim_world_league');
    }
  });

  test('heading sejati = heading magnetik + deklinasi, tetap 0-360', () {
    expect(headingSejati(100, 12.5), closeTo(112.5, 1e-9));
    expect(headingSejati(355, 12), closeTo(7, 1e-9));
    expect(headingSejati(5, -13), closeTo(352, 1e-9));
    expect(headingSejati(-90, 0), closeTo(270, 1e-9));
  });
}
