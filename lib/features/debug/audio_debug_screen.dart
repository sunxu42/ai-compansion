import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:ai_compansion/infrastructure/audio/audio_device_provider.dart';
import 'package:ai_compansion/infrastructure/audio/audio_io_device.dart';

/// Manual mic level check — only for debug builds on mobile.
class AudioDebugScreen extends ConsumerStatefulWidget {
  const AudioDebugScreen({super.key});

  @override
  ConsumerState<AudioDebugScreen> createState() => _AudioDebugScreenState();
}

class _AudioDebugScreenState extends ConsumerState<AudioDebugScreen> {
  bool _running = false;
  double _level = 0;
  StreamSubscription<Uint8List>? _sub;

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }

  Future<void> _toggle() async {
    final device = ref.read(audioIODeviceProvider);
    if (_running) {
      await device.stop();
      await _sub?.cancel();
      setState(() {
        _running = false;
        _level = 0;
      });
      return;
    }

    try {
      await device.start(sampleRate: realtimeSampleRate);
      _sub = device.capturePcmStream().listen((chunk) {
        final samples = chunk.length ~/ 2;
        if (samples == 0) return;
        final view = ByteData.sublistView(chunk, 0, samples * 2);
        var sum = 0;
        for (var i = 0; i < samples; i++) {
          sum += view.getInt16(i * 2, Endian.little).abs();
        }
        final avg = sum / samples;
        if (mounted) setState(() => _level = (avg / 32768).clamp(0.0, 1.0));
      });
      setState(() => _running = true);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('启动失败: $e')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    if (kIsWeb) {
      return Scaffold(
        appBar: AppBar(title: const Text('音频调试')),
        body: const Center(child: Text('Web 端请使用 Task 15 WebAudioDevice')),
      );
    }

    return Scaffold(
      appBar: AppBar(title: const Text('音频调试')),
      body: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            Text('麦克风音量', style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 16),
            LinearProgressIndicator(value: _level),
            const SizedBox(height: 24),
            FilledButton(
              onPressed: _toggle,
              child: Text(_running ? '停止' : '开始采集'),
            ),
          ],
        ),
      ),
    );
  }
}
