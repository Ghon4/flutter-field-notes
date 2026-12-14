/// What came back, as types the screen can switch on.
///
/// The important member is [ChatRefusal]. A model that declines is not a
/// failure of the request: the call worked, the answer is "no". Retrying it is
/// how an app spends money to be told the same thing again, so the type is
/// separate from the failure types and the client never retries it.
sealed class ChatResult {
  const ChatResult();
}

class ChatReply extends ChatResult {
  const ChatReply(this.text, {this.finishReason});

  final String text;
  final String? finishReason;

  @override
  String toString() => text;
}

/// The model declined, or the response was stopped by a content filter.
class ChatRefusal extends ChatResult {
  const ChatRefusal(this.reason, {this.finishReason});

  /// A sentence for the screen. Never the provider's raw message.
  final String reason;

  final String? finishReason;

  @override
  String toString() => reason;
}

/// The request never got an answer worth parsing: a 5xx after retries, a body
/// that is not JSON, or a shape that is missing the fields the client needs.
class ChatFailure extends ChatResult {
  const ChatFailure(this.sentence, {this.status});

  final String sentence;
  final int? status;

  @override
  String toString() => sentence;
}

/// The provider said too many requests. Kept separate because the app's
/// behaviour is different: back off and keep the user's message queued.
class ChatRateLimited extends ChatResult {
  const ChatRateLimited({this.retryAfter});

  final Duration? retryAfter;

  @override
  String toString() => 'The assistant is busy. Try again in a moment.';
}

/// The key is wrong, expired or missing. Retrying cannot fix it.
class ChatUnauthorized extends ChatResult {
  const ChatUnauthorized();

  @override
  String toString() => 'The assistant is not configured correctly.';
}
