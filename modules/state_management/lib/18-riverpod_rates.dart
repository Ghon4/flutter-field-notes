import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'rate.dart';

/// Overridden in the app and in every test, so the controller never reaches
/// for a global.
final Provider<RatesRepository> ratesRepositoryProvider =
    Provider<RatesRepository>((ref) => throw UnimplementedError());

final NotifierProvider<RatesController, RatesState> ratesControllerProvider =
    NotifierProvider<RatesController, RatesState>(RatesController.new);

class RatesController extends Notifier<RatesState> {
  @override
  RatesState build() => const RatesState.loading();

  Future<void> refresh() async {
    state = state.copyWith(loading: true, clearError: true);
    try {
      final List<Rate> rates = await ref.read(ratesRepositoryProvider).load();
      state = RatesState(rates: rates);
    } on Object catch (error) {
      state = RatesState(error: error.toString());
    }
  }
}
