import 'package:flutter/widgets.dart';

/// A widget that counts how many times it builds.
///
/// It exists so a test can say "appending a page built twelve rows" instead of
/// "appending a page felt fine". The count is the number that matters: a list
/// that rebuilds every row on every append gets slower as the list grows, and a
/// stopwatch in a test harness will not show that as clearly as the count does.
class RowProbe extends StatelessWidget {
  const RowProbe({required this.label, required this.onBuild, super.key});

  final String label;
  final void Function(String label) onBuild;

  @override
  Widget build(BuildContext context) {
    onBuild(label);
    return Text(label);
  }
}
