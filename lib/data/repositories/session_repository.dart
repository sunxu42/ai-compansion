import 'package:drift/drift.dart';

import 'package:ai_compansion/data/database/app_database.dart' as db;
import 'package:ai_compansion/domain/models/session.dart';

class SessionRepository {
  SessionRepository(this._database);

  final db.AppDatabase _database;

  Stream<List<ChatSession>> watchSessions() {
    return _database.watchSessions().map(
          (rows) => rows.map(_toDomain).toList(),
        );
  }

  Future<ChatSession?> getById(String id) async {
    final row =
        await (_database.select(_database.sessions)..where((t) => t.id.equals(id))).getSingleOrNull();
    return row == null ? null : _toDomain(row);
  }

  Future<String> createSession({
    required String personaId,
    required String title,
  }) {
    return _database.insertSession(personaId: personaId, title: title);
  }

  Future<void> touchLastActive(String sessionId) async {
    final now = DateTime.now();
    await (_database.update(_database.sessions)..where((t) => t.id.equals(sessionId))).write(
      db.SessionsCompanion(
        lastActiveAt: Value(now),
        updatedAt: Value(now),
      ),
    );
  }

  Future<void> updateTitle(String sessionId, String title) async {
    final now = DateTime.now();
    await (_database.update(_database.sessions)..where((t) => t.id.equals(sessionId))).write(
      db.SessionsCompanion(
        title: Value(title),
        updatedAt: Value(now),
      ),
    );
  }

  Future<void> deleteSession(String sessionId) async {
    await (_database.delete(_database.messages)..where((t) => t.sessionId.equals(sessionId))).go();
    await (_database.delete(_database.sessions)..where((t) => t.id.equals(sessionId))).go();
  }

  ChatSession _toDomain(db.Session row) => ChatSession(
        id: row.id,
        title: row.title,
        personaId: row.personaId,
        createdAt: row.createdAt,
        updatedAt: row.updatedAt,
        lastActiveAt: row.lastActiveAt,
      );
}
