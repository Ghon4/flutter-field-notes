import 'package:flutter/material.dart';

import 'device_info_channel.dart';
import 'screen.dart';

/// The demo app. With the Kotlin side built into an Android app this shows a
/// real battery level; run anywhere else and it shows NotSupported, which is the
/// behaviour the channel is supposed to have when the plugin is missing.
void main() {
  runApp(MaterialApp(home: NativeChannelScreen(channel: DeviceInfoChannel())));
}
