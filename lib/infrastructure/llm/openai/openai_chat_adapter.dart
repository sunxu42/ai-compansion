import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import 'package:ai_compansion/infrastructure/llm/chat_client.dart';
import 'package:ai_compansion/infrastructure/llm/openai/chat_models.dart';

class OpenAIChatException implements Exception {
  OpenAIChatException(this.statusCode, this.body);

  final int statusCode;
  final String body;

  @override
  String toString() => 'OpenAIChatException($statusCode): $body';
}

class OpenAIChatAdapter implements ChatClient {
  OpenAIChatAdapter({
    required this.apiKey,
    http.Client? httpClient,
    this.baseUrl = 'https://api.openai.com/v1',
  }) : _httpClient = httpClient ?? http.Client();

  final String apiKey;
  final http.Client _httpClient;
  final String baseUrl;

  @override
  Stream<String> streamCompletion({
    required List<ChatTurn> messages,
    required String model,
  }) async* {
    final uri = Uri.parse('$baseUrl/chat/completions');
    final body = buildChatCompletionRequest(
      model: model,
      messages: messages
          .map((m) => {'role': m.role, 'content': m.content})
          .toList(growable: false),
    );

    final request = http.Request('POST', uri)
      ..headers.addAll({
        'Authorization': 'Bearer $apiKey',
        'Content-Type': 'application/json',
        'Accept': 'text/event-stream',
      })
      ..body = jsonEncode(body);

    final response = await _httpClient.send(request);
    if (response.statusCode != 200) {
      final errorBody = await response.stream.bytesToString();
      throw OpenAIChatException(response.statusCode, errorBody);
    }

    yield* response.stream
        .transform(utf8.decoder)
        .transform(const LineSplitter())
        .expand(parseSseChatCompletionLine);
  }
}
