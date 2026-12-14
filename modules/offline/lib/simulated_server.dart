import 'mutation.dart';
import 'sender.dart';

/// A server that can die at the two moments that matter.
///
/// The interesting one is [failuresBeforeAnswer]: the write is applied, the
/// answer never arrives, and the client is left not knowing whether the change
/// landed. That is the case an idempotency key exists for, and the case a retry
/// without one turns into a duplicate charge.
class SimulatedServer implements Sender {
  SimulatedServer({this.failuresBeforeAnswer = 0, this.down = false});

  /// How many writes to apply before dropping the connection instead of
  /// answering.
  int failuresBeforeAnswer;

  /// Every attempt fails without applying anything: the server is unreachable.
  bool down;

  /// The keys the server has applied. Its length is how many changes really
  /// happened, which is what a duplicate would inflate.
  final Set<String> applied = <String>{};

  /// Every key it was asked about, in order, including the retries.
  final List<String> seenKeys = <String>[];

  /// How many changes the server actually holds.
  int get applications => applied.length;

  @override
  Future<SendResult> send(Mutation mutation) async {
    seenKeys.add(mutation.idempotencyKey);
    if (down) {
      return const SendResult.retryable(detail: 'the server is unreachable');
    }
    if (applied.contains(mutation.idempotencyKey)) {
      return const SendResult.duplicate();
    }
    applied.add(mutation.idempotencyKey);
    if (failuresBeforeAnswer > 0) {
      failuresBeforeAnswer--;
      return const SendResult.retryable(
        detail: 'the write landed and the answer did not',
      );
    }
    return const SendResult.accepted();
  }
}
