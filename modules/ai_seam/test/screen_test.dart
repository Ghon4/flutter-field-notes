import 'package:ai_seam/chat_client.dart';
import 'package:ai_seam/screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

class Answering implements Transport {
  const Answering(this.response);

  final TransportResponse response;

  @override
  Future<TransportResponse> post(
    Uri url,
    Map<String, Object?> body, {
    required Map<String, String> headers,
  }) async => response;
}

void main() {
  testWidgets('a refusal is shown as an answer, not as an error', (
    tester,
  ) async {
    const refusal =
        '{"choices":[{"message":{"content":"","refusal":"no"},'
        '"finish_reason":"stop"}]}';
    final client = ChatClient(
      transport: const Answering(TransportResponse(200, refusal)),
      apiKey: 'k',
      sleep: (_) async {},
    );

    await tester.pumpWidget(MaterialApp(home: AiScreen(client: client)));
    await tester.tap(find.text('Ask'));
    await tester.pumpAndSettle();

    expect(
      find.text('Refused: The assistant declined this request.'),
      findsOneWidget,
    );
  });
}
