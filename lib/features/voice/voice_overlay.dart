import 'dart:async';

import 'package:flutter/material.dart';

import 'package:ai_compansion/domain/voice_session_controller.dart';

class VoiceOverlay extends StatefulWidget {
  const VoiceOverlay({
    super.key,
    required this.controller,
    required this.sessionId,
    this.onConnectError,
  });

  final VoiceSessionController controller;
  final String sessionId;
  final void Function(Object error)? onConnectError;

  @override
  State<VoiceOverlay> createState() => _VoiceOverlayState();
}

class _VoiceOverlayState extends State<VoiceOverlay> {
  StreamSubscription<VoiceState>? _sub;
  VoiceState _state = VoiceState.idle;
  bool _starting = true;

  @override
  void initState() {
    super.initState();
    _state = widget.controller.state;
    _sub = widget.controller.states.listen((state) {
      if (!mounted) return;
      setState(() => _state = state);
    });
    _start();
  }

  Future<void> _start() async {
    try {
      await widget.controller.start(widget.sessionId);
    } catch (e) {
      widget.onConnectError?.call(e);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('语音连接失败: $e')),
      );
      Navigator.of(context).pop();
    } finally {
      if (mounted) setState(() => _starting = false);
    }
  }

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }

  Future<void> _hangUp() async {
    await widget.controller.stop();
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black.withValues(alpha: 0.85),
      body: SafeArea(
        child: Column(
          children: [
            const SizedBox(height: 48),
            Icon(
              Icons.graphic_eq,
              color: Colors.white,
              size: 72,
            ),
            const SizedBox(height: 24),
            Text(
              _labelForState(_state, _starting),
              style: const TextStyle(
                color: Colors.white,
                fontSize: 20,
                fontWeight: FontWeight.w600,
              ),
            ),
            const Spacer(),
            FilledButton.icon(
              style: FilledButton.styleFrom(
                backgroundColor: Colors.redAccent,
                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
              ),
              onPressed: _hangUp,
              icon: const Icon(Icons.call_end),
              label: const Text('挂断'),
            ),
            const SizedBox(height: 36),
          ],
        ),
      ),
    );
  }

  String _labelForState(VoiceState state, bool starting) {
    if (starting) return '正在连接...';
    return switch (state) {
      VoiceState.idle => '未连接',
      VoiceState.connecting => '正在连接...',
      VoiceState.active => '请开始说话',
      VoiceState.assistantSpeaking => '助手正在说话',
      VoiceState.interrupted => '已打断，继续讲话',
    };
  }
}
