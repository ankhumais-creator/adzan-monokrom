import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:adzan_monokrom/features/settings/notification_settings_section.dart';

void main() {
  const channel = MethodChannel('com.example.adzan_monokrom/adzan_control');

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, null);
  });

  group('NotificationSettingsSection', () {
    testWidgets('shows warning cards when permissions are missing and invokes channel on tap',
        (WidgetTester tester) async {
      final calls = <String>[];
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, (MethodCall call) async {
        calls.add(call.method);
        switch (call.method) {
          case 'isIgnoringBatteryOptimizations':
            return false;
          case 'canScheduleExactAlarms':
            return false;
          case 'requestIgnoreBatteryOptimization':
          case 'openExactAlarmSettings':
            return true;
          default:
            return null;
        }
      });

      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              child: NotificationSettingsSection(),
            ),
          ),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 600));

      expect(find.text('Penghemat Baterai'), findsOneWidget);
      expect(find.text('Alarm Tepat Waktu'), findsOneWidget);

      await tester.tap(find.text('Penghemat Baterai'));
      await tester.pump(const Duration(seconds: 2));
      expect(calls, contains('requestIgnoreBatteryOptimization'));

      await tester.tap(find.text('Alarm Tepat Waktu'));
      await tester.pump(const Duration(seconds: 2));
      expect(calls, contains('openExactAlarmSettings'));
    });

    testWidgets('shows optimal status card when all permissions are granted',
        (WidgetTester tester) async {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, (MethodCall call) async {
        switch (call.method) {
          case 'isIgnoringBatteryOptimizations':
            return true;
          case 'canScheduleExactAlarms':
            return true;
          default:
            return null;
        }
      });

      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: NotificationSettingsSection(),
          ),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 600));

      expect(
        find.text('Notifikasi sudah dikonfigurasi dengan optimal'),
        findsOneWidget,
      );
    });
  });
}
