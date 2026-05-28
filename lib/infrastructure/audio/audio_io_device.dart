import 'dart:typed_data';

/// PCM16 mono audio I/O for Realtime voice (24 kHz per OpenAI Realtime spec).
abstract class AudioIODevice {
  Stream<Uint8List> capturePcmStream();

  Future<void> start({required int sampleRate});

  Future<void> stop();

  Future<void> enqueuePlayback(Uint8List pcm);

  Future<void> flushPlayback();
}

class AudioIOException implements Exception {
  AudioIOException(this.message);

  final String message;

  @override
  String toString() => message;
}

/// OpenAI Realtime default input/output format.
const int realtimeSampleRate = 24000;

/// ~30 ms PCM16 mono chunk size at 24 kHz.
int pcmChunkBytesForMs(int sampleRate, int milliseconds) =>
    (sampleRate * milliseconds ~/ 1000) * 2;
