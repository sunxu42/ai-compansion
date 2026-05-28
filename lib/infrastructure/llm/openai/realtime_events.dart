import 'dart:convert';

import 'package:ai_compansion/infrastructure/llm/voice_transport.dart';

VoiceTransportEvent? parseRealtimeEvent(String line) {
  final trimmed = line.trim();
  if (trimmed.isEmpty) return null;

  final dynamic decoded = jsonDecode(trimmed);
  if (decoded is! Map<String, dynamic>) return null;
  final type = decoded['type'];
  if (type is! String) return null;

  switch (type) {
    case 'response.audio.delta':
      final delta = decoded['delta'];
      if (delta is! String || delta.isEmpty) return null;
      return VoiceAudioDeltaEvent(base64Decode(delta));
    case 'response.audio_transcript.delta':
      final delta = decoded['delta'];
      if (delta is! String || delta.isEmpty) return null;
      return VoiceAssistantTranscriptDeltaEvent(delta);
    case 'conversation.item.input_audio_transcription.completed':
      final transcript = decoded['transcript'];
      if (transcript is! String || transcript.isEmpty) return null;
      return VoiceUserTranscriptEvent(transcript);
    case 'input_audio_buffer.speech_started':
      return const VoiceUserSpeechStartedEvent();
    default:
      return null;
  }
}
