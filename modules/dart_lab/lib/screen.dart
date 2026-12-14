import 'package:flutter/material.dart';

import 'record_parse.dart';
import 'sealed_result.dart';

/// The screen the demo runs: the record parse and the sealed result, which are
/// the two that show up in UI code every day.
class LabScreen extends StatelessWidget {
  const LabScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final parsed = parseQuantity('42');
    final bad = parseQuantity('4x');
    return Scaffold(
      appBar: AppBar(title: const Text('Dart lab')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: <Widget>[
          Text('Record: ${parsed.value} / ${parsed.error}'),
          Text('Record: ${bad.value} / ${bad.error}'),
          Text(describe(const Ready<int>(7))),
          Text(describe(const Loading<int>(5))),
          Text(describe(const Failed<int>('offline'))),
        ],
      ),
    );
  }
}
