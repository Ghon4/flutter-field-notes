import 'package:auth/screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('the screen refreshes once and then shows the call succeeded', (
    tester,
  ) async {
    final session = demoSession();

    await tester.pumpWidget(
      MaterialApp(
        home: AuthScreen(
          client: session.client,
          api: session.api,
          store: session.store,
        ),
      ),
    );

    await tester.tap(find.text('Call /orders'));
    await tester.pumpAndSettle();

    expect(find.text('Last call: 200 ok:/orders'), findsOneWidget);
    expect(find.text('Refreshes so far: 1'), findsOneWidget);
  });

  testWidgets('a refused session sends the user to sign in', (tester) async {
    final session = demoSession();
    session.api.refuseRefresh = true;

    await tester.pumpWidget(
      MaterialApp(
        home: AuthScreen(
          client: session.client,
          api: session.api,
          store: session.store,
        ),
      ),
    );

    await tester.tap(find.text('Call /orders'));
    await tester.pumpAndSettle();

    expect(
      find.text('Last call: Your session has ended. Sign in again.'),
      findsOneWidget,
    );
  });
}
