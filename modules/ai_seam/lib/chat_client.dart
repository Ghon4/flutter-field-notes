import 'dart:async';
import 'dart:convert';

import 'chat_request.dart';
import 'chat_result.dart';

/// What a transport hands back: a status and a raw body. Deliberately dumb, so
/// the client owns every decision about what a status means.
class TransportResponse {
  const TransportResponse(this.status, this.body, {this.headers = const {}});

  final int status;
  final String body;
  final Map<String, String> headers;
}

/// The network, behind an interface. The tests use a transport that answers
/// with recorded payloads; the app uses an HTTP one.
abstract class Transport {
  Future<TransportResponse> post(
    Uri url,
    Map<String, Object?> body, {
    required Map<String, String> headers,
  });
}

/// A typed client for a chat completions API.
///
/// It knows four things worth knowing, and each one is a type rather than an
/// exception: a reply, a refusal, a rate limit, and a failure. Retries are
/// limited to the cases where the same request could plausibly work next time,
/// and a refusal is never one of them.
class ChatClient {
  ChatClient({
    required this.transport,
    required this.apiKey,
    this.endpoint = 'https://api.example.com/v1/chat/completions',
    this.maxAttempts = 3,
    this.backoff = const Duration(milliseconds: 200),
    Future<void> Function(Duration)? sleep,
  }) : _sleep = sleep ?? ((duration) => Future<void>.delayed(duration));

  final Transport transport;
  final String apiKey;
  final String endpoint;

  /// A 5xx or a 429 is worth this many attempts, no more.
  final int maxAttempts;

  final Duration backoff;
  final Future<void> Function(Duration) _sleep;

  Future<ChatResult> complete(ChatRequest request) async {
    final url = Uri.parse(endpoint);
    final headers = <String, String>{
      'authorization': 'Bearer $apiKey',
      'content-type': 'application/json',
    };

    for (var attempt = 1; attempt <= maxAttempts; attempt++) {
      TransportResponse response;
      try {
        response = await transport.post(
          url,
          request.toJson(),
          headers: headers,
        );
      } on Exception {
        // A dead socket is retryable: the request may never have arrived.
        if (attempt == maxAttempts) {
          return const ChatFailure('The assistant could not be reached.');
        }
        await _sleep(backoff * attempt);
        continue;
      }

      switch (response.status) {
        case 200:
          return _parse(response.body);
        case 401 || 403:
          // The key is wrong. Asking again with the same key is pointless.
          return const ChatUnauthorized();
        case 429:
          if (attempt == maxAttempts) {
            return ChatRateLimited(retryAfter: _retryAfter(response));
          }
          await _sleep(_retryAfter(response) ?? backoff * attempt);
        case >= 500:
          if (attempt == maxAttempts) {
            return ChatFailure(
              'The assistant is having trouble. Try again shortly.',
              status: response.status,
            );
          }
          await _sleep(backoff * attempt);
        default:
          // 400 and friends: the request is wrong and will stay wrong.
          return ChatFailure(
            'The assistant could not use that request.',
            status: response.status,
          );
      }
    }

    return const ChatFailure('The assistant could not be reached.');
  }

  ChatResult _parse(String body) {
    final Object? decoded;
    try {
      decoded = jsonDecode(body);
    } on FormatException {
      return const ChatFailure(
        'The assistant answered with something unreadable.',
      );
    }
    if (decoded is! Map<String, Object?>) {
      return const ChatFailure(
        'The assistant answered with something unreadable.',
      );
    }

    // The provider's error envelope can arrive with a 200 in some proxies.
    final error = decoded['error'];
    if (error is Map<String, Object?>) {
      final code = error['code'];
      if (code == 'rate_limit_exceeded') {
        return const ChatRateLimited();
      }
      return ChatFailure(
        'The assistant could not answer that request.',
        status: 200,
      );
    }

    final choices = decoded['choices'];
    if (choices is! List || choices.isEmpty) {
      return const ChatFailure('The assistant returned no answer.');
    }
    final first = choices.first;
    if (first is! Map<String, Object?>) {
      return const ChatFailure('The assistant returned no answer.');
    }

    final finishReason = first['finish_reason'] as String?;
    final message = first['message'];
    if (message is! Map<String, Object?>) {
      return const ChatFailure('The assistant returned no answer.');
    }

    // A refusal arrives in its own field on some providers and as the content
    // on others. Both mean the same thing to the app.
    final refusal = message['refusal'];
    if (refusal is String && refusal.trim().isNotEmpty) {
      return ChatRefusal(
        'The assistant declined this request.',
        finishReason: finishReason,
      );
    }

    if (finishReason == 'content_filter') {
      return const ChatRefusal(
        'The assistant stopped this answer because of its content policy.',
        finishReason: 'content_filter',
      );
    }

    final content = message['content'];
    if (content is! String || content.trim().isEmpty) {
      return const ChatFailure('The assistant returned an empty answer.');
    }

    return ChatReply(content, finishReason: finishReason);
  }

  Duration? _retryAfter(TransportResponse response) {
    final raw = response.headers['retry-after'];
    if (raw == null) {
      return null;
    }
    final seconds = int.tryParse(raw);
    return seconds == null ? null : Duration(seconds: seconds);
  }
}
