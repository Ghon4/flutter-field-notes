import 'package:flutter/material.dart';

import 'api.dart';
import 'auth_client.dart';
import 'token.dart';
import 'token_store.dart';

/// The screen the demo runs: one button that makes an authorized request and
/// shows what happened, including the refresh it had to do on the way.
class AuthScreen extends StatefulWidget {
  const AuthScreen({
    required this.client,
    required this.api,
    required this.store,
    super.key,
  });

  final AuthClient client;
  final FakeApi api;
  final MemoryTokenStore store;

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  String _result = 'nothing called yet';
  int _refreshes = 0;

  Future<void> _call() async {
    final before = widget.api.refreshCalls;
    try {
      final response = await widget.client.get('/orders');
      setState(() {
        _refreshes += widget.api.refreshCalls - before;
        _result = '${response.status} ${response.body}';
      });
    } on AuthException catch (error) {
      setState(() {
        _refreshes += widget.api.refreshCalls - before;
        _result = error.sentence;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Session')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: <Widget>[
          Text('Last call: $_result'),
          Text('Refreshes so far: $_refreshes'),
          const SizedBox(height: 16),
          FilledButton(onPressed: _call, child: const Text('Call /orders')),
        ],
      ),
    );
  }
}

/// Builds the demo: a token that has already expired, so the first call has to
/// refresh before it can succeed.
({AuthClient client, FakeApi api, MemoryTokenStore store}) demoSession() {
  final api = FakeApi();
  final store = MemoryTokenStore(
    TokenPair(
      access: 'stale',
      refresh: 'refresh-1',
      expiresAt: DateTime.now().subtract(const Duration(minutes: 1)),
    ),
  );
  final client = AuthClient(api: api, store: store);
  return (client: client, api: api, store: store);
}
