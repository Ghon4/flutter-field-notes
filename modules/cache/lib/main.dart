import 'package:flutter/material.dart';

import 'cache.dart';
import 'disk_store.dart';
import 'screen.dart';

/// The demo app. The loader fails on purpose after the first call, so a read
/// past the TTL shows the stale answer instead of an error screen.
void main() {
  final cache = Cache(disk: MemoryDiskStore());
  var calls = 0;
  Future<String> load() async {
    calls++;
    if (calls > 1) {
      throw Exception('no network');
    }
    return 'USD 12.40';
  }

  runApp(
    MaterialApp(
      home: CacheScreen(cache: cache, load: load),
    ),
  );
}
