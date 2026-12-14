/// What the app sends. One shape, encoded once, so a test can assert the body
/// the API actually receives instead of trusting a map built inline.
class ChatRequest {
  const ChatRequest({
    required this.model,
    required this.messages,
    this.maxTokens = 256,
    this.temperature = 0.2,
  });

  final String model;
  final List<ChatMessage> messages;
  final int maxTokens;
  final double temperature;

  Map<String, Object?> toJson() => <String, Object?>{
    'model': model,
    'messages': <Map<String, String>>[
      for (final message in messages)
        <String, String>{'role': message.role.name, 'content': message.content},
    ],
    'max_tokens': maxTokens,
    'temperature': temperature,
  };
}

class ChatMessage {
  const ChatMessage(this.role, this.content);

  const ChatMessage.system(String content) : this(ChatRole.system, content);

  const ChatMessage.user(String content) : this(ChatRole.user, content);

  final ChatRole role;
  final String content;
}

enum ChatRole { system, user, assistant }
