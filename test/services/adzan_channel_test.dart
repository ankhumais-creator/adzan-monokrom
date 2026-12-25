import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:adzan_monokrom/core/services/battery_optimization_helper.dart';
import 'package:adzan_monokrom/models/app_settings.dart';
import 'package:adzan_monokrom/services/adzan_channel.dart';

/// Unit tests for the unified [AdzanChannel] and [BatteryOptimizationHelper]
/// MethodChannel contract (`com.example.adzan_monokrom/adzan_control`).
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const channel = MethodChannel('com.example.adzan_monokrom/adzan_control');

  group('AdzanChannel', () {
    late List<MethodCall> methodCalls;

    setUp(() {
      methodCalls = [];
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, (MethodCall call) async {
        methodCalls.add(call);
        switch (call.method) {
          case 'scheduleAdzan':
            return {
              'status': 'scheduled',
              'scheduledCount': 5,
              'nextPrayer': 'Dzuhur',
              'nextTriggerMs': 1781500000000,
              'canScheduleExact': true,
            };
          case 'cancelAdzan':
            return 'Cancelled';
          case 'stopAdzanService':
            return true;
          case 'getAdzanStatus':
            return {
              'isPlaying': true,
              'prayerName': 'Ashar',
            };
          case 'testAdzan':
            return true;
          case 'canScheduleExactAlarms':
            return true;
          case 'openExactAlarmSettings':
            return true;
          case 'isIgnoringBatteryOptimizations':
            return false;
          case 'requestIgnoreBatteryOptimization':
            return true;
          case 'openBatterySettings':
            return true;
          case 'openAppSettings':
            return true;
          default:
            throw MissingPluginException();
        }
      });
    });

    tearDown(() {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, null);
    });

    test('scheduleAdzan sends coordinates and full AppSettings payload', () async {
      final settings = AppSettings(
        calculationMethod: 'umm_al_qura',
        madhab: 'hanafi',
        adzanSoundEnabled: false,
        adzanVolume: 65,
        vibrationEnabled: true,
        notificationEnabled: true,
      );

      final result = await AdzanChannel.scheduleAdzan(
        latitude: -6.2088,
        longitude: 106.8456,
        settings: settings,
        zona: 'Asia/Jakarta',
      );

      expect(result, isNotNull);
      expect(result!.status, 'scheduled');
      expect(result.scheduledCount, 5);
      expect(result.nextPrayer, 'Dzuhur');
      expect(result.canScheduleExact, isTrue);

      expect(methodCalls, hasLength(1));
      expect(methodCalls.first.method, 'scheduleAdzan');

      final args = methodCalls.first.arguments as Map<dynamic, dynamic>;
      expect(args['latitude'], -6.2088);
      expect(args['longitude'], 106.8456);
      expect(args['zona'], 'Asia/Jakarta');
      expect(args['calculationMethod'], 'umm_al_qura');
      expect(args['madhab'], 'hanafi');
      expect(args['adzanSoundEnabled'], false);
      expect(args['adzanVolume'], 65);
      expect(args['vibrationEnabled'], true);
      expect(args['notificationEnabled'], true);
    });

    test('cancelAdzan invokes cancelAdzan method and returns true', () async {
      final cancelled = await AdzanChannel.cancelAdzan();

      expect(cancelled, isTrue);
      expect(methodCalls.map((c) => c.method), ['cancelAdzan']);
    });

    test('stopService invokes stopAdzanService and returns running state', () async {
      final wasRunning = await AdzanChannel.stopService();

      expect(wasRunning, isTrue);
      expect(methodCalls.map((c) => c.method), ['stopAdzanService']);
    });

    test('getAdzanStatus returns live playing state and prayer name', () async {
      final status = await AdzanChannel.getAdzanStatus();

      expect(status.isPlaying, isTrue);
      expect(status.prayerName, 'Ashar');
      expect(methodCalls.map((c) => c.method), ['getAdzanStatus']);
    });

    test('setAdzanStateListener receives pushed native onAdzanStateChanged events', () async {
      NativeAdzanStatus? received;
      AdzanChannel.setAdzanStateListener((status) => received = status);
      addTearDown(() => AdzanChannel.setAdzanStateListener(null));

      final codec = const StandardMethodCodec();
      final payload = codec.encodeMethodCall(
        const MethodCall('onAdzanStateChanged', {
          'isPlaying': true,
          'prayerName': 'Maghrib',
        }),
      );

      await TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .handlePlatformMessage(
        'com.example.adzan_monokrom/adzan_control',
        payload,
        (_) {},
      );

      expect(received, isNotNull);
      expect(received!.isPlaying, isTrue);
      expect(received!.prayerName, 'Maghrib');
    });

    test('testAdzan sends live audio/vibration payload and returns true', () async {
      final settings = AppSettings(
        adzanSoundEnabled: true,
        adzanVolume: 72,
        vibrationEnabled: false,
      );

      final started = await AdzanChannel.testAdzan(
        settings: settings,
        prayerName: 'Tes Maghrib',
      );

      expect(started, isTrue);
      expect(methodCalls, hasLength(1));
      expect(methodCalls.first.method, 'testAdzan');

      final args = methodCalls.first.arguments as Map<dynamic, dynamic>;
      expect(args['adzanSoundEnabled'], true);
      expect(args['adzanVolume'], 72);
      expect(args['vibrationEnabled'], false);
      expect(args['prayerName'], 'Tes Maghrib');
    });

    test('exact alarm permission helpers invoke unified channel', () async {
      final canExact = await AdzanChannel.canScheduleExactAlarms();
      await AdzanChannel.openExactAlarmSettings();

      expect(canExact, isTrue);
      expect(
        methodCalls.map((c) => c.method),
        ['canScheduleExactAlarms', 'openExactAlarmSettings'],
      );
    });

    test('BatteryOptimizationHelper delegates through unified channel', () async {
      final ignoring = await BatteryOptimizationHelper.isIgnoringBatteryOptimizations();
      final requested = await BatteryOptimizationHelper.requestIgnoreBatteryOptimization();
      await BatteryOptimizationHelper.openBatterySettings();
      await BatteryOptimizationHelper.openAppSettings();

      expect(ignoring, isFalse);
      expect(requested, isTrue);
      expect(
        methodCalls.map((c) => c.method),
        [
          'isIgnoringBatteryOptimizations',
          'requestIgnoreBatteryOptimization',
          'openBatterySettings',
          'openAppSettings',
        ],
      );
    });

    test('handles PlatformException gracefully without throwing', () async {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, (MethodCall call) async {
        throw PlatformException(code: 'ERROR', message: 'Simulated failure');
      });

      expect(
        await AdzanChannel.scheduleAdzan(latitude: -6.2, longitude: 106.8),
        isNull,
      );
      expect(await AdzanChannel.cancelAdzan(), isFalse);
      expect(await AdzanChannel.stopService(), isFalse);
      expect((await AdzanChannel.getAdzanStatus()).isPlaying, isFalse);
      expect(await AdzanChannel.testAdzan(), isFalse);
      expect(await AdzanChannel.isIgnoringBatteryOptimizations(), isFalse);
    });

    test('handles MissingPluginException gracefully without throwing', () async {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, null);

      expect(
        await AdzanChannel.scheduleAdzan(latitude: -6.2, longitude: 106.8),
        isNull,
      );
      expect(await AdzanChannel.cancelAdzan(), isFalse);
      expect(await AdzanChannel.stopService(), isFalse);
      expect((await AdzanChannel.getAdzanStatus()).isPlaying, isFalse);
      expect(await AdzanChannel.testAdzan(), isFalse);
      expect(await AdzanChannel.canScheduleExactAlarms(), isTrue);
      expect(await AdzanChannel.isIgnoringBatteryOptimizations(), isFalse);
    });
  });
}
