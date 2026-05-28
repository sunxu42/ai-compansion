import 'package:drift/drift.dart';

class Personas extends Table {
  TextColumn get id => text()();
  TextColumn get name => text()();
  TextColumn get systemPrompt => text().named('system_prompt')();
  BoolColumn get isDefault => boolean().named('is_default')();

  @override
  Set<Column> get primaryKey => {id};
}
