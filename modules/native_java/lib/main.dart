import 'package:flutter/material.dart';

import 'screen.dart';
import 'storage_channel.dart';

/// The demo app. On a device with the Java module built in this shows the real
/// free space; anywhere else it shows NotSupported.
void main() =>
    runApp(MaterialApp(home: StorageScreen(channel: StorageChannel())));
