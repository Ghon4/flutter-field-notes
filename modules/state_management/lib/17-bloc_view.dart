import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'rate.dart';
import 'rates_screen.dart';
import 'bloc_rates.dart';

/// The adapter. Everything above this line is framework free; this file is the
/// only place that knows BLoC exists.
class RatesBlocView extends StatelessWidget {
  const RatesBlocView({required this.repository, super.key});

  final RatesRepository repository;

  @override
  Widget build(BuildContext context) {
    return BlocProvider<RatesBloc>(
      create: (_) => RatesBloc(repository)..add(const RatesStarted()),
      child: BlocBuilder<RatesBloc, RatesState>(
        builder: (BuildContext context, RatesState state) {
          return RatesScreen(
            state: state,
            onRefresh: () =>
                context.read<RatesBloc>().add(const RatesRefreshRequested()),
          );
        },
      ),
    );
  }
}
