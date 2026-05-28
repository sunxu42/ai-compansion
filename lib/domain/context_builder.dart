import 'package:ai_compansion/domain/models/memory_entry.dart';

const userMemoryHeader = '[User memory]';

/// Assembles persona prompt + ranked memories within a character budget.
class ContextBuilder {
  static String build({
    required String personaPrompt,
    required List<MemoryEntryRecord> memories,
    int maxChars = 4000,
  }) {
    final personaPart = personaPrompt.trim();
    if (personaPart.length >= maxChars) {
      return personaPart.substring(0, maxChars);
    }

    if (memories.isEmpty) {
      return personaPart;
    }

    final ranked = List<MemoryEntryRecord>.from(memories)
      ..sort((a, b) {
        final byImportance = b.importance.compareTo(a.importance);
        if (byImportance != 0) return byImportance;
        return b.updatedAt.compareTo(a.updatedAt);
      });

    final headerReserve = personaPart.length + 2 + userMemoryHeader.length + 1;
    var memoryBudget = maxChars - headerReserve;
    if (memoryBudget < 0) memoryBudget = 0;

    final selectedLines = <String>[];
    var used = 0;
    for (final entry in ranked) {
      final line = _formatMemoryLine(entry);
      final extra = selectedLines.isEmpty ? line.length : line.length + 1;
      if (used + extra > memoryBudget) break;
      selectedLines.add(line);
      used += extra;
    }

    if (selectedLines.isEmpty) {
      return personaPart;
    }

    final buffer = StringBuffer()
      ..writeln(personaPart)
      ..writeln()
      ..writeln(userMemoryHeader)
      ..write(selectedLines.join('\n'));

    final result = buffer.toString();
    if (result.length <= maxChars) return result;
    return result.substring(0, maxChars);
  }

  static String _formatMemoryLine(MemoryEntryRecord entry) {
    return '- (${entry.kind.wireValue}) ${entry.content.trim()}';
  }
}
