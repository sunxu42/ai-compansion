import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:ai_compansion/core/providers.dart';
import 'package:ai_compansion/features/debug/audio_debug_screen.dart';
import 'package:ai_compansion/l10n/app_strings.dart';

const _openAiProvider = 'openai';
const _keyMemoryEnabled = 'memory_enabled';
const _keyMemoryIdleMinutes = 'memory_idle_minutes';

class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  final _apiKeyController = TextEditingController();
  final _idleMinutesController = TextEditingController();
  bool _loading = true;
  bool _saving = false;
  bool _memoryEnabled = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  @override
  void dispose() {
    _apiKeyController.dispose();
    _idleMinutesController.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final store = ref.read(credentialStoreProvider);
    final settings = ref.read(settingsRepositoryProvider);

    final key = await store.getApiKey(_openAiProvider);
    final memoryEnabled = await settings.get(_keyMemoryEnabled);
    final idleMinutes = await settings.get(_keyMemoryIdleMinutes);

    if (!mounted) return;
    _apiKeyController.text = key ?? '';
    _memoryEnabled = memoryEnabled != 'false';
    _idleMinutesController.text = idleMinutes ?? '5';
    setState(() => _loading = false);
  }

  Future<void> _saveApiKey() async {
    final key = _apiKeyController.text.trim();
    if (key.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('请输入 API Key')),
      );
      return;
    }

    setState(() => _saving = true);
    try {
      await ref.read(credentialStoreProvider).setApiKey(_openAiProvider, key);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('API Key 已保存')),
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _saveMemorySettings() async {
    final minutes = int.tryParse(_idleMinutesController.text.trim());
    if (minutes == null || minutes < 1) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('空闲间隔请输入大于 0 的整数（分钟）')),
      );
      return;
    }

    final settings = ref.read(settingsRepositoryProvider);
    await settings.set(_keyMemoryEnabled, _memoryEnabled ? 'true' : 'false');
    await settings.set(_keyMemoryIdleMinutes, minutes.toString());

    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('记忆设置已保存')),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text(AppStrings.settingsTitle)),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Text('OpenAI API Key', style: Theme.of(context).textTheme.titleMedium),
                const SizedBox(height: 8),
                TextField(
                  controller: _apiKeyController,
                  obscureText: true,
                  autocorrect: false,
                  enableSuggestions: false,
                  decoration: const InputDecoration(
                    hintText: 'sk-...',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 12),
                FilledButton(
                  onPressed: _saving ? null : _saveApiKey,
                  child: _saving
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Text('保存 API Key'),
                ),
                if (kIsWeb) ...[
                  const SizedBox(height: 12),
                  Text(
                    'API Key 仅保存在本浏览器，清除站点数据将丢失。',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                        ),
                  ),
                ],
                const Divider(height: 32),
                Text('记忆', style: Theme.of(context).textTheme.titleMedium),
                const SizedBox(height: 8),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('自动抽取记忆'),
                  subtitle: const Text('会话空闲后从对话中提取长期记忆'),
                  value: _memoryEnabled,
                  onChanged: (v) => setState(() => _memoryEnabled = v),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: _idleMinutesController,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: '空闲间隔（分钟）',
                    border: OutlineInputBorder(),
                    helperText: '会话无活动多久后触发记忆抽取，默认 5',
                  ),
                ),
                const SizedBox(height: 12),
                FilledButton.tonal(
                  onPressed: _saveMemorySettings,
                  child: const Text('保存记忆设置'),
                ),
                if (kDebugMode) ...[
                  const Divider(height: 32),
                  ListTile(
                    title: const Text('音频调试'),
                    subtitle: const Text('检查麦克风采集电平（仅调试）'),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () {
                      Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => const AudioDebugScreen(),
                        ),
                      );
                    },
                  ),
                ],
              ],
            ),
    );
  }
}
