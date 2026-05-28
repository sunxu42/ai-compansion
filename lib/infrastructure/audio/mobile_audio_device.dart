import 'dart:async';
import 'dart:collection';
import 'dart:typed_data';

import 'package:flutter_pcm_sound/flutter_pcm_sound.dart';
import 'package:record/record.dart';

import 'package:ai_compansion/infrastructure/audio/audio_io_device.dart';
import 'package:ai_compansion/infrastructure/audio/pcm_bytes.dart';

/// iOS/Android capture + playback for PCM16 mono streams.
class MobileAudioDevice implements AudioIODevice {
  MobileAudioDevice({AudioRecorder? recorder}) : _recorder = recorder ?? AudioRecorder();

  final AudioRecorder _recorder;
  final _captureController = StreamController<Uint8List>.broadcast();
  final Queue<Uint8List> _playbackQueue = Queue();

  StreamSubscription<Uint8List>? _captureSub;
  bool _started = false;
  bool _playbackSetup = false;
  int _sampleRate = realtimeSampleRate;
  bool _flushing = false;

  @override
  Stream<Uint8List> capturePcmStream() => _captureController.stream;

  @override
  Future<void> start({required int sampleRate}) async {
    if (_started) return;
    _sampleRate = sampleRate;
    _flushing = false;

    if (!await _recorder.hasPermission(request: true)) {
      throw AudioIOException('麦克风权限被拒绝');
    }

    await _setupPlayback();

    final stream = await _recorder.startStream(
      RecordConfig(
        encoder: AudioEncoder.pcm16bits,
        sampleRate: sampleRate,
        numChannels: 1,
        autoGain: true,
        echoCancel: true,
        noiseSuppress: true,
      ),
    );

    _captureSub = stream.listen(
      _captureController.add,
      onError: _captureController.addError,
    );
    _started = true;
  }

  Future<void> _setupPlayback() async {
    if (_playbackSetup) return;
    await FlutterPcmSound.setup(sampleRate: _sampleRate, channelCount: 1);
    await FlutterPcmSound.setFeedThreshold(
      _sampleRate * 30 ~/ 1000,
    );
    FlutterPcmSound.setFeedCallback(_onPlaybackFeed);
    _playbackSetup = true;
  }

  Future<void> _onPlaybackFeed(int remainingFrames) async {
    if (_flushing || !_started) return;

    while (_playbackQueue.isNotEmpty && !_flushing) {
      final chunk = _playbackQueue.removeFirst();
      final samples = pcm16BytesToSamples(chunk);
      if (samples.isEmpty) continue;
      await FlutterPcmSound.feed(PcmArrayInt16.fromList(samples));
    }
  }

  @override
  Future<void> stop() async {
    if (!_started) return;
    _started = false;
    await _captureSub?.cancel();
    _captureSub = null;
    await _recorder.stop();
    await flushPlayback();
  }

  @override
  Future<void> enqueuePlayback(Uint8List pcm) async {
    if (!_started || pcm.isEmpty) return;
    _playbackQueue.add(Uint8List.fromList(pcm));

    if (!_flushing) {
      final samples = pcm16BytesToSamples(pcm);
      if (samples.isNotEmpty) {
        await FlutterPcmSound.feed(PcmArrayInt16.fromList(samples));
      }
    }
  }

  @override
  Future<void> flushPlayback() async {
    _flushing = true;
    _playbackQueue.clear();
    await Future<void>.delayed(Duration.zero);
    _flushing = false;
  }

  Future<void> dispose() async {
    await stop();
    await _recorder.dispose();
    await _captureController.close();
  }
}
