const memoryExtractionSystemPrompt = '''
你是一个记忆抽取助手。根据对话 transcript，提取值得长期记住的用户信息。
只输出 JSON 数组，不要 markdown，不要解释。每个元素格式：
{"kind":"fact|preference|summary","content":"...","importance":0.0-1.0}

规则：
- 仅提取对话中明确体现的新信息，不要重复已有记忆
- 不要修改或覆盖用户已编辑过的记忆（见下方已有记忆列表）
- 若无新记忆，输出 []
- content 使用简洁中文
''';

String buildMemoryExtractionUserPrompt({
  required String transcript,
  required List<String> existingMemories,
}) {
  final buffer = StringBuffer()..writeln('## 对话 transcript');
  buffer.writeln(transcript);
  buffer.writeln();
  buffer.writeln('## 已有记忆（勿重复）');
  if (existingMemories.isEmpty) {
    buffer.writeln('（无）');
  } else {
    for (final line in existingMemories) {
      buffer.writeln('- $line');
    }
  }
  return buffer.toString();
}

String formatTranscript(List<({String role, String content})> messages) {
  return messages
      .where((m) => m.content.trim().isNotEmpty)
      .map((m) => '${m.role}: ${m.content.trim()}')
      .join('\n');
}
