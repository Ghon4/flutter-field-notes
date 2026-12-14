import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:patterns/screen.dart';

void main() {
  testWidgets('the screen shows one line per pattern', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: PatternsScreen()));

    expect(find.textContaining('Strategy:'), findsOneWidget);
    expect(find.textContaining('Builder:'), findsOneWidget);
    expect(find.textContaining('Decorator:'), findsOneWidget);
    expect(find.textContaining('Adapter:'), findsOneWidget);
  });
}
