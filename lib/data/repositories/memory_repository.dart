import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

import 'package:ai_compansion/data/database/app_database.dart' as db;
import 'package:ai_compansion/domain/models/memory_entry.dart';

class MemoryRepository {
  MemoryRepository(this._database);

  final db.AppDatabase _database;

  Future<List<MemoryEntryRecord>> listAll() async {
    final rows = await (_database.select(_database.memoryEntries)
          ..orderBy([
            (t) => OrderingTerm.desc(t.importance),
            (t) => OrderingTerm.desc(t.updatedAt),
          ]))
        .get();
    return rows.map(_toDomain).toList();
  }

  Stream<List<MemoryEntryRecord>> watchAll() {
    return (_database.select(_database.memoryEntries)
          ..orderBy([
            (t) => OrderingTerm.desc(t.importance),
            (t) => OrderingTerm.desc(t.updatedAt),
          ]))
        .watch()
        .map((rows) => rows.map(_toDomain).toList());
  }

  Future<String> insert({
    required MemoryKind kind,
    required String content,
    required double importance,
    String? sourceSessionId,
    bool userEdited = false,
  }) async {
    final id = const Uuid().v4();
    final now = DateTime.now();
    await _database.into(_database.memoryEntries).insert(
          db.MemoryEntriesCompanion.insert(
            id: id,
            kind: kind.wireValue,
            content: content,
            importance: importance,
            sourceSessionId: Value(sourceSessionId),
            createdAt: now,
            updatedAt: now,
            userEdited: userEdited,
          ),
        );
    return id;
  }

  Future<void> update({
    required String id,
    MemoryKind? kind,
    String? content,
    double? importance,
    bool? userEdited,
  }) async {
    final now = DateTime.now();
    await (_database.update(_database.memoryEntries)..where((t) => t.id.equals(id))).write(
      db.MemoryEntriesCompanion(
        kind: kind == null ? const Value.absent() : Value(kind.wireValue),
        content: content == null ? const Value.absent() : Value(content),
        importance: importance == null ? const Value.absent() : Value(importance),
        userEdited: userEdited == null ? const Value.absent() : Value(userEdited),
        updatedAt: Value(now),
      ),
    );
  }

  Future<void> delete(String id) async {
    await (_database.delete(_database.memoryEntries)..where((t) => t.id.equals(id))).go();
  }

  MemoryEntryRecord _toDomain(db.MemoryEntry row) => MemoryEntryRecord(
        id: row.id,
        kind: MemoryKindCodec.fromWire(row.kind),
        content: row.content,
        importance: row.importance,
        sourceSessionId: row.sourceSessionId,
        createdAt: row.createdAt,
        updatedAt: row.updatedAt,
        userEdited: row.userEdited,
      );
}
