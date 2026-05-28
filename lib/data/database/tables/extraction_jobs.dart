import 'package:drift/drift.dart';

import 'sessions.dart';

class ExtractionJobs extends Table {
  TextColumn get id => text()();
  TextColumn get sessionId => text().named('session_id').references(Sessions, #id)();
  TextColumn get status => text()();
  DateTimeColumn get scheduledAt => dateTime().named('scheduled_at')();
  DateTimeColumn get completedAt => dateTime().named('completed_at').nullable()();
  TextColumn get error => text().nullable()();

  @override
  Set<Column> get primaryKey => {id};
}
