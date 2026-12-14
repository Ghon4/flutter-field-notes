import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:native_java/screen.dart';
import 'package:native_java/storage_channel.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const channel = MethodChannel(StorageChannel.channelName);
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;

  testWidgets('the screen shows the storage the Java side reported', (
    tester,
  ) async {
    messenger.setMockMethodCallHandler(
      channel,
      (call) async => <String, Object>{
        'freeBytes': 4 * 1024 * 1024 * 1024,
        'totalBytes': 16 * 1024 * 1024 * 1024,
      },
    );
    addTearDown(() => messenger.setMockMethodCallHandler(channel, null));

    await tester.pumpWidget(
      MaterialApp(home: StorageScreen(channel: StorageChannel())),
    );
    await tester.tap(find.text('Read storage'));
    await tester.pumpAndSettle();

    expect(find.text('4.0 GB free of 16.0 GB'), findsOneWidget);
  });
}
