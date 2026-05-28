import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:ai_compansion/core/providers.dart';
import 'package:ai_compansion/domain/models/message.dart';
import 'package:ai_compansion/domain/session_manager.dart';
import 'package:ai_compansion/features/voice/voice_overlay.dart';
import 'package:ai_compansion/l10n/app_strings.dart';

class ChatDetailScreen extends ConsumerStatefulWidget {
  const ChatDetailScreen({super.key, required this.sessionId});

  final String sessionId;

  @override
  ConsumerState<ChatDetailScreen> createState() => _ChatDetailScreenState();
}

class _ChatDetailScreenState extends ConsumerState<ChatDetailScreen> {
  final _textController = TextEditingController();
  final _inputFocusNode = FocusNode();
  bool _sending = false;
  MessageSource? _sourceFilter;

  @override
  void initState() {
    super.initState();
    _inputFocusNode.addListener(_handleInputFocusChange);
  }

  @override
  void dispose() {
    _textController.dispose();
    _inputFocusNode.removeListener(_handleInputFocusChange);
    _inputFocusNode.dispose();
    super.dispose();
  }

  Future<void> _handleInputFocusChange() async {
    if (!_inputFocusNode.hasFocus) return;
    final voice = ref.read(voiceSessionControllerProvider);
    if (voice.isActive) {
      await voice.stop();
    }
  }

  Future<void> _send() async {
    final text = _textController.text;
    if (text.trim().isEmpty || _sending) return;

    setState(() => _sending = true);
    _textController.clear();

    try {
      await ref.read(sessionManagerProvider).sendText(widget.sessionId, text);
    } on SessionManagerException catch (e) {
      if (!mounted) return;
      if (e.kind == SessionManagerErrorKind.noApiKey) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Text('请先在设置中配置 API Key'),
            action: SnackBarAction(
              label: AppStrings.goSettings,
              onPressed: () => context.go('/settings'),
            ),
          ),
        );
      } else if (e.kind == SessionManagerErrorKind.unauthorized) {
        await showDialog<void>(
          context: context,
          builder: (ctx) => AlertDialog(
            title: const Text('鉴权失败'),
            content: const Text(AppStrings.apiKeyCheck),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(ctx).pop(),
                child: const Text('知道了'),
              ),
              FilledButton(
                onPressed: () {
                  Navigator.of(ctx).pop();
                  context.go('/settings');
                },
                child: const Text(AppStrings.goSettings),
              ),
            ],
          ),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.message)),
        );
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('发送失败: $e')),
      );
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final webVoiceEnabled = ref.watch(webVoiceAvailableProvider);
    final apiKeyReadyAsync = ref.watch(apiKeyConfiguredProvider);
    final apiKeyReady = apiKeyReadyAsync.valueOrNull ?? false;
    final messagesAsync = ref.watch(
      chatMessagesProvider((sessionId: widget.sessionId, sourceFilter: _sourceFilter)),
    );

    return Scaffold(
      appBar: AppBar(title: const Text(AppStrings.chatTitle)),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            child: Row(
              children: [
                _FilterChip(
                  label: '全部',
                  selected: _sourceFilter == null,
                  onSelected: () => setState(() => _sourceFilter = null),
                ),
                const SizedBox(width: 8),
                _FilterChip(
                  label: '语音',
                  selected: _sourceFilter == MessageSource.voice,
                  onSelected: () => setState(() => _sourceFilter = MessageSource.voice),
                ),
                const SizedBox(width: 8),
                _FilterChip(
                  label: '文字',
                  selected: _sourceFilter == MessageSource.text,
                  onSelected: () => setState(() => _sourceFilter = MessageSource.text),
                ),
              ],
            ),
          ),
          if (!apiKeyReady)
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 0, 12, 8),
              child: Card(
                child: ListTile(
                  leading: const Icon(Icons.key),
                  title: const Text(AppStrings.chatNoApiKeyTitle),
                  subtitle: const Text(AppStrings.chatNoApiKeyHint),
                  trailing: TextButton(
                    onPressed: () => context.go('/settings'),
                    child: const Text(AppStrings.goSettings),
                  ),
                ),
              ),
            ),
          Expanded(
            child: messagesAsync.when(
              data: (messages) {
                if (messages.isEmpty) {
                  return const Center(child: Text(AppStrings.chatStartPrompt));
                }
                return ListView.builder(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  itemCount: messages.length,
                  itemBuilder: (context, index) {
                    final message = messages[index];
                    final isUser = message.role == MessageRole.user;
                    return Align(
                      alignment: isUser ? Alignment.centerRight : Alignment.centerLeft,
                      child: Container(
                        margin: const EdgeInsets.symmetric(vertical: 4),
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                        constraints: BoxConstraints(
                          maxWidth: MediaQuery.sizeOf(context).width * 0.8,
                        ),
                        decoration: BoxDecoration(
                          color: isUser
                              ? Theme.of(context).colorScheme.primaryContainer
                              : Theme.of(context).colorScheme.surfaceContainerHighest,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          message.content.isEmpty ? '…' : message.content,
                        ),
                      ),
                    );
                  },
                );
              },
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (error, _) => Center(child: Text('加载失败: $error')),
            ),
          ),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _textController,
                      focusNode: _inputFocusNode,
                      minLines: 1,
                      maxLines: 4,
                      textInputAction: TextInputAction.send,
                      onSubmitted: (_) => _send(),
                      decoration: const InputDecoration(
                        hintText: AppStrings.chatSendHint,
                        border: OutlineInputBorder(),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  IconButton.filled(
                    onPressed: _sending ? null : _send,
                    icon: _sending
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.send),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
      floatingActionButton: kIsWeb && !webVoiceEnabled
          ? null
          : FloatingActionButton.large(
              onPressed: _openVoiceOverlay,
              child: const Icon(Icons.mic),
            ),
    );
  }

  Future<void> _openVoiceOverlay() async {
    await showGeneralDialog<void>(
      context: context,
      barrierDismissible: false,
      barrierLabel: 'voice-overlay',
      pageBuilder: (context, _, __) => VoiceOverlay(
        controller: ref.read(voiceSessionControllerProvider),
        sessionId: widget.sessionId,
        onConnectError: (error) {
          if (kIsWeb) {
            ref.read(webVoiceAvailableProvider.notifier).state = false;
            if (mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Web 语音暂不可用，已自动关闭本会话麦克风入口')),
              );
            }
          }
        },
      ),
    );
  }
}

class _FilterChip extends StatelessWidget {
  const _FilterChip({
    required this.label,
    required this.selected,
    required this.onSelected,
  });

  final String label;
  final bool selected;
  final VoidCallback onSelected;

  @override
  Widget build(BuildContext context) {
    return FilterChip(
      label: Text(label),
      selected: selected,
      onSelected: (_) => onSelected(),
    );
  }
}

typedef ChatMessagesQuery = ({String sessionId, MessageSource? sourceFilter});

final chatMessagesProvider = StreamProvider.family<List<ChatMessage>, ChatMessagesQuery>(
  (ref, query) {
    return ref.watch(sessionManagerProvider).watchMessages(
          query.sessionId,
          sourceFilter: query.sourceFilter,
        );
  },
);

final apiKeyConfiguredProvider = FutureProvider<bool>((ref) async {
  final key = await ref.read(credentialStoreProvider).getApiKey('openai');
  return key != null && key.trim().isNotEmpty;
});
