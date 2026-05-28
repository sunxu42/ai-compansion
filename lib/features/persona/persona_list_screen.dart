import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:ai_compansion/core/providers.dart';
import 'package:ai_compansion/domain/models/persona.dart';
import 'package:ai_compansion/l10n/app_strings.dart';

class PersonaListScreen extends ConsumerWidget {
  const PersonaListScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final personasAsync = ref.watch(personaListProvider);

    return Scaffold(
      appBar: AppBar(title: const Text(AppStrings.personaTitle)),
      body: personasAsync.when(
        data: (personas) {
          if (personas.isEmpty) {
            return const Center(child: Text(AppStrings.personaEmpty));
          }
          return ListView.separated(
            itemCount: personas.length,
            separatorBuilder: (_, __) => const Divider(height: 1),
            itemBuilder: (context, index) {
              final persona = personas[index];
              return ListTile(
                title: Row(
                  children: [
                    Expanded(child: Text(persona.name)),
                    if (persona.isDefault)
                      const Padding(
                        padding: EdgeInsets.only(left: 8),
                        child: Chip(
                          label: Text('默认', style: TextStyle(fontSize: 11)),
                          visualDensity: VisualDensity.compact,
                        ),
                      ),
                  ],
                ),
                subtitle: Text(
                  persona.systemPrompt,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                onTap: () => _showPersonaDialog(context, ref, persona: persona),
                trailing: PopupMenuButton<String>(
                  onSelected: (action) async {
                    final repo = ref.read(personaRepositoryProvider);
                    switch (action) {
                      case 'default':
                        await repo.setDefault(persona.id);
                      case 'delete':
                        if (persona.isDefault) {
                          if (!context.mounted) return;
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(content: Text('请先设置其他人格为默认后再删除')),
                          );
                          return;
                        }
                        final ok = await showDialog<bool>(
                          context: context,
                          builder: (ctx) => AlertDialog(
                            title: const Text('删除人格'),
                            content: Text('确定删除「${persona.name}」吗？'),
                            actions: [
                              TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('取消')),
                              FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('删除')),
                            ],
                          ),
                        );
                        if (ok == true) await repo.delete(persona.id);
                    }
                  },
                  itemBuilder: (_) => [
                    if (!persona.isDefault)
                      const PopupMenuItem(value: 'default', child: Text('设为默认')),
                    if (!persona.isDefault)
                      const PopupMenuItem(value: 'delete', child: Text('删除')),
                  ],
                ),
              );
            },
          );
        },
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('加载失败: $e')),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _showPersonaDialog(context, ref),
        child: const Icon(Icons.add),
      ),
    );
  }

  Future<void> _showPersonaDialog(
    BuildContext context,
    WidgetRef ref, {
    PersonaProfile? persona,
  }) async {
    final isEdit = persona != null;
    final nameController = TextEditingController(text: persona?.name ?? '');
    final promptController = TextEditingController(text: persona?.systemPrompt ?? '');
    var isDefault = persona?.isDefault ?? false;

    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: Text(isEdit ? '编辑人格' : '新建人格'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: nameController,
                  decoration: const InputDecoration(
                    labelText: '名称',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: promptController,
                  maxLines: 5,
                  decoration: const InputDecoration(
                    labelText: '系统提示',
                    border: OutlineInputBorder(),
                  ),
                ),
                if (persona == null || !persona.isDefault)
                  CheckboxListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('设为默认人格'),
                    value: isDefault,
                    onChanged: (v) => setDialogState(() => isDefault = v ?? false),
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
      nameController.dispose();
      promptController.dispose();
      return;
    }

    final repo = ref.read(personaRepositoryProvider);
    final name = nameController.text.trim();
    final prompt = promptController.text.trim();
    if (name.isEmpty || prompt.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('请填写名称和系统提示')),
      );
      nameController.dispose();
      promptController.dispose();
      return;
    }

    if (isEdit) {
      final existing = persona;
      await repo.update(id: existing.id, name: name, systemPrompt: prompt);
      if (isDefault && !existing.isDefault) {
        await repo.setDefault(existing.id);
      }
    } else {
      final id = await repo.insert(
        name: name,
        systemPrompt: prompt,
        isDefault: isDefault,
      );
      if (isDefault) await repo.setDefault(id);
    }

    nameController.dispose();
    promptController.dispose();
  }
}

final personaListProvider = StreamProvider<List<PersonaProfile>>((ref) {
  return ref.watch(personaRepositoryProvider).watchAll();
});
