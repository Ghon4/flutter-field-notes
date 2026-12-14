import 'package:get/get.dart';

import 'rate.dart';

class RatesController extends GetxController {
  RatesController(this._repository);

  final RatesRepository _repository;

  final Rx<RatesState> state = const RatesState.loading().obs;

  @override
  void onInit() {
    super.onInit();
    load();
  }

  Future<void> load() async {
    state.value = state.value.copyWith(loading: true, clearError: true);
    try {
      final List<Rate> rates = await _repository.load();
      state.value = RatesState(rates: rates);
    } on Object catch (error) {
      state.value = RatesState(error: error.toString());
    }
    // GetBuilder rebuilds on update(), not on an Rx change, so the screen would
    // stay on the spinner without this line.
    update();
  }
}
