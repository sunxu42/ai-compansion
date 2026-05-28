enum MessageRole { user, assistant, system }

enum MessageSource { voice, text }

class ChatMessage {
  const ChatMessage({
    required this.id,
    required this.sessionId,
    required this.role,
    required this.source,
    required this.content,
    required this.createdAt,
  });

  final String id;
  final String sessionId;
  final MessageRole role;
  final MessageSource source;
  final String content;
  final DateTime createdAt;
}

extension MessageRoleCodec on MessageRole {
  String get wireValue => name;

  static MessageRole fromWire(String value) =>
      MessageRole.values.firstWhere((e) => e.name == value);
}

extension MessageSourceCodec on MessageSource {
  String get wireValue => name;

  static MessageSource fromWire(String value) =>
      MessageSource.values.firstWhere((e) => e.name == value);
}
