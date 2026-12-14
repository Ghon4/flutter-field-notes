import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:state_management/bloc_rates.dart';
import 'package:state_management/rate.dart';

void main() {
  blocTest<RatesBloc, RatesState>(
    'goes loading, then holds the rates',
    build: () => RatesBloc(FakeRatesRepository()),
    act: (RatesBloc bloc) => bloc.add(const RatesStarted()),
    wait: const Duration(milliseconds: 30),
    expect: () => <Matcher>[
      isA<RatesState>().having((RatesState s) => s.loading, 'loading', true),
      isA<RatesState>()
          .having((RatesState s) => s.rates, 'rates', hasLength(2))
          .having((RatesState s) => s.error, 'error', isNull),
    ],
  );

  blocTest<RatesBloc, RatesState>(
    'reports the failure instead of an empty list',
    build: () => RatesBloc(FakeRatesRepository(failuresBeforeSuccess: 1)),
    act: (RatesBloc bloc) => bloc.add(const RatesStarted()),
    wait: const Duration(milliseconds: 30),
    expect: () => <Matcher>[
      isA<RatesState>().having((RatesState s) => s.loading, 'loading', true),
      isA<RatesState>()
          .having((RatesState s) => s.error, 'error', isNotNull)
          .having((RatesState s) => s.rates, 'rates', isEmpty),
    ],
  );
}
