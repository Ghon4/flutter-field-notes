import 'package:flutter/material.dart';

import 'app.dart';
import 'pin_set.dart';
import 'release_build.dart';

/// The demo build. The two pins are placeholders: this screen makes no request,
/// so there is nothing for them to match. A real build gets them from the
/// certificate it ships against, with `Pin.ofPem` in the build script.
void main() {
  final pins = PinSet.fromHex(
    current: '0000000000000000000000000000000000000000000000000000000000000000',
    backup: '1111111111111111111111111111111111111111111111111111111111111111',
  );
  runApp(
    MaterialApp(
      home: SecurityScreen(
        pins: pins,
        release: ReleaseBuild.standard(appName: 'security', version: '1.0.0'),
      ),
    ),
  );
}
