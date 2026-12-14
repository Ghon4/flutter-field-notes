import 'mutation.dart';

/// What the server said, reduced to the four answers that change what the
/// outbox does next.
enum SendOutcome {
  /// Stored. The mutation is done.
  accepted,

  /// Already had this idempotency key, so it did nothing and the change is
  /// still in exactly once.
  duplicate,

  /// Worth trying again: a timeout, a 5xx, a dropped connection.
  retryable,

  /// Never going to work: a 4xx that is not about the key.
  rejected,
}

class SendResult {
  const SendResult(this.outcome, {this.detail});

  const SendResult.accepted() : this(SendOutcome.accepted);

  const SendResult.duplicate() : this(SendOutcome.duplicate);

  const SendResult.retryable({String? detail})
    : this(SendOutcome.retryable, detail: detail);

  const SendResult.rejected({String? detail})
    : this(SendOutcome.rejected, detail: detail);

  final SendOutcome outcome;
  final String? detail;
}

/// The network, behind an interface the tests can replace with a server that
/// dies at the exact moment that matters.
abstract class Sender {
  Future<SendResult> send(Mutation mutation);
}
