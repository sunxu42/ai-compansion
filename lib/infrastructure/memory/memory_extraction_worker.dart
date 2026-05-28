import 'package:ai_compansion/data/credentials/credential_store.dart';
import 'package:ai_compansion/data/repositories/extraction_job_repository.dart';
import 'package:ai_compansion/data/repositories/memory_repository.dart';
import 'package:ai_compansion/data/repositories/message_repository.dart';
import 'package:ai_compansion/data/repositories/settings_repository.dart';
import 'package:ai_compansion/domain/models/message.dart';
import 'package:ai_compansion/infrastructure/llm/chat_client.dart';
import 'package:ai_compansion/infrastructure/llm/llm_provider_registry.dart';
import 'package:ai_compansion/infrastructure/memory/extraction_prompt.dart';
import 'package:ai_compansion/infrastructure/memory/memory_extraction_models.dart';

class MemoryExtractionWorker {
  MemoryExtractionWorker({
    required this.messages,
    required this.memory,
    required this.jobs,
    required this.settings,
    required this.credentialStore,
    this.chatClient,
    this.chatClientFactory,
    this.extractionModel = 'gpt-4o-mini',
  }) {
    assert(
      chatClient != null || chatClientFactory != null,
      'Provide chatClient or chatClientFactory',
    );
  }

  final MessageRepository messages;
  final MemoryRepository memory;
  final ExtractionJobRepository jobs;
  final SettingsRepository settings;
  final CredentialStore credentialStore;
  final ChatClient? chatClient;
  final ChatClient Function(String apiKey)? chatClientFactory;
  final String extractionModel;

  Future<bool> isEnabled() async {
    final value = await settings.get('memory_enabled');
    return value != 'false';
  }

  Future<int> idleMinutes() async {
    final value = await settings.get('memory_idle_minutes');
    final parsed = int.tryParse(value ?? '');
    return parsed ?? 5;
  }

  Future<void> runForSession(String sessionId) async {
    if (!await isEnabled()) return;

    final apiKey = await credentialStore.getApiKey(openAiProviderId);
    if (apiKey == null || apiKey.isEmpty) return;

    final since = await jobs.lastDoneCompletedAt(sessionId);
    final allMessages = await messages.listBySession(sessionId);
    final newMessages = since == null
        ? allMessages
        : allMessages.where((m) => m.createdAt.isAfter(since)).toList();

    if (newMessages.every((m) => m.content.trim().isEmpty)) return;

    final jobId = await jobs.createJob(sessionId, status: ExtractionJobRepository.statusRunning);

    try {
      final existing = await memory.listAll();
      final existingLines = existing
          .map((e) => e.userEdited ? '${e.content} (用户已编辑)' : e.content)
          .toList();

      final transcript = formatTranscript(
        newMessages
            .map((m) => (role: m.role.wireValue, content: m.content))
            .toList(),
      );

      final client = chatClient ?? chatClientFactory!(apiKey);
      final buffer = StringBuffer();
      await for (final chunk in client.streamCompletion(
        messages: [
          const ChatTurn(role: 'system', content: memoryExtractionSystemPrompt),
          ChatTurn(
            role: 'user',
            content: buildMemoryExtractionUserPrompt(
              transcript: transcript,
              existingMemories: existingLines,
            ),
          ),
        ],
        model: extractionModel,
      )) {
        buffer.write(chunk);
      }

      final drafts = parseExtractionJson(buffer.toString());
      final existingContents = existing.map((e) => e.content.trim()).toSet();

      for (final draft in drafts) {
        if (existingContents.contains(draft.content)) continue;
        await memory.insert(
          kind: draft.kind,
          content: draft.content,
          importance: draft.importance,
          sourceSessionId: sessionId,
        );
        existingContents.add(draft.content);
      }

      await jobs.updateStatus(
        jobId,
        status: ExtractionJobRepository.statusDone,
        completedAt: DateTime.now(),
      );
    } catch (e) {
      await jobs.updateStatus(
        jobId,
        status: ExtractionJobRepository.statusFailed,
        completedAt: DateTime.now(),
        error: e.toString(),
      );
    }
  }

  Future<void> flushPending() async {
    if (!await isEnabled()) return;

    final sessionIds = await jobs.sessionIdsWithIncompleteJobs();
    for (final sessionId in sessionIds) {
      await runForSession(sessionId);
    }
  }
}
