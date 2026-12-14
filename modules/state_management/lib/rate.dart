/// One currency against the Egyptian pound, as the rates feature shows it.
class Rate {
  const Rate({
    required this.code,
    required this.egpPerUnit,
    required this.changePercent,
  });

  final String code;
  final double egpPerUnit;
  final double changePercent;

  bool get rising => changePercent > 0;

  @override
  String toString() => '$code ${egpPerUnit.toStringAsFixed(2)}';
}

/// What the screen needs from the outside world. One method, so a fake is a
/// six-line class rather than a mock framework.
abstract class RatesRepository {
  Future<List<Rate>> load();
}

/// The fake every test uses. It counts its calls, so a test can prove that a
/// retry actually reached the repository instead of only repainting.
class FakeRatesRepository implements RatesRepository {
  FakeRatesRepository({
    this.rates = const <Rate>[
      Rate(code: 'USD', egpPerUnit: 48.25, changePercent: 0.4),
      Rate(code: 'EUR', egpPerUnit: 52.10, changePercent: -0.2),
    ],
    this.failuresBeforeSuccess = 0,
    this.delay = Duration.zero,
  });

  final List<Rate> rates;
  int failuresBeforeSuccess;
  final Duration delay;

  int calls = 0;

  @override
  Future<List<Rate>> load() async {
    calls++;
    await Future<void>.delayed(delay);
    if (failuresBeforeSuccess > 0) {
      failuresBeforeSuccess--;
      throw const RatesUnavailable();
    }
    return rates;
  }
}

class RatesUnavailable implements Exception {
  const RatesUnavailable();

  @override
  String toString() => 'Rates are unavailable right now.';
}

/// What the screen renders. The three frameworks each own one of these and
/// hand it down; the screen itself knows nothing about any of them.
class RatesState {
  const RatesState({
    this.loading = false,
    this.rates = const <Rate>[],
    this.error,
  });

  const RatesState.loading() : this(loading: true);

  final bool loading;
  final List<Rate> rates;
  final String? error;

  RatesState copyWith({
    bool? loading,
    List<Rate>? rates,
    String? error,
    bool clearError = false,
  }) {
    return RatesState(
      loading: loading ?? this.loading,
      rates: rates ?? this.rates,
      error: clearError ? null : (error ?? this.error),
    );
  }
}
