import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:adzan_monokrom/core/theme/app_theme.dart';
import 'package:adzan_monokrom/features/settings/settings_page.dart';
import 'package:adzan_monokrom/models/app_settings.dart';
import 'package:adzan_monokrom/widgets/sakura_islamic_backdrop.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const channel = MethodChannel('com.example.adzan_monokrom/adzan_control');
  late List<MethodCall> methodCalls;

  setUp(() {
    methodCalls = [];
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (MethodCall call) async {
      methodCalls.add(call);
      switch (call.method) {
        case 'isIgnoringBatteryOptimizations':
        case 'canScheduleExactAlarms':
        case 'testAdzan':
        case 'stopAdzanService':
          return true;
        default:
          return null;
      }
    });
  });

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, null);
  });

  group('SakuraPetalBackground & SakuraIslamicOrnament', () {
    testWidgets('renders sakura petals in RepaintBoundary and animates cleanly in Daylight & Yozakura',
        (WidgetTester tester) async {
      for (final phase in [PrayerPhase.daylight, PrayerPhase.night]) {
        final theme = AppThemes.buildTheme(
          themeId: AppThemeIds.sakuraIslamic,
          phase: phase,
        );

        await tester.pumpWidget(
          MaterialApp(
            theme: theme,
            home: const Scaffold(
              body: SakuraPetalBackground(),
            ),
          ),
        );

        await tester.pump(const Duration(milliseconds: 250));

        expect(find.byType(SakuraPetalBackground), findsOneWidget);
        expect(find.byType(RepaintBoundary), findsWidgets);
        expect(find.byType(CustomPaint), findsWidgets);
      }

      // Dispose cleanly
      await tester.pumpWidget(const MaterialApp(home: SizedBox()));
      expect(find.byType(SakuraPetalBackground), findsNothing);
    });

    testWidgets('renders SakuraIslamicOrnament cleanly', (WidgetTester tester) async {
      final controller = AnimationController(
        vsync: const TestVSync(),
        duration: const Duration(seconds: 2),
        value: 0.5,
      );
      addTearDown(controller.dispose);

      await tester.pumpWidget(
        MaterialApp(
          theme: AppThemes.buildTheme(
            themeId: AppThemeIds.sakuraIslamic,
            phase: PrayerPhase.maghrib,
          ),
          home: Scaffold(
            body: SakuraIslamicOrnament(breathingAnimation: controller),
          ),
        ),
      );

      await tester.pump(const Duration(milliseconds: 100));
      expect(find.byType(SakuraIslamicOrnament), findsOneWidget);
    });
  });

  group('SettingsPage Theme Selector', () {
    testWidgets('displays both themes and updates live preview when Sakura Islami is tapped',
        (WidgetTester tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppThemes.buildTheme(
            themeId: AppThemeIds.monochrome,
            phase: PrayerPhase.night,
          ),
          home: SettingsPage(
            settings: AppSettings(),
            currentPhase: PrayerPhase.night,
          ),
        ),
      );

      await tester.pump();
      await tester.pump(const Duration(milliseconds: 600));

      expect(find.text('TEMA TAMPILAN'), findsOneWidget);
      expect(find.text('Monokrom Obsidian'), findsOneWidget);
      expect(find.text('Sakura Islami (Adaptive)'), findsOneWidget);

      await tester.tap(find.text('Sakura Islami (Adaptive)'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));

      expect(find.text('Yozakura • Malam'), findsOneWidget);
      expect(find.text('PREVIEW 4 FASE ADAPTIF'), findsOneWidget);
      expect(find.text('Auto'), findsOneWidget);
      expect(find.text('Fajar'), findsOneWidget);
      expect(find.text('Siang'), findsOneWidget);
      expect(find.text('Senja'), findsOneWidget);
      expect(find.text('Malam'), findsOneWidget);

      // Switch live preview phase to Siang (Haru daylight light mode)
      await tester.tap(find.text('Siang'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 450));
      expect(find.text('Haru • Siang'), findsOneWidget);
      expect(find.text('HARU • SIANG'), findsOneWidget);

      // Switch live preview phase to Senja (Yūyake)
      await tester.tap(find.text('Senja'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 450));
      expect(find.text('Yūyake • Senja'), findsOneWidget);
    });

    testWidgets('triggers and stops native Test Adzan from SettingsPage',
        (WidgetTester tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppThemes.buildTheme(
            themeId: AppThemeIds.monochrome,
            phase: PrayerPhase.night,
          ),
          home: SettingsPage(
            settings: AppSettings(adzanVolume: 80, vibrationEnabled: true),
            currentPhase: PrayerPhase.night,
          ),
        ),
      );

      await tester.pump();
      await tester.pump(const Duration(milliseconds: 600));

      final testButton = find.text('TES ADZAN & NOTIFIKASI');
      await tester.scrollUntilVisible(
        testButton,
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pump(const Duration(milliseconds: 200));
      expect(testButton, findsOneWidget);

      // Start test adzan
      await tester.tap(testButton);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      expect(methodCalls.where((c) => c.method == 'testAdzan'), hasLength(1));
      expect(find.text('HENTIKAN TES ADZAN'), findsOneWidget);

      // Stop test adzan
      await tester.tap(find.text('HENTIKAN TES ADZAN'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      expect(methodCalls.where((c) => c.method == 'stopAdzanService'), hasLength(1));
      expect(find.text('TES ADZAN & NOTIFIKASI'), findsOneWidget);
    });
  });
}
