import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:ai_compansion/core/providers.dart';
import 'package:ai_compansion/l10n/app_strings.dart';
class SessionListScreen extends ConsumerWidget {
  const SessionListScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final sessionsAsync = ref.watch(sessionListProvider);

    return Scaffold(
      appBar: AppBar(title: const Text(AppStrings.chatTitle)),
      body: sessionsAsync.when(
        data: (sessions) {
          if (sessions.isEmpty) {
            return const Center(child: Text(AppStrings.sessionEmpty));
          }
          return ListView.separated(
            itemCount: sessions.length,
            separatorBuilder: (_, __) => const Divider(height: 1),
            itemBuilder: (context, index) {
              final session = sessions[index];
              return ListTile(
                title: Text(session.title),
                subtitle: Text(
                  _formatTime(session.lastActiveAt),
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                onTap: () => context.push('/chat/${session.id}'),
              );
            },
          );
        },
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, _) => Center(child: Text('加载失败: $error')),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _createSession(context, ref),
        child: const Icon(Icons.add),
      ),
    );
  }

  Future<void> _createSession(BuildContext context, WidgetRef ref) async {
    try {
      final manager = ref.read(sessionManagerProvider);
      final sessionId = await manager.createSession();
      if (!context.mounted) return;
      context.push('/chat/$sessionId');
    } catch (e) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('创建会话失败: $e')),
      );
    }
  }

  String _formatTime(DateTime time) {
    final local = time.toLocal();
    return '${local.month}/${local.day} ${local.hour.toString().padLeft(2, '0')}:${local.minute.toString().padLeft(2, '0')}';
  }
}

final sessionListProvider = StreamProvider((ref) {
  return ref.watch(sessionManagerProvider).watchSessions();
});
