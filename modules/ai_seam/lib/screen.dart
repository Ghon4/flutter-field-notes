import 'package:flutter/material.dart';

import 'chat_client.dart';
import 'chat_request.dart';
import 'chat_result.dart';

/// The screen the demo runs: send a question, render whatever came back as the
/// type it is. A refusal is shown as an answer, not as an error banner.
class AiScreen extends StatefulWidget {
  const AiScreen({required this.client, super.key});

  final ChatClient client;

  @override
  State<AiScreen> createState() => _AiScreenState();
}

class _AiScreenState extends State<AiScreen> {
  String _answer = 'nothing asked yet';

  Future<void> _ask() async {
    final result = await widget.client.complete(
      const ChatRequest(
        model: 'chat-model',
        messages: <ChatMessage>[ChatMessage.user('Summarise the last order.')],
      ),
    );
    if (!mounted) {
      return;
    }
    setState(() {
      _answer = switch (result) {
        ChatReply() => result.text,
        ChatRefusal() => 'Refused: ${result.reason}',
        ChatRateLimited() => result.toString(),
        ChatUnauthorized() => result.toString(),
        ChatFailure() => result.sentence,
      };
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Assistant')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: <Widget>[
          Text(_answer),
          const SizedBox(height: 16),
          FilledButton(onPressed: _ask, child: const Text('Ask')),
        ],
      ),
    );
  }
}
