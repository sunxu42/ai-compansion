import 'package:drift_flutter/drift_flutter.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:ai_compansion/data/credentials/credential_store.dart';
import 'package:ai_compansion/data/credentials/secure_credential_store.dart';
import 'package:ai_compansion/data/credentials/web_credential_store.dart';
import 'package:ai_compansion/data/database/app_database.dart';
import 'package:ai_compansion/data/repositories/memory_repository.dart';
import 'package:ai_compansion/data/repositories/message_repository.dart';
import 'package:ai_compansion/data/repositories/persona_repository.dart';
import 'package:ai_compansion/data/repositories/session_repository.dart';
import 'package:ai_compansion/data/repositories/settings_repository.dart';
import 'package:ai_compansion/data/repositories/extraction_job_repository.dart';
import 'package:ai_compansion/core/feature_flags.dart';
import 'package:ai_compansion/domain/memory_service.dart';
import 'package:ai_compansion/domain/session_manager.dart';
import 'package:ai_compansion/domain/voice_session_controller.dart';
import 'package:ai_compansion/infrastructure/audio/audio_device_provider.dart';
import 'package:ai_compansion/infrastructure/llm/openai/openai_chat_adapter.dart';
import 'package:ai_compansion/infrastructure/llm/openai/openai_realtime_adapter.dart';
import 'package:ai_compansion/infrastructure/memory/memory_extraction_scheduler.dart';
import 'package:ai_compansion/infrastructure/memory/memory_extraction_worker.dart';

final appDatabaseProvider = Provider<AppDatabase>((ref) {
  final database = AppDatabase(driftDatabase(name: 'ai_compansion'));
  ref.onDispose(database.close);
  return database;
});

final sessionRepositoryProvider = Provider<SessionRepository>((ref) {
  return SessionRepository(ref.watch(appDatabaseProvider));
});

final messageRepositoryProvider = Provider<MessageRepository>((ref) {
  return MessageRepository(ref.watch(appDatabaseProvider));
});

final memoryRepositoryProvider = Provider<MemoryRepository>((ref) {
  return MemoryRepository(ref.watch(appDatabaseProvider));
});

final personaRepositoryProvider = Provider<PersonaRepository>((ref) {
  return PersonaRepository(ref.watch(appDatabaseProvider));
});

final settingsRepositoryProvider = Provider<SettingsRepository>((ref) {
  return SettingsRepository(ref.watch(appDatabaseProvider));
});

final credentialStoreProvider = Provider<CredentialStore>((ref) {
  if (kIsWeb) {
    return WebCredentialStore();
  }
  return SecureCredentialStore();
});

final webVoiceAvailableProvider = StateProvider<bool>((ref) {
  return FeatureFlags.webVoiceEnabled;
});

final memoryServiceProvider = Provider<MemoryService>((ref) {
  return MemoryService(
    memoryRepository: ref.watch(memoryRepositoryProvider),
    personaRepository: ref.watch(personaRepositoryProvider),
  );
});

final extractionJobRepositoryProvider = Provider<ExtractionJobRepository>((ref) {
  return ExtractionJobRepository(ref.watch(appDatabaseProvider));
});

final memoryExtractionWorkerProvider = Provider<MemoryExtractionWorker>((ref) {
  return MemoryExtractionWorker(
    messages: ref.watch(messageRepositoryProvider),
    memory: ref.watch(memoryRepositoryProvider),
    jobs: ref.watch(extractionJobRepositoryProvider),
    settings: ref.watch(settingsRepositoryProvider),
    credentialStore: ref.watch(credentialStoreProvider),
    chatClientFactory: (apiKey) => OpenAIChatAdapter(apiKey: apiKey),
  );
});

final memoryExtractionSchedulerProvider = Provider<MemoryExtractionScheduler>((ref) {
  final scheduler = MemoryExtractionScheduler(
    worker: ref.watch(memoryExtractionWorkerProvider),
    sessions: ref.watch(sessionRepositoryProvider),
  );
  ref.onDispose(scheduler.dispose);
  return scheduler;
});

final sessionManagerProvider = Provider<SessionManager>((ref) {
  return SessionManager(
    sessions: ref.watch(sessionRepositoryProvider),
    messages: ref.watch(messageRepositoryProvider),
    memory: ref.watch(memoryServiceProvider),
    personas: ref.watch(personaRepositoryProvider),
    credentialStore: ref.watch(credentialStoreProvider),
    chatClientFactory: (apiKey) => OpenAIChatAdapter(apiKey: apiKey),
    onSessionActivity: ref.watch(memoryExtractionSchedulerProvider).onSessionActivity,
  );
});

final voiceSessionControllerProvider = Provider<VoiceSessionController>((ref) {
  final controller = VoiceSessionController(
    sessionManager: ref.watch(sessionManagerProvider),
    audioDevice: ref.watch(audioIODeviceProvider),
    transportFactory: (apiKey) => OpenAIRealtimeAdapter(apiKey: apiKey),
  );
  ref.onDispose(controller.dispose);
  return controller;
});
