import 'package:flutter/material.dart';

import 'chat_client.dart';
import 'screen.dart';

/// The demo app. There is no key here on purpose: this module is about the
/// shape of the answers, and a key in a repo is a different lesson.
void main() {
  runApp(
    MaterialApp(
      home: AiScreen(
        client: ChatClient(transport: _NoTransport(), apiKey: 'not-a-real-key'),
      ),
    ),
  );
}

/// Answers the way an unreachable provider does, so the demo shows the failure
/// path instead of pretending to be a real client.
class _NoTransport implements Transport {
  @override
  Future<TransportResponse> post(
    Uri url,
    Map<String, Object?> body, {
    required Map<String, String> headers,
  }) async => const TransportResponse(503, '');
}
