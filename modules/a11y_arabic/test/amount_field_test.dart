import 'package:a11y_arabic/amount_field.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('typing Arabic-Indic digits reports the ASCII number', (
    tester,
  ) async {
    final controller = TextEditingController();
    num? received;

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: AmountField(
            controller: controller,
            onChanged: (value) => received = value,
          ),
        ),
      ),
    );

    await tester.enterText(find.byType(TextField), '٧٥٠');

    expect(received, 750);
    // The field keeps the user's own digits on screen.
    expect(controller.text, '٧٥٠');
  });

  testWidgets('an amount with Arabic separators reports one number', (
    tester,
  ) async {
    final controller = TextEditingController();
    num? received;

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: AmountField(
            controller: controller,
            onChanged: (value) => received = value,
          ),
        ),
      ),
    );

    await tester.enterText(find.byType(TextField), '١٬٢٣٤٫٥');

    expect(received, 1234.5);
  });

  testWidgets('letters never reach the field', (tester) async {
    final controller = TextEditingController();
    num? received;

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: AmountField(
            controller: controller,
            onChanged: (value) => received = value,
          ),
        ),
      ),
    );

    await tester.enterText(find.byType(TextField), '12abc3');

    expect(controller.text, '123');
    expect(received, 123);
  });

  testWidgets('the field reads right to left', (tester) async {
    final controller = TextEditingController();

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: AmountField(controller: controller, onChanged: (_) {}),
        ),
      ),
    );

    final field = tester.widget<TextField>(find.byType(TextField));
    expect(field.textDirection, TextDirection.rtl);
  });
}
