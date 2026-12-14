import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:state_management/getx_rates.dart';
import 'package:state_management/rate.dart';

void main() {
  tearDown(Get.reset);

  test('loads the rates and exposes them as reactive state', () async {
    final FakeRatesRepository repository = FakeRatesRepository();
    final RatesController controller = RatesController(repository);

    await controller.load();

    expect(controller.state.value.rates, hasLength(2));
    expect(controller.state.value.error, isNull);
  });

  test('keeps the failure until the next refresh', () async {
    final RatesController controller = RatesController(
      FakeRatesRepository(failuresBeforeSuccess: 1),
    );

    await controller.load();
    expect(controller.state.value.error, isNotNull);

    await controller.load();
    expect(controller.state.value.error, isNull);
    expect(controller.state.value.rates, hasLength(2));
  });
}
