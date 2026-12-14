import 'dart:async';

import 'package:flutter/material.dart';

import 'deep_link.dart';
import 'lifecycle_coordinator.dart';

/// The screen the demo runs: it shows the last route that arrived, and whether
/// it came before the screen was ready.
class LifecycleScreen extends StatefulWidget {
  const LifecycleScreen({required this.coordinator, super.key});

  final LifecycleCoordinator coordinator;

  @override
  State<LifecycleScreen> createState() => _LifecycleScreenState();
}

class _LifecycleScreenState extends State<LifecycleScreen> {
  StreamSubscription<DeepLink>? _subscription;
  String _route = 'nothing opened yet';

  @override
  void initState() {
    super.initState();
    _subscription = widget.coordinator.links.listen((link) {
      if (!mounted) {
        return;
      }
      setState(() => _route = link.toString());
    });
    // The screen exists, so a link that arrived during the cold start can be
    // delivered now.
    widget.coordinator.navigatorReady();
  }

  @override
  void dispose() {
    _subscription?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Field notes')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: <Widget>[
          Text('Route: $_route'),
          Text('Syncs: ${widget.coordinator.syncCount}'),
          const SizedBox(height: 16),
          FilledButton(
            onPressed: () =>
                setState(() => widget.coordinator.lifecycle(AppEvent.resumed)),
            child: const Text('Simulate a resume'),
          ),
        ],
      ),
    );
  }
}
