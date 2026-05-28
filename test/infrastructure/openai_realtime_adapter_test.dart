import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:web_socket_channel/web_socket_channel.dart';

import 'package:ai_compansion/infrastructure/llm/openai/openai_realtime_adapter.dart';
import 'package:ai_compansion/infrastructure/llm/openai/realtime_events.dart';
import 'package:ai_compansion/infrastructure/llm/voice_transport.dart';

void main() {
  test('parse realtime fixture lines', () async {
    final fixture = await File('test/fixtures/realtime_events.jsonl').readAsString();
    final lines = const LineSplitter().convert(fixture).where((e) => e.trim().isNotEmpty);
    final events = lines.map(parseRealtimeEvent).whereType<VoiceTransportEvent>().toList();

    expect(events.length, 4);
    expect(events[0], isA<VoiceAudioDeltaEvent>());
    expect((events[0] as VoiceAudioDeltaEvent).pcm16, [1, 2, 3]);
    expect((events[1] as VoiceAssistantTranscriptDeltaEvent).textDelta, '你好');
    expect((events[2] as VoiceUserTranscriptEvent).text, '用户说话');
    expect(events[3], isA<VoiceUserSpeechStartedEvent>());
  });

  test('connect sends session.update and parses events', () async {
    final incoming = StreamController<dynamic>();
    final sent = <String>[];
    final channel = _FakeChannel(
      stream: incoming.stream,
      onSend: (data) => sent.add(data as String),
    );

    final adapter = OpenAIRealtimeAdapter(
      apiKey: 'sk-test',
      connector: (_, __) => channel,
    );

    await adapter.connect(sessionId: 's1', instructions: 'system prompt');
    expect(sent, isNotEmpty);

    final first = jsonDecode(sent.first) as Map<String, dynamic>;
    expect(first['type'], 'session.update');
    expect((first['session'] as Map<String, dynamic>)['instructions'], 'system prompt');

    final completer = Completer<VoiceTransportEvent>();
    final sub = adapter.events.listen((e) {
      if (!completer.isCompleted) completer.complete(e);
    });

    incoming.add('{"type":"input_audio_buffer.speech_started"}');
    final event = await completer.future;
    expect(event, isA<VoiceUserSpeechStartedEvent>());

    await adapter.appendAudio([1, 2]);
    await adapter.cancelResponse();
    expect(sent.any((e) => e.contains('input_audio_buffer.append')), isTrue);
    expect(sent.any((e) => e.contains('response.cancel')), isTrue);

    await sub.cancel();
    await adapter.dispose();
    await incoming.close();
  });
}

class _FakeChannel implements WebSocketChannel {
  _FakeChannel({required this.stream, required this.onSend}) : sink = _FakeSink(onSend);

  @override
  final Stream stream;

  @override
  final WebSocketSink sink;

  final void Function(dynamic data) onSend;

  @override
  String? get protocol => null;

  @override
  int? get closeCode => null;

  @override
  String? get closeReason => null;

  @override
  Future<void> get ready async {}

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeSink implements WebSocketSink {
  _FakeSink(this._onSend);

  final void Function(dynamic data) _onSend;
  final _done = Completer<void>();

  @override
  void add(dynamic data) => _onSend(data);

  @override
  void addError(Object error, [StackTrace? stackTrace]) {}

  @override
  Future<void> addStream(Stream stream) async {
    await for (final item in stream) {
      add(item);
    }
  }

  @override
  Future close([int? closeCode, String? closeReason]) async {
    if (!_done.isCompleted) _done.complete();
  }

  @override
  Future get done => _done.future;
}
