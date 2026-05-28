import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:ai_compansion/data/credentials/credential_store.dart';
import 'package:ai_compansion/data/database/app_database.dart';
import 'package:ai_compansion/data/repositories/memory_repository.dart';
import 'package:ai_compansion/data/repositories/message_repository.dart';
import 'package:ai_compansion/data/repositories/persona_repository.dart';
import 'package:ai_compansion/data/repositories/session_repository.dart';
import 'package:ai_compansion/domain/memory_service.dart';
import 'package:ai_compansion/domain/models/message.dart';
import 'package:ai_compansion/domain/session_manager.dart';
import 'package:ai_compansion/infrastructure/llm/chat_client.dart';

void main() {
  test('sendText appends user message and streams assistant reply', () async {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);

    final sessions = SessionRepository(db);
    final messages = MessageRepository(db);
    final personas = PersonaRepository(db);
    final memory = MemoryRepository(db);
    await db.seedDefaultPersona();

    final sessionId = await sessions.createSession(
      personaId: 'default-persona',
      title: '测试',
    );

    final manager = SessionManager(
      sessions: sessions,
      messages: messages,
      memory: MemoryService(
        memoryRepository: memory,
        personaRepository: personas,
      ),
      personas: personas,
      chatClient: _MockChatClient(['你好', '，世界']),
      credentialStore: _FakeCredentialStore('sk-test'),
    );

    await manager.sendText(sessionId, 'hello');

    final list = await messages.listBySession(sessionId);
    expect(list.length, 2);
    expect(list[0].role, MessageRole.user);
    expect(list[0].content, 'hello');
    expect(list[0].source, MessageSource.text);
    expect(list[1].role, MessageRole.assistant);
    expect(list[1].content, '你好，世界');
    expect(list[1].source, MessageSource.text);
  });
}

class _MockChatClient implements ChatClient {
  _MockChatClient(this.chunks);

  final List<String> chunks;

  @override
  Stream<String> streamCompletion({
    required List<ChatTurn> messages,
    required String model,
  }) async* {
    expect(messages.first.role, 'system');
    expect(messages.last.role, 'user');
    expect(messages.last.content, 'hello');
    for (final chunk in chunks) {
      yield chunk;
    }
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
