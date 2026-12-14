import 'package:flutter_test/flutter_test.dart';
import 'package:security/release_build.dart';

void main() {
  test('the command obfuscates and splits the debug info', () {
    final release = ReleaseBuild.standard(
      appName: 'field_notes',
      version: '1.0.0',
    );

    expect(release.args, contains('--obfuscate'));
    expect(
      release.args,
      contains('--split-debug-info=build/symbols/field_notes/1.0.0'),
    );
    expect(release.command, startsWith('flutter build apk --release'));
  });

  test(
    'the symbols are versioned, so two builds cannot overwrite each other',
    () {
      final first = ReleaseBuild.standard(
        appName: 'field_notes',
        version: '1.0.0',
      );
      final second = ReleaseBuild.standard(
        appName: 'field_notes',
        version: '1.1.0',
      );

      expect(first.symbolDirectory, isNot(second.symbolDirectory));
      expect(first.symbolArchive, isNot(second.symbolArchive));
    },
  );

  test('a symbol directory outside build/ is refused', () {
    expect(
      () => ReleaseBuild(
        appName: 'field_notes',
        version: '1.0.0',
        symbolDirectory: 'symbols/1.0.0',
      ),
      throwsArgumentError,
      reason: 'symbols under the repo would be committed with the source',
    );
  });

  test('an empty version is refused', () {
    expect(
      () => ReleaseBuild.standard(appName: 'field_notes', version: '  '),
      throwsArgumentError,
    );
  });

  test('an app name that is not a safe path is refused', () {
    expect(
      () => ReleaseBuild.standard(appName: 'Field Notes', version: '1.0.0'),
      throwsArgumentError,
    );
  });
}
