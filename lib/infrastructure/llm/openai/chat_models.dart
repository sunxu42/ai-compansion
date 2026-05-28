import 'dart:convert';

/// Parses one SSE line from OpenAI Chat Completions streaming.
Iterable<String> parseSseChatCompletionLine(String line) {
  final trimmed = line.trim();
  if (trimmed.isEmpty) return const [];
  if (!trimmed.startsWith('data:')) return const [];

  var payload = trimmed.substring('data:'.length);
  if (payload.startsWith(' ')) {
    payload = payload.substring(1);
  }
  if (payload == '[DONE]') return const [];

  final dynamic decoded = jsonDecode(payload);
  if (decoded is! Map<String, dynamic>) return const [];

  final choices = decoded['choices'];
  if (choices is! List || choices.isEmpty) return const [];

  final first = choices.first;
  if (first is! Map<String, dynamic>) return const [];

  final delta = first['delta'];
  if (delta is! Map<String, dynamic>) return const [];

  final content = delta['content'];
  if (content is String && content.isNotEmpty) {
    return [content];
  }
  return const [];
}

Map<String, dynamic> buildChatCompletionRequest({
  required String model,
  required List<Map<String, String>> messages,
}) {
  return {
    'model': model,
    'stream': true,
    'messages': messages,
  };
}
