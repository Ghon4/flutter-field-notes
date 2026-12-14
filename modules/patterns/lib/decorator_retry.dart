/// Decorator, because retrying is not the repository's job.
///
/// Earns its place when the behaviour wraps a boundary the caller already has
/// (retry, logging, metrics) and the wrapped type is an interface the app owns.
/// Does not earn it when the wrapper has to know the wrapped type's internals,
/// which is an adapter or a rewrite wearing the same name.
abstract class Rates {
  Future<int> rateFor(String currency);
}

class RetryingRates implements Rates {
  RetryingRates(this.inner, {this.attempts = 3});

  final Rates inner;
  final int attempts;

  int calls = 0;

  @override
  Future<int> rateFor(String currency) async {
    Object? last;
    for (var attempt = 1; attempt <= attempts; attempt++) {
      calls++;
      try {
        return await inner.rateFor(currency);
      } on Exception catch (error) {
        last = error;
      }
    }
    throw RateUnavailable('$last');
  }
}

class RateUnavailable implements Exception {
  RateUnavailable(this.reason);

  final String reason;
}

/// A repository that always answers, for the demo and for tests that are not
/// about the retry.
class FixedRates implements Rates {
  FixedRates(this.value);

  final int value;

  @override
  Future<int> rateFor(String currency) async => value;
}
