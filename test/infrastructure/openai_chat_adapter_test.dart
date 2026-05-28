import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'package:ai_compansion/infrastructure/llm/chat_client.dart';
import 'package:ai_compansion/infrastructure/llm/llm_provider_registry.dart';
import 'package:ai_compansion/infrastructure/llm/openai/chat_models.dart';
import 'package:ai_compansion/infrastructure/llm/openai/openai_chat_adapter.dart';

void main() {
  group('parseSseChatCompletionLine', () {
    test('extracts delta content', () {
      const line =
          'data: {"choices":[{"delta":{"content":"你"}}]}';
      expect(parseSseChatCompletionLine(line), ['你']);
    });

    test('ignores DONE sentinel', () {
      expect(parseSseChatCompletionLine('data: [DONE]'), isEmpty);
    });
  });

  group('OpenAIChatAdapter', () {
    late String fixture;

    setUpAll(() async {
      fixture = await File('test/fixtures/chat_stream.txt').readAsString();
    });

    test('parses streamed SSE from mock client', () async {
      final adapter = OpenAIChatAdapter(
        apiKey: 'sk-test',
        httpClient: MockClient((request) async {
          expect(request.url.path, endsWith('/chat/completions'));
          expect(request.headers['Authorization'], 'Bearer sk-test');
          final decoded = jsonDecode(request.body) as Map<String, dynamic>;
          expect(decoded['stream'], isTrue);
          expect(decoded['model'], 'gpt-4o-mini');
          return http.Response.bytes(
            utf8.encode(fixture),
            200,
            headers: {'content-type': 'text/event-stream; charset=utf-8'},
          );
        }),
      );

      final deltas = await adapter
          .streamCompletion(
            messages: const [ChatTurn(role: 'user', content: '你好')],
            model: 'gpt-4o-mini',
          )
          .toList();

      expect(deltas, ['你', '好', '世界']);
    });

    test('throws on non-200 response', () async {
      final adapter = OpenAIChatAdapter(
        apiKey: 'sk-test',
        httpClient: MockClient((request) async {
          return http.Response('{"error":"invalid"}', 401);
        }),
      );

      expect(
        () => adapter
            .streamCompletion(
              messages: const [ChatTurn(role: 'user', content: 'hi')],
              model: 'gpt-4o-mini',
            )
            .drain(),
        throwsA(isA<OpenAIChatException>()),
      );
    });
  });

  group('LlmProviderRegistry', () {
    test('returns registered OpenAI chat client', () {
      final registry = LlmProviderRegistry.openAi(apiKey: 'sk-test');
      expect(registry.chatClient(), isA<OpenAIChatAdapter>());
      expect(registry.voiceTransport(), isNull);
    });
  });
}
