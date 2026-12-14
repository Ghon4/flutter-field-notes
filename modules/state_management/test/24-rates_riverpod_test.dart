import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:state_management/rate.dart';
import 'package:state_management/riverpod_rates.dart';

void main() {
  test('loads the rates through the overridden repository', () async {
    final FakeRatesRepository repository = FakeRatesRepository();
    final ProviderContainer container = ProviderContainer(
      overrides: [ratesRepositoryProvider.overrideWithValue(repository)],
    );
    addTearDown(container.dispose);

    await container.read(ratesControllerProvider.notifier).refresh();

    expect(container.read(ratesControllerProvider).rates, hasLength(2));
    expect(repository.calls, greaterThanOrEqualTo(1));
  });

  test('surfaces a failure as a message', () async {
    final ProviderContainer container = ProviderContainer(
      overrides: [
        ratesRepositoryProvider.overrideWithValue(
          FakeRatesRepository(failuresBeforeSuccess: 1),
        ),
      ],
    );
    addTearDown(container.dispose);

    await container.read(ratesControllerProvider.notifier).refresh();

    expect(container.read(ratesControllerProvider).error, isNotNull);
  });
}
