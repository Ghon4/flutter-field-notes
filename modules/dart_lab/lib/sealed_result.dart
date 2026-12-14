/// Sealed classes, for the switch the compiler will not let you leave half
/// finished.
///
/// The failure it prevents: adding a variant to a result type and forgetting one
/// `switch`, which then falls through to a default branch and shows the wrong
/// message.
sealed class Fetch<T> {
  const Fetch();
}

class Ready<T> extends Fetch<T> {
  const Ready(this.value);

  final T value;
}

class Loading<T> extends Fetch<T> {
  const Loading(this.previous);

  /// What was on screen before, so the UI does not flash empty.
  final T? previous;
}

class Failed<T> extends Fetch<T> {
  const Failed(this.sentence);

  final String sentence;
}

/// No `default`: adding a variant breaks this function at compile time, which
/// is the whole point of the keyword.
String describe<T>(Fetch<T> fetch) => switch (fetch) {
  Ready<T>(:final value) => 'ready: $value',
  Loading<T>(:final previous) =>
    previous == null ? 'loading' : 'loading, showing $previous',
  Failed<T>(:final sentence) => 'failed: $sentence',
};
