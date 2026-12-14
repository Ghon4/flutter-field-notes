import 'package:flutter/material.dart';

import 'cache.dart';

/// The screen the demo runs: one button that reads through the cache and says
/// where the value came from.
class CacheScreen extends StatefulWidget {
  const CacheScreen({required this.cache, required this.load, super.key});

  final Cache cache;
  final Loader load;

  @override
  State<CacheScreen> createState() => _CacheScreenState();
}

class _CacheScreenState extends State<CacheScreen> {
  String _line = 'nothing read yet';

  Future<void> _read() async {
    final read = await widget.cache.read('rates', widget.load);
    if (!mounted) {
      return;
    }
    setState(() {
      _line = switch (read) {
        CacheHit() => '${read.value} (from ${read.source.name})',
        CacheStale() =>
          '${read.value} (saved ${read.age.inMinutes} min ago, '
              'could not refresh)',
        CacheMiss() => 'nothing saved and nothing loaded',
      };
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Cache')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: <Widget>[
          Text(_line),
          const SizedBox(height: 16),
          FilledButton(onPressed: _read, child: const Text('Read rates')),
        ],
      ),
    );
  }
}
