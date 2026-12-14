import 'package:ai_seam/chat_client.dart';
import 'package:ai_seam/chat_request.dart';
import 'package:ai_seam/chat_result.dart';
import 'package:flutter_test/flutter_test.dart';

/// Answers with the payloads it was given, in order, and records what it was
/// asked. The last payload repeats, so a test can say "always 429".
class ScriptedTransport implements Transport {
  ScriptedTransport(this.answers);

  final List<TransportResponse> answers;
  final List<Duration> slept = <Duration>[];
  int calls = 0;
  Map<String, Object?>? lastBody;
  Map<String, String>? lastHeaders;

  @override
  Future<TransportResponse> post(
    Uri url,
    Map<String, Object?> body, {
    required Map<String, String> headers,
  }) async {
    lastBody = body;
    lastHeaders = headers;
    final answer = answers[calls < answers.length ? calls : answers.length - 1];
    calls++;
    return answer;
  }
}

const _reply =
    '{"choices":[{"message":{"role":"assistant","content":"Order 4471 '
    'shipped."},"finish_reason":"stop"}]}';

const _refusal =
    '{"choices":[{"message":{"role":"assistant","content":"","refusal":"I '
    'cannot help with that."},"finish_reason":"stop"}]}';

const _filtered =
    '{"choices":[{"message":{"role":"assistant","content":""},'
    '"finish_reason":"content_filter"}]}';

ChatClient clientWith(ScriptedTransport transport, {int maxAttempts = 3}) =>
    ChatClient(
      transport: transport,
      apiKey: 'secret-key',
      maxAttempts: maxAttempts,
      sleep: (duration) async => transport.slept.add(duration),
    );

const _request = ChatRequest(
  model: 'chat-model',
  messages: <ChatMessage>[ChatMessage.user('Where is my order?')],
);

void main() {
  test('a normal answer parses into a reply', () async {
    final transport = ScriptedTransport(<TransportResponse>[
      const TransportResponse(200, _reply),
    ]);

    final result = await clientWith(transport).complete(_request);

    expect(result, isA<ChatReply>());
    expect((result as ChatReply).text, 'Order 4471 shipped.');
    expect(result.finishReason, 'stop');
  });

  test(
    'the key goes in the header and the body carries the documented fields',
    () async {
      final transport = ScriptedTransport(<TransportResponse>[
        const TransportResponse(200, _reply),
      ]);

      await clientWith(transport).complete(_request);

      expect(transport.lastHeaders?['authorization'], 'Bearer secret-key');
      expect(transport.lastBody?['model'], 'chat-model');
      expect(transport.lastBody?['max_tokens'], 256);
      expect(transport.lastBody?['messages'], <Map<String, String>>[
        <String, String>{'role': 'user', 'content': 'Where is my order?'},
      ]);
      expect(transport.lastBody.toString(), isNot(contains('secret-key')));
    },
  );

  test('a refusal is an answer, and is never retried', () async {
    final transport = ScriptedTransport(<TransportResponse>[
      const TransportResponse(200, _refusal),
    ]);

    final result = await clientWith(transport).complete(_request);

    expect(result, isA<ChatRefusal>());
    expect((result as ChatRefusal).reason, contains('declined'));
    expect(transport.calls, 1);
    expect(transport.slept, isEmpty);
  });

  test('a content filter stop is a refusal too', () async {
    final transport = ScriptedTransport(<TransportResponse>[
      const TransportResponse(200, _filtered),
    ]);

    final result = await clientWith(transport).complete(_request);

    expect(result, isA<ChatRefusal>());
    expect((result as ChatRefusal).finishReason, 'content_filter');
  });

  test(
    'a response with no choices is a failure with a sentence, not a crash',
    () async {
      final transport = ScriptedTransport(<TransportResponse>[
        const TransportResponse(200, '{"choices":[]}'),
      ]);

      final result = await clientWith(transport).complete(_request);

      expect(result, isA<ChatFailure>());
      expect((result as ChatFailure).sentence, isNotEmpty);
    },
  );

  test('a body that is not JSON is a failure', () async {
    final transport = ScriptedTransport(<TransportResponse>[
      const TransportResponse(200, '<html>gateway</html>'),
    ]);

    expect(await clientWith(transport).complete(_request), isA<ChatFailure>());
  });

  test('a wrong key is not retried', () async {
    final transport = ScriptedTransport(<TransportResponse>[
      const TransportResponse(401, '{"error":{"code":"invalid_api_key"}}'),
    ]);

    final result = await clientWith(transport).complete(_request);

    expect(result, isA<ChatUnauthorized>());
    expect(transport.calls, 1);
  });

  test('a 429 is retried once and then succeeds', () async {
    final transport = ScriptedTransport(<TransportResponse>[
      const TransportResponse(
        429,
        '{}',
        headers: <String, String>{'retry-after': '2'},
      ),
      const TransportResponse(200, _reply),
    ]);

    final result = await clientWith(transport).complete(_request);

    expect(result, isA<ChatReply>());
    expect(transport.calls, 2);
    expect(transport.slept.single, const Duration(seconds: 2));
  });

  test('a 429 that never clears becomes a rate limit, not a failure', () async {
    final transport = ScriptedTransport(<TransportResponse>[
      const TransportResponse(429, '{}'),
    ]);

    final result = await clientWith(
      transport,
      maxAttempts: 2,
    ).complete(_request);

    expect(result, isA<ChatRateLimited>());
    expect(transport.calls, 2);
  });

  test('a 500 that never clears carries the status', () async {
    final transport = ScriptedTransport(<TransportResponse>[
      const TransportResponse(500, ''),
    ]);

    final result = await clientWith(
      transport,
      maxAttempts: 2,
    ).complete(_request);

    expect(result, isA<ChatFailure>());
    expect((result as ChatFailure).status, 500);
    expect(transport.calls, 2);
  });

  test(
    'a dead socket is retried, because the request may never have arrived',
    () async {
      final transport = ThrowingTransport();
      final client = ChatClient(
        transport: transport,
        apiKey: 'secret-key',
        maxAttempts: 2,
        sleep: (_) async {},
      );

      final result = await client.complete(_request);

      expect(result, isA<ChatFailure>());
      expect(transport.calls, 2);
    },
  );

  test(
    'a 200 carrying the provider error envelope is not read as a reply',
    () async {
      final transport = ScriptedTransport(<TransportResponse>[
        const TransportResponse(
          200,
          '{"error":{"code":"rate_limit_exceeded"}}',
        ),
      ]);

      expect(
        await clientWith(transport).complete(_request),
        isA<ChatRateLimited>(),
      );
    },
  );
}

class ThrowingTransport implements Transport {
  int calls = 0;

  @override
  Future<TransportResponse> post(
    Uri url,
    Map<String, Object?> body, {
    required Map<String, String> headers,
  }) async {
    calls++;
    throw const SocketLikeFailure();
  }
}

class SocketLikeFailure implements Exception {
  const SocketLikeFailure();
}
