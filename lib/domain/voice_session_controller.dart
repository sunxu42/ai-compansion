import 'dart:async';
import 'dart:typed_data';

import 'package:ai_compansion/domain/models/message.dart';
import 'package:ai_compansion/domain/session_manager.dart';
import 'package:ai_compansion/infrastructure/audio/audio_io_device.dart';
import 'package:ai_compansion/infrastructure/llm/voice_transport.dart';

enum VoiceState { idle, connecting, active, assistantSpeaking, interrupted }

class VoiceSessionController {
  VoiceSessionController({
    required this.sessionManager,
    required this.audioDevice,
    required this.transportFactory,
  });

  final SessionManager sessionManager;
  final AudioIODevice audioDevice;
  final VoiceTransport Function(String apiKey) transportFactory;

  final _stateController = StreamController<VoiceState>.broadcast();
  VoiceState _state = VoiceState.idle;
  VoiceTransport? _transport;
  StreamSubscription<Uint8List>? _captureSub;
  StreamSubscription<VoiceTransportEvent>? _transportSub;
  String? _sessionId;
  final _assistantTranscript = StringBuffer();

  VoiceState get state => _state;
  Stream<VoiceState> get states => _stateController.stream;
  bool get isActive => _state != VoiceState.idle;

  Future<void> start(String sessionId) async {
    if (isActive) {
      await stop();
    }
    _setState(VoiceState.connecting);
    _sessionId = sessionId;

    final apiKey = await sessionManager.requireApiKey();
    final instructions = await sessionManager.buildSystemInstructionsForSession(sessionId);

    final transport = transportFactory(apiKey);
    _transport = transport;
    await transport.connect(sessionId: sessionId, instructions: instructions);
    await audioDevice.start(sampleRate: realtimeSampleRate);

    _captureSub = audioDevice.capturePcmStream().listen(
      (pcm) => transport.appendAudio(pcm),
    );
    _transportSub = transport.events.listen(_handleEvent);
    _setState(VoiceState.active);
  }

  Future<void> stop() async {
    await _captureSub?.cancel();
    _captureSub = null;
    await _transportSub?.cancel();
    _transportSub = null;

    await _flushAssistantTranscript();
    await audioDevice.stop();
    await _transport?.disconnect();
    _transport = null;
    _sessionId = null;
    _setState(VoiceState.idle);
  }

  Future<void> onUserSpeechStarted() async {
    if (!isActive) return;
    await _transport?.cancelResponse();
    await audioDevice.flushPlayback();
    await _flushAssistantTranscript();
    _setState(VoiceState.interrupted);
    _setState(VoiceState.active);
  }

  Future<void> _handleEvent(VoiceTransportEvent event) async {
    if (event is VoiceAudioDeltaEvent) {
      await audioDevice.enqueuePlayback(event.pcm16);
      _setState(VoiceState.assistantSpeaking);
      return;
    }
    if (event is VoiceAssistantTranscriptDeltaEvent) {
      _assistantTranscript.write(event.textDelta);
      return;
    }
    if (event is VoiceUserTranscriptEvent) {
      await sessionManager.appendVoiceMessage(
        sessionId: _sessionId!,
        role: MessageRole.user,
        text: event.text,
      );
      return;
    }
    if (event is VoiceUserSpeechStartedEvent) {
      await onUserSpeechStarted();
    }
  }

  Future<void> _flushAssistantTranscript() async {
    if (_sessionId == null || _assistantTranscript.isEmpty) return;
    final text = _assistantTranscript.toString();
    _assistantTranscript.clear();
    await sessionManager.appendVoiceMessage(
      sessionId: _sessionId!,
      role: MessageRole.assistant,
      text: text,
    );
  }

  void _setState(VoiceState next) {
    _state = next;
    if (!_stateController.isClosed) {
      _stateController.add(next);
    }
  }

  Future<void> dispose() async {
    await stop();
    await _stateController.close();
  }
}
