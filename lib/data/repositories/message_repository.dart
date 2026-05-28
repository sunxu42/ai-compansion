import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

import 'package:ai_compansion/data/database/app_database.dart' as db;
import 'package:ai_compansion/domain/models/message.dart';

class MessageRepository {
  MessageRepository(this._database);

  final db.AppDatabase _database;

  Future<List<ChatMessage>> listBySession(String sessionId) async {
    final rows = await (_database.select(_database.messages)
          ..where((t) => t.sessionId.equals(sessionId))
          ..orderBy([(t) => OrderingTerm.asc(t.createdAt)]))
        .get();
    return rows.map(_toDomain).toList();
  }

  Stream<List<ChatMessage>> watchBySession(String sessionId) {
    return (_database.select(_database.messages)
          ..where((t) => t.sessionId.equals(sessionId))
          ..orderBy([(t) => OrderingTerm.asc(t.createdAt)]))
        .watch()
        .map((rows) => rows.map(_toDomain).toList());
  }

  Future<String> append({
    required String sessionId,
    required MessageRole role,
    required MessageSource source,
    required String content,
    String? id,
  }) async {
    final messageId = id ?? const Uuid().v4();
    final now = DateTime.now();
    await _database.into(_database.messages).insert(
          db.MessagesCompanion.insert(
            id: messageId,
            sessionId: sessionId,
            role: role.wireValue,
            source: source.wireValue,
            content: content,
            createdAt: now,
          ),
        );
    await (_database.update(_database.sessions)..where((t) => t.id.equals(sessionId))).write(
      db.SessionsCompanion(
        lastActiveAt: Value(now),
        updatedAt: Value(now),
      ),
    );
    return messageId;
  }

  Future<void> updateContent(String messageId, String content) async {
    await (_database.update(_database.messages)..where((t) => t.id.equals(messageId))).write(
      db.MessagesCompanion(content: Value(content)),
    );
  }

  ChatMessage _toDomain(db.Message row) => ChatMessage(
        id: row.id,
        sessionId: row.sessionId,
        role: MessageRoleCodec.fromWire(row.role),
        source: MessageSourceCodec.fromWire(row.source),
        content: row.content,
        createdAt: row.createdAt,
      );
}
