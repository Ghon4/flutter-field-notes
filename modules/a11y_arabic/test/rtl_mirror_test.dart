import 'package:a11y_arabic/amount_row.dart';
import 'package:a11y_arabic/directional_arrow.dart';
import 'package:a11y_arabic/screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('the next arrow points right in a left-to-right layout and left '
      'in a right-to-left one', (tester) async {
    await tester.pumpWidget(
      const Directionality(
        textDirection: TextDirection.ltr,
        child: DirectionalArrow(),
      ),
    );
    expect(find.byIcon(Icons.arrow_forward), findsOneWidget);

    await tester.pumpWidget(
      const Directionality(
        textDirection: TextDirection.rtl,
        child: DirectionalArrow(),
      ),
    );
    expect(find.byIcon(Icons.arrow_back), findsOneWidget);
    expect(find.byIcon(Icons.arrow_forward), findsNothing);
  });

  testWidgets('the row puts its icon on the reading side in both directions', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Directionality(
          textDirection: TextDirection.ltr,
          child: Scaffold(body: AmountRow(label: 'Balance', amount: 1234.5)),
        ),
      ),
    );
    final ltrIcon = tester.getCenter(find.byIcon(Icons.arrow_forward));
    final ltrLabel = tester.getCenter(find.text('Balance'));
    expect(ltrIcon.dx, lessThan(ltrLabel.dx));

    await tester.pumpWidget(
      const MaterialApp(
        home: Directionality(
          textDirection: TextDirection.rtl,
          child: Scaffold(body: AmountRow(label: 'الرصيد', amount: 1234.5)),
        ),
      ),
    );
    final rtlIcon = tester.getCenter(find.byIcon(Icons.arrow_back));
    final rtlLabel = tester.getCenter(find.text('الرصيد'));
    expect(rtlIcon.dx, greaterThan(rtlLabel.dx));
  });

  testWidgets('the amount is written in Arabic-Indic digits', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(body: AmountRow(label: 'Balance', amount: 1234.5)),
      ),
    );

    expect(find.text('١٢٣٤.٥٠'), findsOneWidget);
  });

  testWidgets('an app set to Arabic mirrors without being told to', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('ar'),
        supportedLocales: const <Locale>[Locale('ar'), Locale('en')],
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        home: const A11yScreen(),
      ),
    );
    await tester.pumpAndSettle();

    final field = tester.widget<TextField>(find.byType(TextField));
    final row = tester.getCenter(find.byIcon(Icons.arrow_forward));
    final label = tester.getCenter(find.text('الرصيد'));

    expect(field.textDirection, TextDirection.rtl);
    expect(row.dx, greaterThan(label.dx));
  });

  testWidgets('typing Arabic digits on the screen shows the number the app '
      'received', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('ar'),
        supportedLocales: const <Locale>[Locale('ar'), Locale('en')],
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        home: const A11yScreen(),
      ),
    );

    await tester.enterText(find.byType(TextField), '٢٥٠');
    await tester.pump();

    expect(find.text('The app received: 250'), findsOneWidget);
  });
}
