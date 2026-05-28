import 'package:drift/drift.dart';

import 'sessions.dart';

@TableIndex(name: 'memory_entries_importance_updated_at', columns: {#importance, #updatedAt})
class MemoryEntries extends Table {
  TextColumn get id => text()();
  TextColumn get kind => text()();
  TextColumn get content => text()();
  RealColumn get importance => real()();
  TextColumn get sourceSessionId => text().named('source_session_id').nullable().references(Sessions, #id)();
  DateTimeColumn get createdAt => dateTime().named('created_at')();
  DateTimeColumn get updatedAt => dateTime().named('updated_at')();
  BoolColumn get userEdited => boolean().named('user_edited')();

  @override
  Set<Column> get primaryKey => {id};
}
