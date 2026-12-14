/// Adapter, for a dependency whose shape the app should not inherit.
///
/// Earns its place when the third-party API speaks in strings, nulls and
/// callbacks while the app speaks in types, and when you may replace it later.
/// Does not earn it when the adapter is a rename of every method: then the
/// dependency is the design and hiding it is theatre.
/// A legacy client, exactly as a vendor would ship it.
class LegacyRatesClient {
  String? fetch(String currency) {
    if (currency == 'USD') {
      return '{"rate":"12.40"}';
    }
    return null;
  }
}

/// The app's port.
abstract class RateSource {
  Future<double?> rateFor(String currency);
}

/// The adapter: strings and nulls in, a number or null out.
class LegacyRateSource implements RateSource {
  LegacyRateSource(this.legacy);

  final LegacyRatesClient legacy;

  @override
  Future<double?> rateFor(String currency) async {
    final raw = legacy.fetch(currency);
    if (raw == null) {
      return null;
    }
    // A malformed payload from the vendor is a null rate, not a crash in a
    // widget three layers up.
    final match = RegExp(r'"rate":"([0-9.]+)"').firstMatch(raw);
    if (match == null) {
      return null;
    }
    return double.tryParse(match.group(1)!);
  }
}
