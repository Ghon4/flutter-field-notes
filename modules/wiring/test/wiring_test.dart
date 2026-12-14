import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wiring/composition_root.dart';
import 'package:wiring/locator.dart';
import 'package:wiring/rates.dart';
import 'package:wiring/scope.dart';

void main() {
  group('plain constructors', () {
    test('a fake costs nothing global', () async {
      final fake = FakeRates(500);

      final label = await buildRateLabel(rates: fake).labelFor('USD');

      expect(label, 'USD 5.00');
      expect(fake.calls, 1);
    });

    test(
      'two tests cannot leak into each other, because there is nowhere to leak',
      () async {
        final first = FakeRates(100);
        final second = FakeRates(200);

        expect(await buildRateLabel(rates: first).labelFor('USD'), 'USD 1.00');
        expect(await buildRateLabel(rates: second).labelFor('USD'), 'USD 2.00');
      },
    );
  });

  group('service locator', () {
    test('a fake costs one registration', () async {
      final locator = Locator()..register<Rates>(FakeRates(700));
      addTearDown(locator.reset);

      final label = await RateLabel(locator.get<Rates>()).labelFor('USD');

      expect(label, 'USD 7.00');
      expect(locator.registrations, 1);
    });

    test(
      'without a reset the next test inherits the fake, which is the cost',
      () async {
        final locator = Locator()..register<Rates>(FakeRates(700));

        // A second "test" that forgets to reset.
        expect(
          await RateLabel(locator.get<Rates>()).labelFor('USD'),
          'USD 7.00',
        );

        locator.reset();
        expect(
          () => locator.get<Rates>(),
          throwsA(isA<UnregisteredDependency>()),
        );
      },
    );

    test('an unregistered dependency is a typed error, not a null', () {
      expect(
        () => Locator().get<Rates>(),
        throwsA(isA<UnregisteredDependency>()),
      );
    });
  });

  group('scope', () {
    testWidgets('a fake costs a widget in the tree', (tester) async {
      await tester.pumpWidget(
        RatesScope(
          rates: FakeRates(900),
          child: const MaterialApp(
            home: Scaffold(body: ScopedRateLabel(currency: 'USD')),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('USD 9.00'), findsOneWidget);
    });

    testWidgets('without the scope the failure is immediate and named', (
      tester,
    ) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(body: ScopedRateLabel(currency: 'USD')),
        ),
      );

      expect(tester.takeException(), isA<MissingScope>());
    });
  });

  test('all three styles produce the same label, which is the point', () async {
    final fake = FakeRates(1240);

    final plain = await buildRateLabel(rates: fake).labelFor('USD');
    final locator = Locator()..register<Rates>(fake);
    final located = await RateLabel(locator.get<Rates>()).labelFor('USD');
    final direct = await RateLabel(fake).labelFor('USD');

    expect(plain, direct);
    expect(located, direct);
  });
}
