import 'package:flutter/material.dart';

import 'rates.dart';
import 'scope.dart';

/// The demo screen: the same feature, wired by the tree.
class WiringScreen extends StatelessWidget {
  const WiringScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const MaterialApp(
      home: Scaffold(
        body: Center(child: ScopedRateLabel(currency: 'USD')),
      ),
    );
  }
}

/// What the app would pass at the top of the tree.
Widget appRoot({Rates? rates}) =>
    RatesScope(rates: rates ?? const LiveRates(), child: const WiringScreen());
