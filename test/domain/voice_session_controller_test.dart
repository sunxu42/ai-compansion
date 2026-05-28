import 'dart:async';
import 'dart:typed_data';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:ai_compansion/data/credentials/credential_store.dart';
import 'package:ai_compansion/data/database/app_database.dart';
import 'package:ai_compansion/data/repositories/memory_repository.dart';
import 'package:ai_compansion/data/repositories/message_repository.dart';
import 'package:ai_compansion/data/repositories/persona_repository.dart';
import 'package:ai_compansion/data/repositories/session_repository.dart';
import 'package:ai_compansion/domain/memory_service.dart';
import 'package:ai_compansion/domain/session_manager.dart';
import 'package:ai_compansion/domain/voice_session_controller.dart';
import 'package:ai_compansion/infrastructure/audio/audio_io_device.dart';
import 'package:ai_compansion/infrastructure/llm/chat_client.dart';
import 'package:ai_compansion/infrastructure/llm/voice_transport.dart';

void main() {
  test('connect active and speechStarted triggers cancel + flush', () async {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);

    final sessions = SessionRepository(db);
    final messages = MessageRepository(db);
    final personas = PersonaRepository(db);
    final memoryRepo = MemoryRepository(db);
    await db.seedDefaultPersona();
    final sessionId = await sessions.createSession(
      personaId: 'default-persona',
      title: 'voice',
    );

    final manager = SessionManager(
      sessions: sessions,
      messages: messages,
      memory: MemoryService(
        memoryRepository: memoryRepo,
        personaRepository: personas,
      ),
      personas: personas,
      credentialStore: _FakeCredentialStore(),
      chatClient: _FakeChatClient(),
    );

    final audio = _FakeAudioDevice();
    final transport = _FakeVoiceTransport();
    final controller = VoiceSessionController(
      sessionManager: manager,
      audioDevice: audio,
      transportFactory: (_) => transport,
    );

    await controller.start(sessionId);
    expect(controller.state, VoiceState.active);
    expect(transport.connectCount, 1);

    transport.emit(VoiceAudioDeltaEvent(Uint8List.fromList([1, 2])));
    await Future<void>.delayed(Duration.zero);
    expect(controller.state, VoiceState.assistantSpeaking);

    transport.emit(const VoiceUserSpeechStartedEvent());
    await Future<void>.delayed(Duration.zero);
    expect(transport.cancelCount, 1);
    expect(audio.flushCount, 1);
    expect(controller.state, VoiceState.active);

    await controller.stop();
  });
}

class _FakeCredentialStore implements CredentialStore {
  @override
  Future<void> deleteApiKey(String provider) async {}

  @override
  Future<String?> getApiKey(String provider) async => 'sk-test';

  @override
  Future<void> setApiKey(String provider, String key) async {}
}

class _FakeChatClient implements ChatClient {
  @override
  Stream<String> streamCompletion({
    required List<ChatTurn> messages,
    required String model,
  }) {
    return const Stream.empty();
  }
}

class _FakeAudioDevice implements AudioIODevice {
  final _capture = StreamController<Uint8List>.broadcast();
  int flushCount = 0;

  @override
  Stream<Uint8List> capturePcmStream() => _capture.stream;

  @override
  Future<void> enqueuePlayback(Uint8List pcm) async {}

  @override
  Future<void> flushPlayback() async {
    flushCount += 1;
  }

  @override
  Future<void> start({required int sampleRate}) async {}

  @override
  Future<void> stop() async {}
}

class _FakeVoiceTransport implements VoiceTransport {
  final _events = StreamController<VoiceTransportEvent>.broadcast();
  int connectCount = 0;
  int cancelCount = 0;

  @override
  Stream<VoiceTransportEvent> get events => _events.stream;

  @override
  Future<void> appendAudio(List<int> pcm16) async {}

  @override
  Future<void> cancelResponse() async {
    cancelCount += 1;
  }

  @override
  Future<void> connect({required String sessionId, required String instructions}) async {
    connectCount += 1;
  }

  @override
  Future<void> disconnect() async {}

  void emit(VoiceTransportEvent event) => _events.add(event);
}
