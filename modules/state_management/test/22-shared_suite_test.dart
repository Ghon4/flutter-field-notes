import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:state_management/bloc_view.dart';
import 'package:state_management/getx_view.dart';
import 'package:state_management/rate.dart';
import 'package:state_management/riverpod_view.dart';

/// One harness per framework. The test bodies below never mention a framework,
/// which is the point: the same suite runs against all three.
typedef Harness = Widget Function(FakeRatesRepository repository);

final Map<String, Harness> harnesses = <String, Harness>{
  'BLoC': (FakeRatesRepository repository) => MaterialApp(
    home: Scaffold(body: RatesBlocView(repository: repository)),
  ),
  'Riverpod': (FakeRatesRepository repository) => MaterialApp(
    home: Scaffold(body: RatesRiverpodPage(repository: repository)),
  ),
  'GetX': (FakeRatesRepository repository) => MaterialApp(
    home: Scaffold(body: RatesGetxView(repository: repository)),
  ),
};

void main() {
  tearDown(Get.reset);

  for (final MapEntry<String, Harness> entry in harnesses.entries) {
    group('${entry.key}, same suite', () {
      testWidgets('shows a spinner, then the rates', (
        WidgetTester tester,
      ) async {
        final FakeRatesRepository repository = FakeRatesRepository();
        await tester.pumpWidget(entry.value(repository));

        expect(find.byType(CircularProgressIndicator), findsOneWidget);

        await tester.pumpAndSettle();

        expect(find.text('USD'), findsOneWidget);
        expect(find.text('48.25'), findsOneWidget);
        expect(find.text('EUR'), findsOneWidget);
      });

      testWidgets('shows the failure, then recovers on retry', (
        WidgetTester tester,
      ) async {
        final FakeRatesRepository repository = FakeRatesRepository(
          failuresBeforeSuccess: 1,
        );
        await tester.pumpWidget(entry.value(repository));
        await tester.pumpAndSettle();

        expect(find.text('Try again'), findsOneWidget);
        expect(find.text('USD'), findsNothing);

        await tester.tap(find.text('Try again'));
        await tester.pumpAndSettle();

        expect(find.text('USD'), findsOneWidget);
        expect(repository.calls, 2);
      });
    });
  }
}
