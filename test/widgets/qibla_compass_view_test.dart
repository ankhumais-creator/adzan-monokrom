import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_compass/flutter_compass.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:adzan_monokrom/features/compass/qibla_compass_view.dart';
import '../helpers/mock_services.dart';

void main() {
  group('computeQiblaAngularDelta', () {
    test('returns shortest signed delta across 0°/360° boundary', () {
      expect(computeQiblaAngularDelta(10, 350), closeTo(20, 0.001));
      expect(computeQiblaAngularDelta(350, 10), closeTo(-20, 0.001));
      expect(computeQiblaAngularDelta(295.1, 295.1), closeTo(0, 0.001));
      expect(computeQiblaAngularDelta(295, 290), closeTo(5, 0.001));
      expect(computeQiblaAngularDelta(295, 300), closeTo(-5, 0.001));
    });
  });

  group('isCompassCalibrationNeeded', () {
    test('does not flag before first event arrives', () {
      expect(
        isCompassCalibrationNeeded(hasReceivedEvent: false, accuracy: null),
        isFalse,
      );
      expect(
        isCompassCalibrationNeeded(hasReceivedEvent: false, accuracy: 45),
        isFalse,
      );
    });

    test('flags low (>= 45°) or unreliable (null) accuracy after event arrives', () {
      expect(isCompassCalibrationNeeded(hasReceivedEvent: true, accuracy: 15), isFalse);
      expect(isCompassCalibrationNeeded(hasReceivedEvent: true, accuracy: 30), isFalse);
      expect(isCompassCalibrationNeeded(hasReceivedEvent: true, accuracy: 45), isTrue);
      expect(isCompassCalibrationNeeded(hasReceivedEvent: true, accuracy: null), isTrue);
    });
  });

  group('QiblaCompassView', () {
    testWidgets('recalculates qibla bearing when currentPosition updates',
        (WidgetTester tester) async {
      final jakartaPos = createMockPosition(
        latitude: -6.2088,
        longitude: 106.8456,
      );
      final tokyoPos = createMockPosition(
        latitude: 35.6762,
        longitude: 139.6503,
      );

      // Start with null position (bearing = 0.0°)
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: QiblaCompassView(currentPosition: null),
          ),
        ),
      );
      await tester.pump();
      expect(find.text('0.0°'), findsOneWidget);

      // Update to Jakarta (~295.1°)
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: QiblaCompassView(currentPosition: jakartaPos),
          ),
        ),
      );
      await tester.pump();
      expect(find.text('0.0°'), findsNothing);
      expect(find.textContaining('295.'), findsOneWidget);

      // Update to Tokyo (~293.0°)
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: QiblaCompassView(currentPosition: tokyoPos),
          ),
        ),
      );
      await tester.pump();
      expect(find.textContaining('293.'), findsOneWidget);
    });

    testWidgets('shows directional cues and locks/unlocks Qibla with hysteresis',
        (WidgetTester tester) async {
      final jakartaPos = createMockPosition(
        latitude: -6.2088,
        longitude: 106.8456,
      );
      final controller = StreamController<CompassEvent>.broadcast();
      addTearDown(controller.close);

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: QiblaCompassView(
              currentPosition: jakartaPos,
              vibrationEnabled: false,
              compassStream: controller.stream,
            ),
          ),
        ),
      );
      await tester.pump();

      // Jakarta Qibla is ~295.1°. Heading 280° -> turn right ~15°.
      controller.add(CompassEvent.fromList([280.0, 280.0, 15.0]));
      await tester.pumpAndSettle();
      expect(find.text('Putar ke kanan 15°'), findsOneWidget);
      expect(find.text('ARAH KIBLAT TEPAT'), findsNothing);
      expect(find.text('Heading: 280° • Akurasi: Tinggi'), findsOneWidget);

      // Heading 310° -> turn left ~15°.
      controller.add(CompassEvent.fromList([310.0, 310.0, 30.0]));
      await tester.pumpAndSettle();
      expect(find.text('Putar ke kiri 15°'), findsOneWidget);
      expect(find.text('Heading: 310° • Akurasi: Sedang'), findsOneWidget);

      // Within <= 3° (heading 294°) -> enters Qibla Lock.
      controller.add(CompassEvent.fromList([294.0, 294.0, 15.0]));
      await tester.pumpAndSettle();
      expect(find.text('ARAH KIBLAT TEPAT'), findsOneWidget);

      // Slight drift to 291° (~4.1° off) -> stays locked due to 5° hysteresis.
      controller.add(CompassEvent.fromList([291.0, 291.0, 15.0]));
      await tester.pumpAndSettle();
      expect(find.text('ARAH KIBLAT TEPAT'), findsOneWidget);

      // Drift past 5° (heading 288°, ~7.1° off) -> unlocks.
      controller.add(CompassEvent.fromList([288.0, 288.0, 15.0]));
      await tester.pumpAndSettle();
      expect(find.text('ARAH KIBLAT TEPAT'), findsNothing);
      expect(find.text('Putar ke kanan 7°'), findsOneWidget);
    });

    testWidgets('shows calibration warning on low/unreliable accuracy and opens guide dialog',
        (WidgetTester tester) async {
      final jakartaPos = createMockPosition(
        latitude: -6.2088,
        longitude: 106.8456,
      );
      final controller = StreamController<CompassEvent>.broadcast();
      addTearDown(controller.close);

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: QiblaCompassView(
              currentPosition: jakartaPos,
              vibrationEnabled: false,
              compassStream: controller.stream,
            ),
          ),
        ),
      );
      await tester.pump();

      // Initially hidden before first event
      expect(find.text('Sensor perlu dikalibrasi • Pencet buat panduan'), findsNothing);

      // Low accuracy (45°) shows warning pill
      controller.add(CompassEvent.fromList([200.0, 200.0, 45.0]));
      await tester.pumpAndSettle();
      expect(find.text('Sensor perlu dikalibrasi • Pencet buat panduan'), findsOneWidget);
      expect(find.text('Heading: 200° • Akurasi: Rendah'), findsOneWidget);

      // Tap warning pill -> opens figure-8 calibration dialog
      await tester.tap(find.text('Sensor perlu dikalibrasi • Pencet buat panduan'));
      await tester.pumpAndSettle();
      expect(find.text('KALIBRASI KOMPAS'), findsOneWidget);
      expect(find.textContaining('membentuk angka 8'), findsOneWidget);

      // Dismiss dialog
      await tester.tap(find.text('OKE'));
      await tester.pumpAndSettle();
      expect(find.text('KALIBRASI KOMPAS'), findsNothing);

      // High accuracy (15°) hides warning pill again
      controller.add(CompassEvent.fromList([200.0, 200.0, 15.0]));
      await tester.pumpAndSettle();
      expect(find.text('Sensor perlu dikalibrasi • Pencet buat panduan'), findsNothing);
    });
  });
}
