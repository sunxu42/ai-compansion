import 'package:ai_compansion/data/credentials/credential_store.dart';
import 'package:ai_compansion/data/repositories/message_repository.dart';
import 'package:ai_compansion/data/repositories/persona_repository.dart';
import 'package:ai_compansion/data/repositories/session_repository.dart';
import 'package:ai_compansion/domain/memory_service.dart';
import 'package:ai_compansion/domain/models/memory_entry.dart';
import 'package:ai_compansion/domain/models/message.dart';
import 'package:ai_compansion/domain/models/session.dart';
import 'package:ai_compansion/infrastructure/llm/chat_client.dart';
import 'package:ai_compansion/infrastructure/llm/llm_provider_registry.dart';
import 'package:ai_compansion/infrastructure/llm/openai/openai_chat_adapter.dart';

enum SessionManagerErrorKind {
  noApiKey,
  sessionNotFound,
  personaNotFound,
  unauthorized,
}

class SessionManagerException implements Exception {
  SessionManagerException(this.message, {this.kind});

  final String message;
  final SessionManagerErrorKind? kind;

  static final noApiKey = SessionManagerException(
    '未配置 API Key',
    kind: SessionManagerErrorKind.noApiKey,
  );

  factory SessionManagerException.sessionNotFound(String id) =>
      SessionManagerException(
        '会话不存在: $id',
        kind: SessionManagerErrorKind.sessionNotFound,
      );

  factory SessionManagerException.personaNotFound(String id) =>
      SessionManagerException(
        '人格不存在: $id',
        kind: SessionManagerErrorKind.personaNotFound,
      );

  static final unauthorized = SessionManagerException(
    '请检查 API Key',
    kind: SessionManagerErrorKind.unauthorized,
  );

  @override
  String toString() => message;
}

class SessionManager {
  SessionManager({
    required this.sessions,
    required this.messages,
    required this.memory,
    required this.personas,
    required this.credentialStore,
    this.chatClient,
    this.chatClientFactory,
    this.defaultModel = 'gpt-4o-mini',
    this.maxRecentMessages = 40,
    this.onSessionActivity,
  }) {
    assert(
      chatClient != null || chatClientFactory != null,
      'Provide chatClient or chatClientFactory',
    );
  }

  final SessionRepository sessions;
  final MessageRepository messages;
  final MemoryService memory;
  final PersonaRepository personas;
  final CredentialStore credentialStore;
  final ChatClient? chatClient;
  final ChatClient Function(String apiKey)? chatClientFactory;
  final String defaultModel;
  final int maxRecentMessages;
  final void Function(String sessionId)? onSessionActivity;

  Stream<List<ChatSession>> watchSessions() => sessions.watchSessions();

  Stream<List<ChatMessage>> watchMessages(
    String sessionId, {
    MessageSource? sourceFilter,
  }) {
    return messages.watchBySession(sessionId).map((list) {
      if (sourceFilter == null) return list;
      return list.where((m) => m.source == sourceFilter).toList();
    });
  }

  Future<String> createSession({String title = '新对话'}) async {
    final persona = await personas.getOrCreateDefault();
    return sessions.createSession(personaId: persona.id, title: title);
  }

  Future<String> requireApiKey() async {
    final apiKey = await credentialStore.getApiKey(openAiProviderId);
    if (apiKey == null || apiKey.isEmpty) {
      throw SessionManagerException.noApiKey;
    }
    return apiKey;
  }

  Future<String> buildSystemInstructionsForSession(String sessionId) async {
    final session = await sessions.getById(sessionId);
    if (session == null) {
      throw SessionManagerException.sessionNotFound(sessionId);
    }

    final persona = await personas.getById(session.personaId);
    if (persona == null) {
      throw SessionManagerException.personaNotFound(session.personaId);
    }

    final memoryRepo = memory.memoryRepository;
    final memories = memoryRepo == null ? <MemoryEntryRecord>[] : await memoryRepo.listAll();
    return memory.buildSystemInstructions(
      persona: persona,
      memories: memories,
    );
  }

  Future<void> appendVoiceMessage({
    required String sessionId,
    required MessageRole role,
    required String text,
  }) async {
    final trimmed = text.trim();
    if (trimmed.isEmpty) return;
    await messages.append(
      sessionId: sessionId,
      role: role,
      source: MessageSource.voice,
      content: trimmed,
    );
    onSessionActivity?.call(sessionId);
  }

  Future<void> sendText(String sessionId, String text) async {
    final trimmed = text.trim();
    if (trimmed.isEmpty) return;

    final apiKey = await requireApiKey();
    final systemInstructions = await buildSystemInstructionsForSession(sessionId);

    await messages.append(
      sessionId: sessionId,
      role: MessageRole.user,
      source: MessageSource.text,
      content: trimmed,
    );

    final history = await messages.listBySession(sessionId);
    final recent = history.length > maxRecentMessages
        ? history.sublist(history.length - maxRecentMessages)
        : history;

    final chatTurns = <ChatTurn>[
      ChatTurn(role: 'system', content: systemInstructions),
      for (final msg in recent)
        if (msg.content.isNotEmpty && msg.role != MessageRole.system)
          ChatTurn(role: msg.role.wireValue, content: msg.content),
    ];

    final assistantId = await messages.append(
      sessionId: sessionId,
      role: MessageRole.assistant,
      source: MessageSource.text,
      content: '',
    );

    final client = chatClient ?? chatClientFactory!(apiKey);
    final buffer = StringBuffer();
    try {
      await for (final chunk in client.streamCompletion(
        messages: chatTurns,
        model: defaultModel,
      )) {
        buffer.write(chunk);
        await messages.updateContent(assistantId, buffer.toString());
      }
    } on OpenAIChatException catch (e) {
      if (e.statusCode == 401) {
        throw SessionManagerException.unauthorized;
      }
      rethrow;
    }

    onSessionActivity?.call(sessionId);
  }
}
