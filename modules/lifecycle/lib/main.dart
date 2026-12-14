import 'package:flutter/material.dart';

import 'lifecycle_coordinator.dart';
import 'screen.dart';

/// The demo app: a cold start link that arrives before the screen exists, so
/// the queue is what makes it visible.
void main() {
  final coordinator = LifecycleCoordinator();
  coordinator.coldStart('fieldnotes://orders/A-4471');
  runApp(MaterialApp(home: LifecycleScreen(coordinator: coordinator)));
}
