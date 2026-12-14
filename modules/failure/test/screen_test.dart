import 'package:failure/failure_mapper.dart';
import 'package:failure/screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('a server failure offers a retry', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: FailureScreen(failure: const FailureMapper().fromHttp(503)),
      ),
    );

    expect(find.textContaining('Try again shortly'), findsOneWidget);
    expect(find.text('Try again'), findsOneWidget);
  });

  testWidgets('a not-found failure offers no retry, because there is nothing '
      'to retry', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: FailureScreen(failure: const FailureMapper().fromHttp(404)),
      ),
    );

    expect(find.text('That item no longer exists.'), findsOneWidget);
    expect(find.text('Try again'), findsNothing);
  });

  testWidgets('the sentence is what is on screen, not the hint', (
    tester,
  ) async {
    final failure = const FailureMapper().fromHttp(
      500,
      body: '{"error":{"message":"NullPointerException"}}',
    );

    await tester.pumpWidget(MaterialApp(home: FailureScreen(failure: failure)));

    expect(find.textContaining('NullPointerException'), findsNothing);
  });
}
