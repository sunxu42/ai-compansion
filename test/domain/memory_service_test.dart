import 'package:flutter_test/flutter_test.dart';

import 'package:ai_compansion/domain/memory_service.dart';
import 'package:ai_compansion/domain/models/memory_entry.dart';
import 'package:ai_compansion/domain/models/persona.dart';

void main() {
  late MemoryService service;

  final persona = PersonaProfile(
    id: 'p1',
    name: '默认',
    systemPrompt: '你是一个温暖、简洁的中文语音助手。',
    isDefault: true,
  );

  final memories = [
    MemoryEntryRecord(
      id: 'm1',
      kind: MemoryKind.fact,
      content: '用户喜欢简短回答',
      importance: 0.9,
      createdAt: DateTime(2026, 5, 27),
      updatedAt: DateTime(2026, 5, 27, 12),
      userEdited: false,
    ),
    MemoryEntryRecord(
      id: 'm2',
      kind: MemoryKind.preference,
      content: '用户偏好晚上聊天',
      importance: 0.7,
      createdAt: DateTime(2026, 5, 26),
      updatedAt: DateTime(2026, 5, 26, 20),
      userEdited: false,
    ),
    MemoryEntryRecord(
      id: 'm3',
      kind: MemoryKind.summary,
      content: '这是一条很长很长很长很长很长很长很长很长很长很长很长很长的记忆，用于测试预算裁剪。',
      importance: 0.3,
      createdAt: DateTime(2026, 5, 20),
      updatedAt: DateTime(2026, 5, 20),
      userEdited: false,
    ),
  ];

  setUp(() {
    service = MemoryService();
  });

  test('buildSystemInstructions includes persona and [User memory]', () {
    final text = service.buildSystemInstructions(
      persona: persona,
      memories: memories,
    );

    expect(text, contains(persona.systemPrompt));
    expect(text, contains('[User memory]'));
    expect(text, contains('用户喜欢简短回答'));
    expect(text, contains('用户偏好晚上聊天'));
  });

  test('buildSystemInstructions respects maxChars budget', () {
    const maxChars = 120;
    final text = service.buildSystemInstructions(
      persona: persona,
      memories: memories,
      maxChars: maxChars,
    );

    expect(text.length, lessThanOrEqualTo(maxChars));
    expect(text, contains(persona.systemPrompt));
    expect(text, contains('[User memory]'));
    expect(text, contains('用户喜欢简短回答'));
    expect(text, isNot(contains('用于测试预算裁剪')));
  });

  test('buildSystemInstructions omits memory block when empty', () {
    final text = service.buildSystemInstructions(
      persona: persona,
      memories: const [],
    );

    expect(text, contains(persona.systemPrompt));
    expect(text, isNot(contains('[User memory]')));
  });
}
