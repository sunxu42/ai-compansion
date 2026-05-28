import 'package:ai_compansion/data/database/app_database.dart' as db;

class SettingsRepository {
  SettingsRepository(this._database);

  final db.AppDatabase _database;

  Future<String?> get(String key) async {
    final row = await (_database.select(_database.settings)..where((t) => t.key.equals(key)))
        .getSingleOrNull();
    return row?.value;
  }

  Future<void> set(String key, String value) async {
    await _database.into(_database.settings).insertOnConflictUpdate(
          db.SettingsCompanion.insert(key: key, value: value),
        );
  }

  Future<void> delete(String key) async {
    await (_database.delete(_database.settings)..where((t) => t.key.equals(key))).go();
  }
}
