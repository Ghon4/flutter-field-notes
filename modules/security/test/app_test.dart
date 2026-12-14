import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:security/app.dart';
import 'package:security/pin_set.dart';
import 'package:security/release_build.dart';

void main() {
  testWidgets('the screen shows both pins and the release command', (
    tester,
  ) async {
    final pins = PinSet.fromHex(current: 'a' * 64, backup: 'b' * 64);
    final release = ReleaseBuild.standard(
      appName: 'security',
      version: '1.0.0',
    );

    await tester.pumpWidget(
      MaterialApp(
        home: SecurityScreen(pins: pins, release: release),
      ),
    );

    expect(find.text('Current pin'), findsOneWidget);
    expect(find.text('aaaaaaaaaaaa'), findsOneWidget);
    expect(find.text('Backup pin'), findsOneWidget);
    expect(find.text('bbbbbbbbbbbb'), findsOneWidget);
    expect(find.text('yes'), findsOneWidget);
    expect(find.text(release.command), findsOneWidget);
  });

  testWidgets('a screen with no backup pin says a rotation breaks old builds', (
    tester,
  ) async {
    final pins = PinSet.fromHex(current: 'a' * 64);

    await tester.pumpWidget(
      MaterialApp(
        home: SecurityScreen(
          pins: pins,
          release: ReleaseBuild.standard(appName: 'security', version: '1.0.0'),
          lastSentence: 'The certificate from localhost is not the one this build expects.',
        ),
      ),
    );

    expect(find.text('no'), findsOneWidget);
    expect(
      find.textContaining('rotation breaks every old build'),
      findsOneWidget,
    );
    expect(
      find.textContaining('not the one this build expects'),
      findsOneWidget,
    );
  });
}
