import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:native_java/storage_channel.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const channel = MethodChannel(StorageChannel.channelName);
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;

  void answerWith(Future<Object?> Function(MethodCall call) handler) {
    messenger.setMockMethodCallHandler(channel, (call) async => handler(call));
  }

  tearDown(() => messenger.setMockMethodCallHandler(channel, null));

  test('the channel name is the one the Java side registers', () {
    // The same string is in StorageInfoPlugin.java. If one side changes, this
    // is the test that fails in review.
    expect(StorageChannel.channelName, 'flutter_field_notes/storage');
  });

  test('a storage map from the Java side becomes a typed reading', () async {
    answerWith((call) async {
      expect(call.method, 'storageInfo');
      return <String, Object>{'freeBytes': 500, 'totalBytes': 1000};
    });

    final reading = await StorageChannel().read();

    expect(reading, isA<StorageKnown>());
    final info = (reading as StorageKnown).info;
    expect(info.freeBytes, 500);
    expect(info.totalBytes, 1000);
    expect(info.usedFraction, closeTo(0.5, 0.0001));
  });

  test('a missing plugin is NotSupported, not a thrown exception', () async {
    messenger.setMockMethodCallHandler(channel, null);

    expect(await StorageChannel().read(), isA<StorageNotSupported>());
  });

  test('a platform error becomes a sentence', () async {
    answerWith((call) async {
      throw PlatformException(
        code: 'UNAVAILABLE',
        message: 'no files directory',
      );
    });

    final reading = await StorageChannel().read();

    expect(reading, isA<StorageUnavailable>());
    final sentence = (reading as StorageUnavailable).sentence;
    expect(sentence, isNotEmpty);
    expect(sentence, isNot(contains('UNAVAILABLE')));
    expect(sentence, isNot(contains('files directory')));
  });

  test('more free space than total is refused rather than shown', () async {
    answerWith(
      (call) async => <String, Object>{'freeBytes': 2000, 'totalBytes': 1000},
    );

    expect(await StorageChannel().read(), isA<StorageUnavailable>());
  });

  test('a zero total is refused rather than dividing by it', () async {
    answerWith(
      (call) async => <String, Object>{'freeBytes': 0, 'totalBytes': 0},
    );

    expect(await StorageChannel().read(), isA<StorageUnavailable>());
  });

  test('a payload of the wrong type is refused rather than cast', () async {
    answerWith((call) async => 'lots');

    expect(await StorageChannel().read(), isA<StorageUnavailable>());
  });

  test('the reading formats the way a person reads it', () async {
    const info = StorageInfo(
      freeBytes: 2 * 1024 * 1024 * 1024,
      totalBytes: 8 * 1024 * 1024 * 1024,
    );

    expect(info.toString(), '2.0 GB free of 8.0 GB');
  });
}
