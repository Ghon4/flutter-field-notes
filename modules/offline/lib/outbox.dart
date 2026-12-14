import 'mutation.dart';
import 'outbox_store.dart';
import 'sender.dart';

/// What one pass over the queue did.
class FlushReport {
  const FlushReport({
    this.accepted = 0,
    this.duplicates = 0,
    this.retryable = 0,
    this.rejected = 0,
    this.deadLettered = 0,
  });

  final int accepted;
  final int duplicates;
  final int retryable;
  final int rejected;
  final int deadLettered;

  int get handled => accepted + duplicates + rejected + deadLettered;

  @override
  String toString() =>
      'FlushReport(accepted: $accepted, duplicates: $duplicates, '
      'retryable: $retryable, rejected: $rejected, dead: $deadLettered)';
}

/// A queue of changes the app owes the server, written down before it is sent.
///
/// Three rules make it safe against a server that dies mid-flight:
///
/// 1. The mutation is persisted before the request leaves, so a crash costs a
///    retry, never a lost change.
/// 2. The idempotency key is minted once and reused on every retry, so a retry
///    after an unknown outcome cannot apply the change twice.
/// 3. A retryable failure stops the pass instead of skipping ahead, so the
///    server sees the changes in the order the user made them.
class Outbox {
  Outbox({required this.store, required this.sender, this.maxAttempts = 5});

  final OutboxStore store;
  final Sender sender;

  /// After this many attempts a mutation is dead-lettered instead of retried
  /// forever, so one poison change cannot block the queue for good.
  final int maxAttempts;

  Future<FlushReport>? _inFlight;

  /// Writes the mutation down, then tries to send it.
  Future<void> enqueue(Mutation mutation) async {
    final pending = await store.load();
    await store.save(<Mutation>[...pending, mutation]);
    await flush();
  }

  /// The queue as it stands, for a screen or a test.
  Future<List<Mutation>> pending() => store.load();

  Future<List<Mutation>> deadLetter() => store.loadDeadLetter();

  /// Sends what it can, once. Two callers at the same time share one pass: a
  /// second flush while the first is in flight returns the first, so the
  /// network never sees the same key twice from two passes at once.
  Future<FlushReport> flush() {
    final existing = _inFlight;
    if (existing != null) {
      return existing;
    }
    final run = _flushOnce();
    _inFlight = run;
    return run.whenComplete(() => _inFlight = null);
  }

  Future<FlushReport> _flushOnce() async {
    var accepted = 0;
    var duplicates = 0;
    var retryable = 0;
    var rejected = 0;
    var deadLettered = 0;

    var pending = await store.load();
    final dead = await store.loadDeadLetter();

    for (final mutation in List<Mutation>.of(pending)) {
      final attempt = mutation.attempted();

      // The attempt count is written before the request, so a crash in the
      // middle of a retry cannot loop forever on a mutation that always fails.
      pending = _replace(pending, attempt);
      await store.save(pending);

      if (attempt.attempts > maxAttempts) {
        pending = _without(pending, attempt);
        await store.save(pending);
        dead.add(attempt);
        await store.saveDeadLetter(dead);
        deadLettered++;
        continue;
      }

      final result = await sender.send(attempt);

      switch (result.outcome) {
        case SendOutcome.accepted:
          pending = _without(pending, attempt);
          await store.save(pending);
          accepted++;
        case SendOutcome.duplicate:
          pending = _without(pending, attempt);
          await store.save(pending);
          duplicates++;
        case SendOutcome.rejected:
          pending = _without(pending, attempt);
          await store.save(pending);
          dead.add(attempt);
          await store.saveDeadLetter(dead);
          rejected++;
          deadLettered++;
        case SendOutcome.retryable:
          retryable++;
          // Stop the pass: the next mutation must not overtake this one.
          return FlushReport(
            accepted: accepted,
            duplicates: duplicates,
            retryable: retryable,
            rejected: rejected,
            deadLettered: deadLettered,
          );
      }
    }

    return FlushReport(
      accepted: accepted,
      duplicates: duplicates,
      retryable: retryable,
      rejected: rejected,
      deadLettered: deadLettered,
    );
  }

  static List<Mutation> _replace(List<Mutation> list, Mutation mutation) =>
      <Mutation>[
        for (final item in list)
          if (item.id == mutation.id) mutation else item,
      ];

  static List<Mutation> _without(List<Mutation> list, Mutation mutation) =>
      <Mutation>[
        for (final item in list)
          if (item.id != mutation.id) item,
      ];
}
