import 'package:flutter_test/flutter_test.dart';
import 'package:offline/mutation.dart';
import 'package:offline/outbox.dart';
import 'package:offline/outbox_store.dart';
import 'package:offline/sender.dart';
import 'package:offline/simulated_server.dart';

Mutation mutationFor(String body) =>
    Mutation.create(endpoint: '/orders', body: body);

/// A sender that writes down what the queue held at the moment it was called,
/// which is how the "persisted before sent" rule is tested.
class SpySender implements Sender {
  SpySender(this.store, {this.outcome = SendOutcome.accepted});

  final OutboxStore store;
  final SendOutcome outcome;
  final List<int> pendingWhenSent = <int>[];
  final List<String> keys = <String>[];

  @override
  Future<SendResult> send(Mutation mutation) async {
    pendingWhenSent.add((await store.load()).length);
    keys.add(mutation.idempotencyKey);
    return SendResult(outcome);
  }
}

/// A sender that refuses one specific body, the way a 422 does.
class RejectingSender implements Sender {
  RejectingSender(this.rejectedBody);

  final String rejectedBody;
  final List<String> accepted = <String>[];

  @override
  Future<SendResult> send(Mutation mutation) async {
    if (mutation.body == rejectedBody) {
      return const SendResult.rejected(detail: '422');
    }
    accepted.add(mutation.body);
    return const SendResult.accepted();
  }
}

void main() {
  test('a mutation is written down before it is sent', () async {
    final store = MemoryOutboxStore();
    final sender = SpySender(store);
    final outbox = Outbox(store: store, sender: sender);

    await outbox.enqueue(mutationFor('{"item":"coffee"}'));

    expect(store.writes, isNotEmpty);
    // The queue held the mutation at the moment the request went out, so a
    // crash there costs a retry rather than the change.
    expect(sender.pendingWhenSent.single, 1);
  });

  test('an accepted mutation leaves the queue', () async {
    final store = MemoryOutboxStore();
    final outbox = Outbox(store: store, sender: SpySender(store));

    await outbox.enqueue(mutationFor('{"item":"coffee"}'));

    expect(await outbox.pending(), isEmpty);
  });

  test('a duplicate answer clears the queue too, because the change is already '
      'there', () async {
    final store = MemoryOutboxStore();
    final outbox = Outbox(
      store: store,
      sender: SpySender(store, outcome: SendOutcome.duplicate),
    );

    await outbox.enqueue(mutationFor('{"item":"coffee"}'));

    expect(await outbox.pending(), isEmpty);
    expect(await outbox.deadLetter(), isEmpty);
  });

  test('a retryable failure keeps the mutation and stops the pass, so nothing '
      'overtakes it', () async {
    final store = MemoryOutboxStore();
    final server = SimulatedServer(down: true);
    final outbox = Outbox(store: store, sender: server);

    await outbox.enqueue(mutationFor('first'));
    await store.save(<Mutation>[...await store.load(), mutationFor('second')]);

    final report = await outbox.flush();

    expect(report.retryable, 1);
    expect((await outbox.pending()).length, 2);
    // Only the first mutation was even attempted.
    expect(server.seenKeys.length, 2, reason: 'one per enqueue and flush');
    final firstKey = (await outbox.pending()).first.idempotencyKey;
    expect(server.seenKeys.last, firstKey);
  });

  test(
    'a rejected mutation is dead-lettered and does not block the next one',
    () async {
      final store = MemoryOutboxStore();
      final sender = RejectingSender('bad');
      final outbox = Outbox(store: store, sender: sender);
      await store.save(<Mutation>[mutationFor('bad'), mutationFor('good')]);

      final report = await outbox.flush();

      expect(report.rejected, 1);
      expect(report.accepted, 1);
      expect(sender.accepted, <String>['good']);
      expect((await outbox.deadLetter()).single.body, 'bad');
      expect(await outbox.pending(), isEmpty);
    },
  );

  test('a mutation that never succeeds is dead-lettered instead of retried '
      'forever', () async {
    final store = MemoryOutboxStore();
    final outbox = Outbox(
      store: store,
      sender: SimulatedServer(down: true),
      maxAttempts: 2,
    );
    await store.save(<Mutation>[mutationFor('poison')]);

    await outbox.flush();
    await outbox.flush();
    final last = await outbox.flush();

    expect(last.deadLettered, 1);
    expect(await outbox.pending(), isEmpty);
    expect((await outbox.deadLetter()).single.attempts, 3);
  });

  test('two flushes at the same time send each key once', () async {
    final store = MemoryOutboxStore();
    final server = SimulatedServer();
    final outbox = Outbox(store: store, sender: server);
    await store.save(<Mutation>[mutationFor('one'), mutationFor('two')]);

    final first = outbox.flush();
    final second = outbox.flush();
    await Future.wait(<Future<FlushReport>>[first, second]);

    expect(server.seenKeys.length, 2);
    expect(server.seenKeys.toSet().length, 2);
    expect(await outbox.pending(), isEmpty);
  });
}
