/// Every way this app can fail, in one type.
///
/// Two rules hold the whole module together:
///
/// 1. There is no `throw` on the way to the screen. A failure is a value, so a
///    screen has to deal with it and the compiler says so.
/// 2. [sentence] is written for a person and never contains a provider's
///    message, a status code, a SQL constraint or a stack. [hint] is written for
///    a log and carries the detail. Mixing the two is how a stack trace ends up
///    in a dialog.
sealed class AppFailure {
  const AppFailure({this.hint});

  /// For the log. Never rendered.
  final String? hint;

  /// For the screen. Short, specific, and about what the person can do.
  String get sentence;

  /// Whether trying the same thing again could plausibly work.
  bool get retryable;

  @override
  String toString() => '$runtimeType(${hint ?? 'no hint'})';
}

/// The request never got an answer: no network, DNS, a timeout.
class NetworkFailure extends AppFailure {
  const NetworkFailure({super.hint});

  @override
  String get sentence => 'You appear to be offline. Check your connection.';

  @override
  bool get retryable => true;
}

/// The server answered, and the answer was its own fault.
class ServerFailure extends AppFailure {
  const ServerFailure({this.status, super.hint});

  final int? status;

  @override
  String get sentence => 'The service is having trouble. Try again shortly.';

  @override
  bool get retryable => true;
}

/// The request was refused because the session is not valid.
class AuthFailure extends AppFailure {
  const AuthFailure({super.hint});

  @override
  String get sentence => 'Your session has ended. Sign in again.';

  @override
  bool get retryable => false;
}

/// The person's input was refused, and they can fix it.
class ValidationFailure extends AppFailure {
  const ValidationFailure({required this.field, super.hint});

  /// The field the server complained about, when it says.
  final String? field;

  @override
  String get sentence => field == null
      ? 'Some of those details are not valid.'
      : 'The $field is not valid.';

  @override
  bool get retryable => false;
}

/// The thing is not there any more.
class NotFoundFailure extends AppFailure {
  const NotFoundFailure({super.hint});

  @override
  String get sentence => 'That item no longer exists.';

  @override
  bool get retryable => false;
}

/// Two versions of the same thing collided.
class ConflictFailure extends AppFailure {
  const ConflictFailure({super.hint});

  @override
  String get sentence =>
      'That change conflicts with a newer one. Reload and '
      'try again.';

  @override
  bool get retryable => true;
}

/// The device could not store or read what the app needed.
class StorageFailure extends AppFailure {
  const StorageFailure({this.full = false, super.hint});

  final bool full;

  @override
  String get sentence => full
      ? 'There is no space left on this device.'
      : 'The app could not save that on this device.';

  @override
  bool get retryable => !full;
}

/// The native side of the app failed.
class PlatformFailure extends AppFailure {
  const PlatformFailure({this.code, super.hint});

  /// The platform's own code, kept for the log.
  final String? code;

  @override
  String get sentence => 'That did not work on this device.';

  @override
  bool get retryable => false;
}

/// Nothing above matched, which is itself information worth logging.
class UnknownFailure extends AppFailure {
  const UnknownFailure({super.hint});

  @override
  String get sentence => 'Something went wrong. Try again.';

  @override
  bool get retryable => true;
}
