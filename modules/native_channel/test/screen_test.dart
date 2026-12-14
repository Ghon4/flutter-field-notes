import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:native_channel/device_info_channel.dart';
import 'package:native_channel/screen.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const channel = MethodChannel(DeviceInfoChannel.channelName);
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;

  testWidgets('the screen shows the reading the channel returned', (
    tester,
  ) async {
    messenger.setMockMethodCallHandler(channel, (call) async {
      return switch (call.method) {
        'batteryLevel' => 64,
        'thermalState' => 'fair',
        _ => null,
      };
    });
    addTearDown(() => messenger.setMockMethodCallHandler(channel, null));

    await tester.pumpWidget(
      MaterialApp(home: NativeChannelScreen(channel: DeviceInfoChannel())),
    );
    await tester.tap(find.text('Read the device'));
    await tester.pumpAndSettle();

    expect(find.text('Battery: 64%'), findsOneWidget);
    expect(find.text('Thermal: fair'), findsOneWidget);
  });
}
