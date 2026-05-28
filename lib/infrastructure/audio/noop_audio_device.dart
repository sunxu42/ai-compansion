import 'dart:async';
import 'dart:typed_data';

import 'package:ai_compansion/infrastructure/audio/audio_io_device.dart';

/// Inert device for Web/desktop until platform audio is wired.
class NoopAudioDevice implements AudioIODevice {
  final _captureController = StreamController<Uint8List>.broadcast();

  @override
  Stream<Uint8List> capturePcmStream() => _captureController.stream;

  @override
  Future<void> start({required int sampleRate}) async {}

  @override
  Future<void> stop() async {}

  @override
  Future<void> enqueuePlayback(Uint8List pcm) async {}

  @override
  Future<void> flushPlayback() async {}
}
