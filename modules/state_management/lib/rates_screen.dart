import 'package:flutter/material.dart';

import 'rate.dart';

/// The screen the three frameworks share. It takes a state and a callback, so
/// the same widget tests run against BLoC, Riverpod and GetX without a change.
class RatesScreen extends StatelessWidget {
  const RatesScreen({required this.state, required this.onRefresh, super.key});

  final RatesState state;
  final VoidCallback onRefresh;

  @override
  Widget build(BuildContext context) {
    if (state.error != null) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Text(state.error!),
            const SizedBox(height: 12),
            TextButton(onPressed: onRefresh, child: const Text('Try again')),
          ],
        ),
      );
    }
    if (state.loading && state.rates.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }
    return RefreshIndicator(
      onRefresh: () async => onRefresh(),
      child: ListView.separated(
        itemCount: state.rates.length,
        separatorBuilder: (_, _) => const Divider(height: 1),
        itemBuilder: (BuildContext context, int index) {
          final Rate rate = state.rates[index];
          return ListTile(
            title: Text(rate.code),
            subtitle: Text('${rate.changePercent.toStringAsFixed(1)}% today'),
            trailing: Text(rate.egpPerUnit.toStringAsFixed(2)),
          );
        },
      ),
    );
  }
}
