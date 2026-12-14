import 'package:flutter/material.dart';

import 'outbox.dart';
import 'outbox_store.dart';
import 'screen.dart';
import 'simulated_server.dart';

/// The demo app: a memory queue and a server that applies the first write and
/// then drops the connection, so the first sync leaves a change waiting and the
/// second one clears it without applying it twice.
void main() {
  final outbox = Outbox(
    store: MemoryOutboxStore(),
    sender: SimulatedServer(failuresBeforeAnswer: 1),
  );
  runApp(MaterialApp(home: OfflineScreen(outbox: outbox)));
}
