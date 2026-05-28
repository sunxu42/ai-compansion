import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:ai_compansion/core/providers.dart';
import 'package:ai_compansion/domain/models/memory_entry.dart';
import 'package:ai_compansion/l10n/app_strings.dart';

class MemoryListScreen extends ConsumerWidget {
  const MemoryListScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final memoriesAsync = ref.watch(memoryListProvider);

    return Scaffold(
      appBar: AppBar(title: const Text(AppStrings.memoryTitle)),
      body: memoriesAsync.when(
        data: (memories) {
          if (memories.isEmpty) {
            return const Center(child: Text(AppStrings.memoryEmpty));
          }
          return ListView.separated(
            itemCount: memories.length,
            separatorBuilder: (_, __) => const Divider(height: 1),
            itemBuilder: (context, index) {
              final entry = memories[index];
              return Dismissible(
                key: ValueKey(entry.id),
                direction: DismissDirection.endToStart,
                background: Container(
                  color: Theme.of(context).colorScheme.error,
                  alignment: Alignment.centerRight,
                  padding: const EdgeInsets.only(right: 20),
                  child: Icon(Icons.delete, color: Theme.of(context).colorScheme.onError),
                ),
                confirmDismiss: (_) async {
                  return await showDialog<bool>(
                        context: context,
                        builder: (ctx) => AlertDialog(
                          title: const Text('删除记忆'),
                          content: const Text('确定删除这条记忆吗？'),
                          actions: [
                            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('取消')),
                            FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('删除')),
                          ],
                        ),
                      ) ??
                      false;
                },
                onDismissed: (_) {
                  ref.read(memoryRepositoryProvider).delete(entry.id);
                },
                child: ListTile(
                  leading: Chip(
                    label: Text(_kindLabel(entry.kind), style: const TextStyle(fontSize: 12)),
                    visualDensity: VisualDensity.compact,
                  ),
                  title: Text(entry.content),
                  subtitle: Text(
                    '重要度 ${entry.importance.toStringAsFixed(1)}'
                    '${entry.userEdited ? ' · 已编辑' : ''}',
                  ),
                  onTap: () => _showEditDialog(context, ref, entry),
                ),
              );
            },
          );
        },
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('加载失败: $e')),
      ),
    );
  }

  Future<void> _showEditDialog(
    BuildContext context,
    WidgetRef ref,
    MemoryEntryRecord entry,
  ) async {
    final contentController = TextEditingController(text: entry.content);
    var kind = entry.kind;
    var importance = entry.importance;

    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: const Text('编辑记忆'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                DropdownButtonFormField<MemoryKind>(
                  initialValue: kind,
                  decoration: const InputDecoration(labelText: '类型'),
                  items: MemoryKind.values
                      .map(
                        (k) => DropdownMenuItem(
                          value: k,
                          child: Text(_kindLabel(k)),
                        ),
                      )
                      .toList(),
                  onChanged: (v) {
                    if (v != null) setDialogState(() => kind = v);
                  },
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: contentController,
                  maxLines: 4,
                  decoration: const InputDecoration(
                    labelText: '内容',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 12),
                Text('重要度 ${importance.toStringAsFixed(2)}'),
                Slider(
                  value: importance,
                  min: 0,
                  max: 1,
                  divisions: 10,
                  onChanged: (v) => setDialogState(() => importance = v),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('取消')),
            FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('保存')),
          ],
        ),
      ),
    );

    if (saved != true || !context.mounted) {
      contentController.dispose();
      return;
    }

    await ref.read(memoryRepositoryProvider).update(
          id: entry.id,
          kind: kind,
          content: contentController.text.trim(),
          importance: importance,
          userEdited: true,
        );
    contentController.dispose();
  }

  String _kindLabel(MemoryKind kind) => switch (kind) {
        MemoryKind.fact => '事实',
        MemoryKind.preference => '偏好',
        MemoryKind.summary => '摘要',
      };
}

final memoryListProvider = StreamProvider<List<MemoryEntryRecord>>((ref) {
  return ref.watch(memoryRepositoryProvider).watchAll();
});
