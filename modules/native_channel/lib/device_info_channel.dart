import 'package:flutter/services.dart';

import 'reading.dart';

/// The typed Dart API in front of the Kotlin channel.
///
/// Every call answers with a [Reading], never with an exception, because the
/// caller is a screen and a screen has to render something either way. The
/// conversion from `PlatformException` and `MissingPluginException` happens
/// here, once, instead of in every widget that asks about the battery.
class DeviceInfoChannel {
  DeviceInfoChannel({MethodChannel? channel})
    : _channel = channel ?? const MethodChannel(channelName);

  /// The name both ends agree on. The Kotlin side declares the same string, and
  /// a test asserts this constant so a rename cannot pass review silently.
  static const channelName = 'flutter_field_notes/device_info';

  static const _batteryMethod = 'batteryLevel';
  static const _thermalMethod = 'thermalState';

  final MethodChannel _channel;

  Future<Reading> batteryLevel() async {
    try {
      final result = await _channel.invokeMethod<Object?>(_batteryMethod);
      if (result is int && result >= 0 && result <= 100) {
        return BatteryReading(result);
      }
      if (result is int) {
        // A number outside 0..100 is a native bug, not a reading.
        return const BatteryUnavailable(
          'The device reported a battery level outside 0 to 100.',
        );
      }
      return const BatteryUnavailable(
        'The device answered with something that is not a number.',
      );
    } on MissingPluginException {
      return const NotSupported();
    } on PlatformException catch (error) {
      return BatteryUnavailable(_sentenceFor(error));
    }
  }

  Future<ThermalState> thermalState() async {
    try {
      final result = await _channel.invokeMethod<Object?>(_thermalMethod);
      return ThermalState.fromNative(result);
    } on MissingPluginException {
      return ThermalState.unknown;
    } on PlatformException {
      return ThermalState.unknown;
    }
  }

  /// The error codes the Kotlin side is allowed to send, each with a sentence
  /// that means something to a person. An unknown code still gets a sentence:
  /// the alternative is a stack trace on a settings screen.
  static String _sentenceFor(PlatformException error) => switch (error.code) {
    'UNAVAILABLE' => 'This device does not report a battery level.',
    'PERMISSION_DENIED' => 'The app is not allowed to read the battery level.',
    'CHANNEL_ERROR' => 'The native side could not answer right now.',
    _ => 'The battery level could not be read.',
  };
}
