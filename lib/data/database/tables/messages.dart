import 'package:drift/drift.dart';

import 'sessions.dart';

@TableIndex(name: 'messages_session_id_created_at', columns: {#sessionId, #createdAt})
@TableIndex(name: 'messages_session_id_source', columns: {#sessionId, #source})
class Messages extends Table {
  TextColumn get id => text()();
  TextColumn get sessionId => text().named('session_id').references(Sessions, #id)();
  TextColumn get role => text()();
  TextColumn get source => text()();
  TextColumn get content => text()();
  TextColumn get audioRef => text().named('audio_ref').nullable()();
  DateTimeColumn get createdAt => dateTime().named('created_at')();

  @override
  Set<Column> get primaryKey => {id};
}
