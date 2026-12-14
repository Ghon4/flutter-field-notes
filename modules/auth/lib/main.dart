import 'package:flutter/material.dart';

import 'screen.dart';

/// The demo app: an expired access token and a live refresh token, so the first
/// call refreshes once, rotates the pair, and then succeeds.
void main() {
  final session = demoSession();
  runApp(
    MaterialApp(
      home: AuthScreen(
        client: session.client,
        api: session.api,
        store: session.store,
      ),
    ),
  );
}
