import 'package:flutter/material.dart';

import 'mutation.dart';
import 'outbox.dart';

/// The screen the demo runs: what is waiting, what failed, and a button that
/// tries again. It shows the two numbers the outbox exists to keep honest.
class OfflineScreen extends StatefulWidget {
  const OfflineScreen({required this.outbox, super.key});

  final Outbox outbox;

  @override
  State<OfflineScreen> createState() => _OfflineScreenState();
}

class _OfflineScreenState extends State<OfflineScreen> {
  int _waiting = 0;
  int _dead = 0;
  String _lastReport = 'nothing sent yet';

  @override
  void initState() {
    super.initState();
    _refresh();
  }

  Future<void> _refresh() async {
    final pending = await widget.outbox.pending();
    final dead = await widget.outbox.deadLetter();
    if (!mounted) {
      return;
    }
    setState(() {
      _waiting = pending.length;
      _dead = dead.length;
    });
  }

  Future<void> _add() async {
    await widget.outbox.enqueue(
      Mutation.create(endpoint: '/orders', body: '{"item":"coffee"}'),
    );
    await _refresh();
  }

  Future<void> _sync() async {
    final report = await widget.outbox.flush();
    await _refresh();
    if (!mounted) {
      return;
    }
    setState(() => _lastReport = report.toString());
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Outbox')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: <Widget>[
          Text('$_waiting changes waiting'),
          Text('$_dead in the dead letter'),
          const SizedBox(height: 8),
          Text('Last sync: $_lastReport'),
          const SizedBox(height: 16),
          FilledButton(onPressed: _add, child: const Text('Add a change')),
          const SizedBox(height: 8),
          OutlinedButton(onPressed: _sync, child: const Text('Sync now')),
        ],
      ),
    );
  }
}
