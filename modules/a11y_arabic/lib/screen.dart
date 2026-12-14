import 'package:flutter/material.dart';

import 'amount_field.dart';
import 'amount_row.dart';
import 'directional_arrow.dart';

/// The screen this module runs: a field that takes Arabic digits and shows what
/// the app actually received, and a row that mirrors with the direction.
class A11yScreen extends StatefulWidget {
  const A11yScreen({super.key});

  @override
  State<A11yScreen> createState() => _A11yScreenState();
}

class _A11yScreenState extends State<A11yScreen> {
  final _controller = TextEditingController();
  num? _amount;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('الأرقام والاتجاه'),
        leading: const DirectionalArrow(forward: false),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: <Widget>[
          AmountField(
            controller: _controller,
            label: 'المبلغ',
            onChanged: (value) => setState(() => _amount = value),
          ),
          const SizedBox(height: 16),
          Text('The app received: ${_amount ?? 'nothing it can use'}'),
          const SizedBox(height: 24),
          AmountRow(label: 'الرصيد', amount: _amount ?? 0),
        ],
      ),
    );
  }
}
