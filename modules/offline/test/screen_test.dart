import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:offline/outbox.dart';
import 'package:offline/outbox_store.dart';
import 'package:offline/screen.dart';
import 'package:offline/simulated_server.dart';

void main() {
  testWidgets('the screen shows the queue and clears it after a sync', (
    tester,
  ) async {
    final outbox = Outbox(
      store: MemoryOutboxStore(),
      sender: SimulatedServer(failuresBeforeAnswer: 1),
    );

    await tester.pumpWidget(MaterialApp(home: OfflineScreen(outbox: outbox)));
    await tester.pumpAndSettle();

    expect(find.text('0 changes waiting'), findsOneWidget);

    await tester.tap(find.text('Add a change'));
    await tester.pumpAndSettle();

    // The server took the write and dropped the answer, so the change is still
    // waiting and the screen says so instead of pretending it synced.
    expect(find.text('1 changes waiting'), findsOneWidget);

    await tester.tap(find.text('Sync now'));
    await tester.pumpAndSettle();

    expect(find.text('0 changes waiting'), findsOneWidget);
    expect(find.textContaining('duplicates: 1'), findsOneWidget);
  });
}
