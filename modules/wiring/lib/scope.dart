import 'package:flutter/widgets.dart';

import 'rates.dart';

/// Wiring style 3: an InheritedWidget, the shape provider wraps.
///
/// What a fake costs: the fake has to be in the widget tree, so every test that
/// wants one builds a tree. In exchange, a dependency cannot outlive the screen
/// that needed it, and nothing global has to be reset.
class RatesScope extends InheritedWidget {
  const RatesScope({required this.rates, required super.child, super.key});

  final Rates rates;

  static Rates of(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<RatesScope>();
    if (scope == null) {
      throw MissingScope('no RatesScope above this widget');
    }
    return scope.rates;
  }

  @override
  bool updateShouldNotify(RatesScope oldWidget) => oldWidget.rates != rates;
}

class MissingScope extends Error {
  MissingScope(this.message);

  final String message;

  @override
  String toString() => 'MissingScope: $message';
}

/// A widget that reads its dependency from the tree.
class ScopedRateLabel extends StatelessWidget {
  const ScopedRateLabel({required this.currency, super.key});

  final String currency;

  @override
  Widget build(BuildContext context) {
    final label = RateLabel(RatesScope.of(context));
    return FutureBuilder<String>(
      future: label.labelFor(currency),
      builder: (context, snapshot) => Text(snapshot.data ?? 'loading'),
    );
  }
}
