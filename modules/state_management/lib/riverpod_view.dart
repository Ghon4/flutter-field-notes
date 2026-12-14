import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'rate.dart';
import 'rates_screen.dart';
import 'riverpod_rates.dart';

class RatesRiverpodView extends ConsumerStatefulWidget {
  const RatesRiverpodView({required this.repository, super.key});

  final RatesRepository repository;

  @override
  ConsumerState<RatesRiverpodView> createState() => _RatesRiverpodViewState();
}

class _RatesRiverpodViewState extends ConsumerState<RatesRiverpodView> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        ref.read(ratesControllerProvider.notifier).refresh();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final RatesState state = ref.watch(ratesControllerProvider);
    return RatesScreen(
      state: state,
      onRefresh: ref.read(ratesControllerProvider.notifier).refresh,
    );
  }
}

/// Wraps the view in the scope the controller needs, with the repository the
/// caller supplies. The app and the tests both go through here.
class RatesRiverpodPage extends StatelessWidget {
  const RatesRiverpodPage({required this.repository, super.key});

  final RatesRepository repository;

  @override
  Widget build(BuildContext context) {
    return ProviderScope(
      overrides: [ratesRepositoryProvider.overrideWithValue(repository)],
      child: RatesRiverpodView(repository: repository),
    );
  }
}
