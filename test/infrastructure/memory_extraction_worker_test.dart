import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:ai_compansion/data/credentials/credential_store.dart';
import 'package:ai_compansion/data/database/app_database.dart';
import 'package:ai_compansion/data/repositories/extraction_job_repository.dart';
import 'package:ai_compansion/data/repositories/memory_repository.dart';
import 'package:ai_compansion/data/repositories/message_repository.dart';
import 'package:ai_compansion/data/repositories/settings_repository.dart';
import 'package:ai_compansion/domain/models/memory_entry.dart';
import 'package:ai_compansion/domain/models/message.dart';
import 'package:ai_compansion/infrastructure/llm/chat_client.dart';
import 'package:ai_compansion/infrastructure/memory/memory_extraction_models.dart';
import 'package:ai_compansion/infrastructure/memory/memory_extraction_worker.dart';

void main() {
  group('parseExtractionJson', () {
    test('parses JSON array fixture', () {
      const raw = '[{"kind":"fact","content":"用户喜欢简短回答","importance":0.8}]';
      final drafts = parseExtractionJson(raw);

      expect(drafts, hasLength(1));
      expect(drafts.first.kind, MemoryKind.fact);
      expect(drafts.first.content, '用户喜欢简短回答');
      expect(drafts.first.importance, 0.8);
    });

    test('parses fenced JSON block', () {
      const raw = '''
```json
[{"kind":"preference","content":"晚上聊天","importance":0.6}]
```
''';
      final drafts = parseExtractionJson(raw);
      expect(drafts.single.kind, MemoryKind.preference);
      expect(drafts.single.content, '晚上聊天');
    });

    test('returns empty for invalid payload', () {
      expect(parseExtractionJson('not json'), isEmpty);
      expect(parseExtractionJson('[]'), isEmpty);
    });
  });

  group('MemoryExtractionWorker', () {
    test('runForSession inserts memories from model output', () async {
      final db = AppDatabase(NativeDatabase.memory());
      addTearDown(db.close);

      final messages = MessageRepository(db);
      final memory = MemoryRepository(db);
      final jobs = ExtractionJobRepository(db);
      final settings = SettingsRepository(db);

      await db.seedDefaultPersona();
      final sessionId = await db.insertSession(
        personaId: 'default-persona',
        title: '测试',
      );

      await messages.append(
        sessionId: sessionId,
        role: MessageRole.user,
        source: MessageSource.text,
        content: '我喜欢简短回答',
      );
      await messages.append(
        sessionId: sessionId,
        role: MessageRole.assistant,
        source: MessageSource.text,
        content: '好的',
      );

      final worker = MemoryExtractionWorker(
        messages: messages,
        memory: memory,
        jobs: jobs,
        settings: settings,
        credentialStore: _FakeCredentialStore('sk-test'),
        chatClient: _MockExtractionChatClient(),
      );

      await worker.runForSession(sessionId);

      final memories = await memory.listAll();
      expect(memories, hasLength(1));
      expect(memories.first.content, '用户喜欢简短回答');

      final lastDone = await jobs.lastDoneCompletedAt(sessionId);
      expect(lastDone, isNotNull);
    });
  });
}

class _MockExtractionChatClient implements ChatClient {
  @override
  Stream<String> streamCompletion({
    required List<ChatTurn> messages,
    required String model,
  }) async* {
    yield '[{"kind":"fact","content":"用户喜欢简短回答","importance":0.8}]';
  }
}

class _FakeCredentialStore implements CredentialStore {
  _FakeCredentialStore(this._key);

  final String _key;

  @override
  Future<String?> getApiKey(String provider) async => _key;

  @override
  Future<void> setApiKey(String provider, String key) async {}

  @override
  Future<void> deleteApiKey(String provider) async {}
}
