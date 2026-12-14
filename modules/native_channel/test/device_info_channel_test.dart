import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:native_channel/device_info_channel.dart';
import 'package:native_channel/reading.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const channel = MethodChannel(DeviceInfoChannel.channelName);
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;

  /// Answers the next call with [handler], the way the Kotlin side would.
  void answerWith(Future<Object?> Function(MethodCall call) handler) {
    messenger.setMockMethodCallHandler(channel, (call) async => handler(call));
  }

  tearDown(() {
    messenger.setMockMethodCallHandler(channel, null);
  });

  test('the channel name is the one the Kotlin side registers', () {
    // This string exists in DeviceInfoPlugin.kt as well. If one side changes,
    // this test is the thing that fails in review.
    expect(DeviceInfoChannel.channelName, 'flutter_field_notes/device_info');
  });

  test(
    'a battery level from the native side becomes a typed reading',
    () async {
      answerWith((call) async {
        expect(call.method, 'batteryLevel');
        return 87;
      });

      final reading = await DeviceInfoChannel().batteryLevel();

      expect(reading, isA<BatteryReading>());
      expect((reading as BatteryReading).percent, 87);
    },
  );

  test(
    'a missing plugin is a typed NotSupported, not a thrown exception',
    () async {
      messenger.setMockMethodCallHandler(channel, null);

      final reading = await DeviceInfoChannel().batteryLevel();

      expect(reading, isA<NotSupported>());
    },
  );

  test(
    'a PlatformException becomes a sentence with no stack trace in it',
    () async {
      answerWith((call) async {
        throw PlatformException(
          code: 'PERMISSION_DENIED',
          message: 'no access',
        );
      });

      final reading = await DeviceInfoChannel().batteryLevel();

      expect(reading, isA<BatteryUnavailable>());
      final sentence = (reading as BatteryUnavailable).sentence;
      expect(sentence, contains('not allowed'));
      expect(sentence, isNot(contains('PlatformException')));
      expect(sentence, isNot(contains('no access')));
    },
  );

  test('an unknown error code still gets a sentence', () async {
    answerWith((call) async {
      throw PlatformException(code: 'SOMETHING_NEW');
    });

    final reading = await DeviceInfoChannel().batteryLevel();

    expect((reading as BatteryUnavailable).sentence, isNotEmpty);
  });

  test('a number outside 0 to 100 is refused rather than shown', () async {
    answerWith((call) async => 140);

    final reading = await DeviceInfoChannel().batteryLevel();

    expect(reading, isA<BatteryUnavailable>());
  });

  test('a payload of the wrong type is refused rather than cast', () async {
    answerWith((call) async => 'eighty');

    final reading = await DeviceInfoChannel().batteryLevel();

    expect(reading, isA<BatteryUnavailable>());
  });

  test(
    'the thermal state maps from the strings the Kotlin side sends',
    () async {
      answerWith((call) async {
        expect(call.method, 'thermalState');
        return 'serious';
      });

      final state = await DeviceInfoChannel().thermalState();

      expect(state, ThermalState.serious);
      expect(state.isThrottled, isTrue);
    },
  );

  test(
    'a thermal state the app has never heard of is unknown, not a crash',
    () async {
      answerWith((call) async => 'volcanic');

      expect(await DeviceInfoChannel().thermalState(), ThermalState.unknown);
    },
  );

  test('no native side means unknown thermal state', () async {
    messenger.setMockMethodCallHandler(channel, null);

    expect(await DeviceInfoChannel().thermalState(), ThermalState.unknown);
  });
}
