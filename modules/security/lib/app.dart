import 'package:flutter/material.dart';

import 'pin_set.dart';
import 'release_build.dart';

/// The screen this module runs. It makes no network call: it shows the pins the
/// build carries and the command that ships it, which is the part a reader can
/// check without a server.
class SecurityScreen extends StatelessWidget {
  const SecurityScreen({
    required this.pins,
    required this.release,
    this.lastSentence,
    super.key,
  });

  final PinSet pins;
  final ReleaseBuild release;

  /// What the last pinned request said, when there was one.
  final String? lastSentence;

  @override
  Widget build(BuildContext context) {
    final rows = <(String, String)>[
      ('Current pin', pins.current.short),
      (
        'Backup pin',
        pins.backup?.short ?? 'none, so a rotation breaks every old build',
      ),
      ('Survives a rotation', pins.survivesRotation ? 'yes' : 'no'),
      ('Release command', release.command),
      ('Symbol archive', release.symbolArchive),
      if (lastSentence != null) ('Last request', lastSentence!),
    ];

    return Scaffold(
      appBar: AppBar(title: const Text('Certificate pinning')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          for (final (label, value) in rows)
            ListTile(title: Text(label), subtitle: Text(value)),
        ],
      ),
    );
  }
}
