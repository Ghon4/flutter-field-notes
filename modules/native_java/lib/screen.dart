import 'package:flutter/material.dart';

import 'storage_channel.dart';

/// The screen the demo runs: one button, one typed answer.
class StorageScreen extends StatefulWidget {
  const StorageScreen({required this.channel, super.key});

  final StorageChannel channel;

  @override
  State<StorageScreen> createState() => _StorageScreenState();
}

class _StorageScreenState extends State<StorageScreen> {
  String _line = 'not read yet';

  Future<void> _read() async {
    final reading = await widget.channel.read();
    if (!mounted) {
      return;
    }
    setState(() => _line = reading.toString());
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Storage')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: <Widget>[
          Text(_line),
          const SizedBox(height: 16),
          FilledButton(onPressed: _read, child: const Text('Read storage')),
        ],
      ),
    );
  }
}
