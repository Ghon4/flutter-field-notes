import 'package:dart_lab/screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('the screen shows a good parse and a refused one', (
    tester,
  ) async {
    await tester.pumpWidget(const MaterialApp(home: LabScreen()));

    expect(find.text('Record: 42 / null'), findsOneWidget);
    expect(find.text('Record: null / not a number'), findsOneWidget);
    expect(find.text('ready: 7'), findsOneWidget);
  });
}
