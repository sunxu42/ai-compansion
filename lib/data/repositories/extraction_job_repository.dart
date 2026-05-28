import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

import 'package:ai_compansion/data/database/app_database.dart' as db;

class ExtractionJobRecord {
  const ExtractionJobRecord({
    required this.id,
    required this.sessionId,
    required this.status,
    required this.scheduledAt,
    this.completedAt,
    this.error,
  });

  final String id;
  final String sessionId;
  final String status;
  final DateTime scheduledAt;
  final DateTime? completedAt;
  final String? error;
}

class ExtractionJobRepository {
  ExtractionJobRepository(this._database);

  final db.AppDatabase _database;

  static const statusPending = 'pending';
  static const statusRunning = 'running';
  static const statusDone = 'done';
  static const statusFailed = 'failed';

  Future<DateTime?> lastDoneCompletedAt(String sessionId) async {
    final row = await (_database.select(_database.extractionJobs)
          ..where(
            (t) => t.sessionId.equals(sessionId) & t.status.equals(statusDone),
          )
          ..orderBy([(t) => OrderingTerm.desc(t.completedAt)])
          ..limit(1))
        .getSingleOrNull();
    return row?.completedAt;
  }

  Future<String> createJob(String sessionId, {String status = statusPending}) async {
    final id = const Uuid().v4();
    final now = DateTime.now();
    await _database.into(_database.extractionJobs).insert(
          db.ExtractionJobsCompanion.insert(
            id: id,
            sessionId: sessionId,
            status: status,
            scheduledAt: now,
          ),
        );
    return id;
  }

  Future<void> updateStatus(
    String id, {
    required String status,
    DateTime? completedAt,
    String? error,
  }) async {
    await (_database.update(_database.extractionJobs)..where((t) => t.id.equals(id))).write(
      db.ExtractionJobsCompanion(
        status: Value(status),
        completedAt: completedAt == null ? const Value.absent() : Value(completedAt),
        error: error == null ? const Value.absent() : Value(error),
      ),
    );
  }

  Future<List<String>> sessionIdsWithIncompleteJobs() async {
    final rows = await (_database.select(_database.extractionJobs)
          ..where((t) => t.status.equals(statusPending) | t.status.equals(statusFailed)))
        .get();
    return rows.map((r) => r.sessionId).toSet().toList();
  }
}
