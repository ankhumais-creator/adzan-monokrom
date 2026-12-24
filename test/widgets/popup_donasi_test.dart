import 'package:adzan_monokrom/widgets/popup_donasi.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  const judul = 'Aplikasi ini gratis';
  late PopupDonasi popup;
  late BuildContext layar;
  var berhenti = 0;

  Future<void> buka(WidgetTester tester) async {
    popup = PopupDonasi();
    await tester.pumpWidget(
      MaterialApp(
        key: UniqueKey(),
        home: Builder(
          builder: (context) {
            layar = context;
            return Scaffold(
              body: TextButton(onPressed: () => berhenti++, child: const Text('HENTIKAN')),
            );
          },
        ),
      ),
    );
  }

  Future<void> perbarui(WidgetTester tester, bool boleh) async {
    popup.perbarui(layar, boleh: boleh);
    await tester.pumpAndSettle();
  }

  setUp(() => SharedPreferences.setMockInitialValues({}));

  testWidgets('muncul sekali; Nanti aja tidak menandai, muncul lagi saat dibuka ulang', (tester) async {
    await buka(tester);
    await perbarui(tester, true);
    expect(find.text(judul), findsOneWidget);
    await tester.tap(find.text('Nanti aja'));
    await tester.pumpAndSettle();
    await perbarui(tester, false);
    await perbarui(tester, true);
    expect(find.text(judul), findsNothing);

    await buka(tester);
    await perbarui(tester, true);
    expect(find.text(judul), findsOneWidget);
  });

  testWidgets('Aku sudah donasi: tersimpan, tidak muncul lagi', (tester) async {
    await buka(tester);
    await perbarui(tester, true);
    await tester.tap(find.text('Aku sudah donasi'));
    await tester.pumpAndSettle();
    expect((await SharedPreferences.getInstance()).getString('sudah_donasi'), '1');

    await buka(tester);
    await perbarui(tester, true);
    expect(find.text(judul), findsNothing);
  });

  testWidgets('adzan berbunyi: popup ditutup, tombol berhenti bisa ditekan, lalu muncul lagi', (tester) async {
    berhenti = 0;
    await buka(tester);
    await perbarui(tester, false);
    expect(find.text(judul), findsNothing);

    await perbarui(tester, true);
    await perbarui(tester, false);
    expect(find.text(judul), findsNothing);
    await tester.tap(find.text('HENTIKAN'));
    expect(berhenti, 1);

    await perbarui(tester, true);
    expect(find.text(judul), findsOneWidget);
  });

  testWidgets('ketuk di luar dan Escape sama dengan Nanti aja; muat di layar kecil', (tester) async {
    tester.view.physicalSize = const Size(320, 480);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    for (final tutup in [
      () => tester.tapAt(const Offset(4, 4)),
      () => tester.sendKeyEvent(LogicalKeyboardKey.escape),
    ]) {
      await buka(tester);
      await perbarui(tester, true);
      expect(tester.takeException(), isNull);
      await tutup();
      await tester.pumpAndSettle();
      expect(find.text(judul), findsNothing);
      expect((await SharedPreferences.getInstance()).getString('sudah_donasi'), isNull);
    }
  });
}
