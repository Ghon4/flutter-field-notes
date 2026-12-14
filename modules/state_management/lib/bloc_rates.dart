import 'package:flutter_bloc/flutter_bloc.dart';

import 'rate.dart';

sealed class RatesEvent {
  const RatesEvent();
}

class RatesStarted extends RatesEvent {
  const RatesStarted();
}

class RatesRefreshRequested extends RatesEvent {
  const RatesRefreshRequested();
}

class RatesBloc extends Bloc<RatesEvent, RatesState> {
  RatesBloc(this._repository) : super(const RatesState.loading()) {
    on<RatesStarted>(_load);
    on<RatesRefreshRequested>(_load);
  }

  final RatesRepository _repository;

  Future<void> _load(RatesEvent event, Emitter<RatesState> emit) async {
    emit(state.copyWith(loading: true, clearError: true));
    try {
      final List<Rate> rates = await _repository.load();
      emit(RatesState(rates: rates));
    } on Object catch (error) {
      emit(RatesState(error: error.toString()));
    }
  }
}
