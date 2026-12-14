/// The one dependency the feature has.
abstract class Rates {
  Future<int> rateFor(String currency);
}

/// The real one. In this module it is a constant: the point is the wiring, not
/// the network.
class LiveRates implements Rates {
  const LiveRates();

  @override
  Future<int> rateFor(String currency) async => 1240;
}

/// The fake every wiring style has to be able to accept.
class FakeRates implements Rates {
  FakeRates(this.answer);

  final int answer;

  int calls = 0;

  @override
  Future<int> rateFor(String currency) async {
    calls++;
    return answer;
  }
}

/// The feature itself. It takes its dependency in the constructor, which is the
/// only reason the three wiring styles can be compared at all.
class RateLabel {
  const RateLabel(this.rates);

  final Rates rates;

  Future<String> labelFor(String currency) async {
    final rate = await rates.rateFor(currency);
    return '$currency ${(rate / 100).toStringAsFixed(2)}';
  }
}
