/// The release command, as a value instead of a line in a document.
///
/// Obfuscation is only half a decision. The other half is where the symbols go:
/// a build that renames everything and then loses the mapping has traded a
/// readable binary for a stack trace nobody can read, which is worse than
/// either. So the symbol directory is required, versioned, and refused unless
/// it sits under `build/`.
class ReleaseBuild {
  ReleaseBuild({
    required this.appName,
    required this.version,
    required String symbolDirectory,
  }) : symbolDirectory = _checkedSymbolDirectory(symbolDirectory) {
    if (!RegExp(r'^[a-z0-9_]+$').hasMatch(appName)) {
      throw ArgumentError.value(
        appName,
        'appName',
        'lowercase letters, digits and underscores only, because this name becomes a path',
      );
    }
    if (version.trim().isEmpty) {
      throw ArgumentError.value(
        version,
        'version',
        'two builds of different versions must not write to the same symbol directory',
      );
    }
  }

  /// The usual shape: symbols per app and per version, under build/.
  ReleaseBuild.standard({required String appName, required String version})
    : this(
        appName: appName,
        version: version,
        symbolDirectory: 'build/symbols/$appName/$version',
      );

  final String appName;
  final String version;

  /// Where the obfuscation map is written. Never inside the repo proper.
  final String symbolDirectory;

  /// What `flutter` is called with.
  List<String> get args => <String>[
    'build',
    'apk',
    '--release',
    '--obfuscate',
    '--split-debug-info=$symbolDirectory',
  ];

  /// The whole command, for a script or a README.
  String get command => 'flutter ${args.join(' ')}';

  /// The archive a CI job uploads, named so two builds cannot collide.
  String get symbolArchive => 'symbols-$appName-$version';

  static String _checkedSymbolDirectory(String path) {
    final normalised = path.replaceAll(r'\', '/').replaceAll(RegExp('/+'), '/');
    if (!normalised.startsWith('build/') || normalised.endsWith('/')) {
      throw ArgumentError.value(
        path,
        'symbolDirectory',
        'must be a directory under build/, so the map cannot be committed',
      );
    }
    return normalised;
  }
}
