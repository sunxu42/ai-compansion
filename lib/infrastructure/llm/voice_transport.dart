import 'dart:typed_data';

abstract class VoiceTransport {
  Stream<VoiceTransportEvent> get events;

  Future<void> connect({required String sessionId, required String instructions});
  Future<void> disconnect();
  Future<void> appendAudio(List<int> pcm16);
  Future<void> cancelResponse();
}

sealed class VoiceTransportEvent {
  const VoiceTransportEvent();
}

class VoiceAudioDeltaEvent extends VoiceTransportEvent {
  const VoiceAudioDeltaEvent(this.pcm16);
  final Uint8List pcm16;
}

class VoiceAssistantTranscriptDeltaEvent extends VoiceTransportEvent {
  const VoiceAssistantTranscriptDeltaEvent(this.textDelta);
  final String textDelta;
}

class VoiceUserTranscriptEvent extends VoiceTransportEvent {
  const VoiceUserTranscriptEvent(this.text);
  final String text;
}

class VoiceUserSpeechStartedEvent extends VoiceTransportEvent {
  const VoiceUserSpeechStartedEvent();
}
