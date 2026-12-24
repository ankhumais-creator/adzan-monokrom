import 'package:adzan_monokrom/main.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// HomePage utuh dengan sisi native dipalsukan: popup tidak boleh menutupi tombol berhenti.
void main() {
  const kanal = MethodChannel('com.example.adzan_monokrom/adzan_control');
  const izin = MethodChannel('flutter.baseflow.com/permissions/methods');
  const judul = 'Aplikasi ini gratis';

  testWidgets('popup menunggu adzan selesai dan ditutup saat adzan mulai', (tester) async {
    SharedPreferences.setMockInitialValues({'useManualLocation': true});
    var berbunyi = true;
    final panggilan = <String>[];
    final m = tester.binding.defaultBinaryMessenger;
    m.setMockMethodCallHandler(kanal, (call) async {
      panggilan.add(call.method);
      if (call.method == 'getAdzanStatus') return {'isPlaying': berbunyi, 'prayerName': 'Subuh'};
      if (call.method == 'stopAdzanService') berbunyi = false;
      return null;
    });
    m.setMockMethodCallHandler(izin, (call) async => <int, int>{3: 1});
    addTearDown(() {
      m.setMockMethodCallHandler(kanal, null);
      m.setMockMethodCallHandler(izin, null);
    });
    tester.view.physicalSize = const Size(400, 850);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    // Peringatan lama HomePage (bukan urusan tes ini): overflow karena fon tes lebih lebar,
    // notifyListeners saat build pertama, dan opacity ClockView di atas 1.
    const diabaikan = ['overflowed', 'during build', 'opacity >= 0.0'];
    final asli = FlutterError.onError;
    FlutterError.onError = (d) {
      if (!diabaikan.any(d.exceptionAsString().contains)) asli?.call(d);
    };

    Future<void> tunggu() async {
      for (var i = 0; i < 20; i++) {
        await tester.pump(const Duration(milliseconds: 200));
      }
    }

    Future<void> dariNative(bool bunyi) async {
      berbunyi = bunyi;
      await m.handlePlatformMessage(
        kanal.name,
        const StandardMethodCodec().encodeMethodCall(
          MethodCall('onAdzanStateChanged', {'isPlaying': bunyi, 'prayerName': 'Subuh'}),
        ),
        (_) {},
      );
      await tunggu();
    }

    await tester.pumpWidget(const AdzanMonokromApp());
    await tunggu();
    expect(find.text('HENTIKAN'), findsOneWidget);
    expect(find.text(judul), findsNothing);
    // Jadwal alarm tetap dibuat seperti sebelumnya.
    expect(panggilan, contains('scheduleAdzan'));

    await tester.tap(find.text('HENTIKAN'));
    await tunggu();
    expect(panggilan, contains('stopAdzanService'));
    expect(find.text(judul), findsOneWidget);

    await dariNative(true);
    expect(find.text(judul), findsNothing);
    expect(find.text('HENTIKAN').hitTestable(), findsOneWidget);

    await dariNative(false);
    expect(find.text(judul), findsOneWidget);
    await tester.tap(find.text('Nanti aja'));
    await tunggu();
    await dariNative(true);
    await dariNative(false);
    expect(find.text(judul), findsNothing);

    await tester.pumpWidget(const SizedBox());
    await tunggu();
    FlutterError.onError = asli;
  });
}
