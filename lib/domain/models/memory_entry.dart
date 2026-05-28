enum MemoryKind { fact, preference, summary }

class MemoryEntryRecord {
  const MemoryEntryRecord({
    required this.id,
    required this.kind,
    required this.content,
    required this.importance,
    this.sourceSessionId,
    required this.createdAt,
    required this.updatedAt,
    required this.userEdited,
  });

  final String id;
  final MemoryKind kind;
  final String content;
  final double importance;
  final String? sourceSessionId;
  final DateTime createdAt;
  final DateTime updatedAt;
  final bool userEdited;
}

extension MemoryKindCodec on MemoryKind {
  String get wireValue => name;

  static MemoryKind fromWire(String value) =>
      MemoryKind.values.firstWhere((e) => e.name == value);
}
