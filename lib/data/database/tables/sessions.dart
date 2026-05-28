import 'package:drift/drift.dart';

import 'personas.dart';

@TableIndex(name: 'sessions_last_active_at', columns: {#lastActiveAt})
class Sessions extends Table {
  TextColumn get id => text()();
  TextColumn get title => text()();
  TextColumn get personaId => text().named('persona_id').references(Personas, #id)();
  DateTimeColumn get createdAt => dateTime().named('created_at')();
  DateTimeColumn get updatedAt => dateTime().named('updated_at')();
  DateTimeColumn get lastActiveAt => dateTime().named('last_active_at')();

  @override
  Set<Column> get primaryKey => {id};
}
