import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lifecycle/lifecycle_coordinator.dart';
import 'package:lifecycle/screen.dart';

void main() {
  testWidgets('a link from before the screen existed is shown when it opens', (
    tester,
  ) async {
    final coordinator = LifecycleCoordinator();
    addTearDown(coordinator.dispose);
    coordinator.coldStart('fieldnotes://orders/A-4471');

    await tester.pumpWidget(
      MaterialApp(home: LifecycleScreen(coordinator: coordinator)),
    );
    await tester.pump();

    expect(find.text('Route: order:A-4471'), findsOneWidget);
  });

  testWidgets('a resume button counts one sync per press', (tester) async {
    final coordinator = LifecycleCoordinator(syncDebounce: Duration.zero);
    addTearDown(coordinator.dispose);

    await tester.pumpWidget(
      MaterialApp(home: LifecycleScreen(coordinator: coordinator)),
    );

    await tester.tap(find.text('Simulate a resume'));
    await tester.pump();

    expect(find.text('Syncs: 1'), findsOneWidget);
  });
}
