import 'package:flutter_test/flutter_test.dart';
import 'package:offline/mutation.dart';
import 'package:offline/outbox.dart';
import 'package:offline/outbox_store.dart';
import 'package:offline/simulated_server.dart';

void main() {
  test(
    'a server that applies the change and then dies does not get it twice',
    () async {
      final store = MemoryOutboxStore();
      final server = SimulatedServer(failuresBeforeAnswer: 1);
      final outbox = Outbox(store: store, sender: server);

      await outbox.enqueue(
        Mutation.create(endpoint: '/orders', body: 'coffee'),
      );
      // The first attempt applied the change and the answer never came back, so
      // the queue still holds it.
      expect((await outbox.pending()).length, 1);
      expect(server.applications, 1);

      await outbox.flush();

      expect(await outbox.pending(), isEmpty);
      // Two attempts, one change: the second was dropped as a duplicate.
      expect(server.seenKeys.length, 2);
      expect(server.seenKeys.first, server.seenKeys.last);
      expect(server.applications, 1);
    },
  );

  test('the queue survives a restart', () async {
    final store = MemoryOutboxStore();
    final firstRun = Outbox(store: store, sender: SimulatedServer(down: true));
    await firstRun.enqueue(
      Mutation.create(endpoint: '/orders', body: 'coffee'),
    );
    expect((await firstRun.pending()).length, 1);

    // A new process, the same store, a server that is back.
    final server = SimulatedServer();
    final secondRun = Outbox(store: store, sender: server);
    final report = await secondRun.flush();

    expect(report.accepted, 1);
    expect(server.applications, 1);
    expect(await secondRun.pending(), isEmpty);
  });

  test('the attempt count survives a restart, so a crash loop cannot retry '
      'forever', () async {
    final store = MemoryOutboxStore();
    final down = SimulatedServer(down: true);
    final firstRun = Outbox(store: store, sender: down, maxAttempts: 2);
    await firstRun.enqueue(
      Mutation.create(endpoint: '/orders', body: 'coffee'),
    );
    expect((await firstRun.pending()).single.attempts, 1);

    final secondRun = Outbox(store: store, sender: down, maxAttempts: 2);
    await secondRun.flush();
    expect((await secondRun.pending()).single.attempts, 2);

    await secondRun.flush();

    expect(await secondRun.pending(), isEmpty);
    expect((await secondRun.deadLetter()).single.attempts, 3);
  });
}
