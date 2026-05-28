import 'dart:typed_data';

import 'package:ai_compansion/infrastructure/audio/audio_io_device.dart';
import 'package:ai_compansion/infrastructure/audio/noop_audio_device.dart';

/// Web placeholder for AudioWorklet-based PCM I/O (Task 15 baseline).
///
/// Current behavior is intentionally no-op until full worklet capture/playback
/// is wired, while preserving the same interface as mobile.
class WebAudioDevice extends NoopAudioDevice implements AudioIODevice {
  @override
  Future<void> enqueuePlayback(Uint8List pcm) async {
    // TODO(task15): Wire AudioContext queue playback for PCM16 24kHz.
  }
}
