import 'dart:async';
import 'dart:convert';

import 'package:web_socket_channel/io.dart';
import 'package:web_socket_channel/web_socket_channel.dart';

import 'package:ai_compansion/infrastructure/llm/voice_transport.dart';
import 'package:ai_compansion/infrastructure/llm/openai/realtime_events.dart';

class OpenAIRealtimeAdapter implements VoiceTransport {
  OpenAIRealtimeAdapter({
    required this.apiKey,
    this.model = 'gpt-4o-realtime-preview',
    this.baseUrl = 'wss://api.openai.com/v1/realtime',
    WebSocketChannel Function(Uri uri, Map<String, dynamic> headers)? connector,
  }) : _connector = connector ?? _defaultConnector;

  final String apiKey;
  final String model;
  final String baseUrl;
  final WebSocketChannel Function(Uri uri, Map<String, dynamic> headers) _connector;

  WebSocketChannel? _channel;
  StreamSubscription<dynamic>? _subscription;
  final _events = StreamController<VoiceTransportEvent>.broadcast();

  @override
  Stream<VoiceTransportEvent> get events => _events.stream;

  @override
  Future<void> connect({required String sessionId, required String instructions}) async {
    await disconnect();

    final uri = Uri.parse('$baseUrl?model=$model');
    _channel = _connector(uri, {
      'Authorization': 'Bearer $apiKey',
      'OpenAI-Beta': 'realtime=v1',
    });

    _subscription = _channel!.stream.listen(
      (event) {
        if (event is! String) return;
        try {
          final parsed = parseRealtimeEvent(event);
          if (parsed != null) {
            _events.add(parsed);
          }
        } catch (_) {
          // Ignore unknown or malformed server events.
        }
      },
      onError: _events.addError,
    );

    _channel!.sink.add(jsonEncode({
      'type': 'session.update',
      'session': {
        'modalities': ['audio', 'text'],
        'instructions': instructions,
        'input_audio_format': 'pcm16',
        'output_audio_format': 'pcm16',
        'turn_detection': {'type': 'server_vad'},
      },
    }));
  }

  @override
  Future<void> disconnect() async {
    await _subscription?.cancel();
    _subscription = null;
    await _channel?.sink.close();
    _channel = null;
  }

  @override
  Future<void> appendAudio(List<int> pcm16) async {
    final channel = _channel;
    if (channel == null) return;
    if (pcm16.isEmpty) return;
    channel.sink.add(jsonEncode({
      'type': 'input_audio_buffer.append',
      'audio': base64Encode(pcm16),
    }));
  }

  @override
  Future<void> cancelResponse() async {
    final channel = _channel;
    if (channel == null) return;
    channel.sink.add(jsonEncode({'type': 'response.cancel'}));
  }

  Future<void> dispose() async {
    await disconnect();
    await _events.close();
  }
}

WebSocketChannel _defaultConnector(Uri uri, Map<String, dynamic> headers) {
  return IOWebSocketChannel.connect(uri, headers: headers);
}
