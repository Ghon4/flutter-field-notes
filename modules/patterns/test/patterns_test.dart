import 'package:flutter_test/flutter_test.dart';
import 'package:patterns/adapter_legacy.dart';
import 'package:patterns/builder_query.dart';
import 'package:patterns/decorator_retry.dart';
import 'package:patterns/strategy_pricing.dart';

/// A repository that fails a given number of times before it answers.
class FlakyRates implements Rates {
  FlakyRates({required this.failures});

  int failures;

  @override
  Future<int> rateFor(String currency) async {
    if (failures > 0) {
      failures--;
      throw RateUnavailable('flaky');
    }
    return 1240;
  }
}

void main() {
  group('strategy', () {
    test('each discount rule is its own object and its own test', () {
      expect(const NoDiscount().applyTo(2000), 2000);
      expect(const PercentOff(10).applyTo(2000), 1800);
      expect(const FixedOff(500).applyTo(2000), 1500);
    });

    test('a discount never takes the total below zero', () {
      expect(const FixedOff(5000).applyTo(2000), 0);
    });

    test('the code decides the rule in one place', () {
      expect(discountFor('HALF').applyTo(2000), 1000);
      expect(discountFor('NOPE').applyTo(2000), 2000);
      expect(discountFor(null).applyTo(2000), 2000);
    });
  });

  group('decorator', () {
    test(
      'a failing repository is retried by the wrapper, not by the caller',
      () async {
        final inner = FlakyRates(failures: 2);
        final rates = RetryingRates(inner, attempts: 3);

        expect(await rates.rateFor('USD'), 1240);
        expect(rates.calls, 3);
      },
    );

    test('the wrapper gives up after its attempts and says so', () async {
      final rates = RetryingRates(FlakyRates(failures: 99), attempts: 2);

      await expectLater(rates.rateFor('USD'), throwsA(isA<RateUnavailable>()));
      expect(rates.calls, 2);
    });

    test('the wrapper is the same type as the thing it wraps', () {
      final Rates rates = RetryingRates(FixedRates(1));

      expect(rates, isA<Rates>());
    });
  });

  group('adapter', () {
    test('a vendor payload becomes a number', () async {
      final source = LegacyRateSource(LegacyRatesClient());

      expect(await source.rateFor('USD'), 12.40);
    });

    test(
      'a vendor that has nothing for this currency is a null, not a crash',
      () async {
        final source = LegacyRateSource(LegacyRatesClient());

        expect(await source.rateFor('XYZ'), isNull);
      },
    );
  });

  group('builder', () {
    test('a query carries only the parts that were set', () {
      final query = SearchQuery.build(text: 'coffee', onlyInStock: true);

      expect(query.toQueryParameters(), <String, String>{
        'q': 'coffee',
        'limit': '20',
        'stock': 'in',
      });
    });

    test('text is trimmed, and an empty search is refused at the door', () {
      expect(SearchQuery.build(text: '  coffee  ').text, 'coffee');
      expect(() => SearchQuery.build(text: '   '), throwsArgumentError);
    });

    test('a limit outside the range is refused before the request exists', () {
      expect(
        () => SearchQuery.build(text: 'coffee', limit: 0),
        throwsArgumentError,
      );
      expect(
        () => SearchQuery.build(text: 'coffee', limit: 101),
        throwsArgumentError,
      );
      expect(SearchQuery.build(text: 'coffee', limit: 100).limit, 100);
    });
  });
}
