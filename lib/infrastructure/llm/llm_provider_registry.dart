import 'package:http/http.dart' as http;

import 'package:ai_compansion/infrastructure/llm/chat_client.dart';
import 'package:ai_compansion/infrastructure/llm/openai/openai_chat_adapter.dart';
import 'package:ai_compansion/infrastructure/llm/voice_transport.dart';

const openAiProviderId = 'openai';

class LlmProviderRegistry {
  LlmProviderRegistry({
    required ChatClient openAiChat,
    VoiceTransport? openAiVoice,
  })  : _chatClients = {openAiProviderId: openAiChat},
        _voiceTransports = openAiVoice == null ? {} : {openAiProviderId: openAiVoice};

  final Map<String, ChatClient> _chatClients;
  final Map<String, VoiceTransport> _voiceTransports;

  factory LlmProviderRegistry.openAi({
    required String apiKey,
    http.Client? httpClient,
    VoiceTransport? voiceTransport,
  }) {
    return LlmProviderRegistry(
      openAiChat: OpenAIChatAdapter(apiKey: apiKey, httpClient: httpClient),
      openAiVoice: voiceTransport,
    );
  }

  ChatClient chatClient([String provider = openAiProviderId]) {
    final client = _chatClients[provider];
    if (client == null) {
      throw StateError('No ChatClient registered for provider: $provider');
    }
    return client;
  }

  VoiceTransport? voiceTransport([String provider = openAiProviderId]) {
    return _voiceTransports[provider];
  }
}
