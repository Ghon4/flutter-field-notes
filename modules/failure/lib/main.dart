import 'package:flutter/material.dart';

import 'failure_mapper.dart';
import 'screen.dart';

/// The demo app: one server error, mapped through the same path the app uses,
/// so the screen shows a sentence rather than a status code.
void main() {
  const mapper = FailureMapper();
  runApp(MaterialApp(home: FailureScreen(failure: mapper.fromHttp(503))));
}
