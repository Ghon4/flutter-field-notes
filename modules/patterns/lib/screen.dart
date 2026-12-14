import 'package:flutter/material.dart';

import 'adapter_legacy.dart';
import 'builder_query.dart';
import 'decorator_retry.dart';
import 'strategy_pricing.dart';

/// The screen the demo runs: each pattern's result on one line, so the four
/// decisions are visible in one place.
class PatternsScreen extends StatelessWidget {
  const PatternsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final total = discountFor('TEN').applyTo(2000);
    final query = SearchQuery.build(text: ' coffee ', onlyInStock: true);
    return Scaffold(
      appBar: AppBar(title: const Text('Patterns')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: <Widget>[
          Text('Strategy: 2000 cents with TEN off is $total cents'),
          Text('Builder: ${query.toQueryParameters()}'),
          Text('Decorator: ${RetryingRates(FixedRates(1240)).runtimeType}'),
          Text('Adapter: ${LegacyRateSource(LegacyRatesClient()).runtimeType}'),
        ],
      ),
    );
  }
}
