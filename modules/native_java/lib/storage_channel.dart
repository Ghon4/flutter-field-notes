import 'package:flutter/services.dart';

/// What the device's storage looks like, as a type the app can hold.
class StorageInfo {
  const StorageInfo({required this.freeBytes, required this.totalBytes});

  final int freeBytes;
  final int totalBytes;

  /// 0 to 1. The screen uses it to decide whether to warn.
  double get usedFraction => totalBytes <= 0 ? 0 : 1 - (freeBytes / totalBytes);

  @override
  String toString() => '${_gb(freeBytes)} GB free of ${_gb(totalBytes)} GB';

  static String _gb(int bytes) =>
      (bytes / (1024 * 1024 * 1024)).toStringAsFixed(1);
}

/// What a storage read produced. Three outcomes, three types, so a screen has
/// something to show in all of them.
sealed class StorageReading {
  const StorageReading();
}

class StorageKnown extends StorageReading {
  const StorageKnown(this.info);

  final StorageInfo info;

  @override
  String toString() => info.toString();
}

class StorageUnavailable extends StorageReading {
  const StorageUnavailable(this.sentence);

  final String sentence;

  @override
  String toString() => sentence;
}

class StorageNotSupported extends StorageReading {
  const StorageNotSupported();

  @override
  String toString() => 'This device does not report storage.';
}

/// The typed Dart API in front of the Java channel.
///
/// The Java side lives in android/app/src/main/java/com/ghon4/field_notes_java.
/// It is compiled by the native workflow; the Dart contract is tested here
/// against a mocked handler.
class StorageChannel {
  StorageChannel({MethodChannel? channel})
    : _channel = channel ?? const MethodChannel(channelName);

  /// The name both ends agree on, asserted in a test because it also appears in
  /// StorageInfoPlugin.java.
  static const channelName = 'flutter_field_notes/storage';

  final MethodChannel _channel;

  Future<StorageReading> read() async {
    try {
      final result = await _channel.invokeMethod<Object?>('storageInfo');
      if (result is! Map) {
        return const StorageUnavailable(
          'The device answered with something that is not a size.',
        );
      }
      final free = result['freeBytes'];
      final total = result['totalBytes'];
      if (free is! int || total is! int || total <= 0 || free < 0) {
        return const StorageUnavailable(
          'The device answered with a size that cannot be right.',
        );
      }
      if (free > total) {
        return const StorageUnavailable(
          'The device reported more free space than it has.',
        );
      }
      return StorageKnown(StorageInfo(freeBytes: free, totalBytes: total));
    } on MissingPluginException {
      return const StorageNotSupported();
    } on PlatformException {
      return const StorageUnavailable(
        'The device could not report its storage right now.',
      );
    }
  }
}
