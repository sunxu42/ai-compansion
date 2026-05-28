import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

import 'package:ai_compansion/data/database/app_database.dart' as db;
import 'package:ai_compansion/domain/models/persona.dart';

class PersonaRepository {
  PersonaRepository(this._database);

  final db.AppDatabase _database;

  Stream<List<PersonaProfile>> watchAll() {
    return (_database.select(_database.personas)..orderBy([(t) => OrderingTerm.asc(t.name)]))
        .watch()
        .map((rows) => rows.map(_toDomain).toList());
  }

  Future<PersonaProfile?> getById(String id) async {
    final row =
        await (_database.select(_database.personas)..where((t) => t.id.equals(id))).getSingleOrNull();
    return row == null ? null : _toDomain(row);
  }

  Future<PersonaProfile> getOrCreateDefault() async {
    final existing = await getDefault();
    if (existing != null) return existing;
    await _database.seedDefaultPersona();
    return (await getById('default-persona'))!;
  }

  Future<PersonaProfile?> getDefault() async {
    final row = await (_database.select(_database.personas)..where((t) => t.isDefault.equals(true)))
        .getSingleOrNull();
    return row == null ? null : _toDomain(row);
  }

  Future<String> insert({
    required String name,
    required String systemPrompt,
    bool isDefault = false,
  }) async {
    final id = const Uuid().v4();
    if (isDefault) {
      await _clearDefault();
    }
    await _database.into(_database.personas).insert(
          db.PersonasCompanion.insert(
            id: id,
            name: name,
            systemPrompt: systemPrompt,
            isDefault: isDefault,
          ),
        );
    return id;
  }

  Future<void> update({
    required String id,
    String? name,
    String? systemPrompt,
  }) async {
    await (_database.update(_database.personas)..where((t) => t.id.equals(id))).write(
      db.PersonasCompanion(
        name: name == null ? const Value.absent() : Value(name),
        systemPrompt: systemPrompt == null ? const Value.absent() : Value(systemPrompt),
      ),
    );
  }

  Future<void> setDefault(String id) async {
    await _clearDefault();
    await (_database.update(_database.personas)..where((t) => t.id.equals(id))).write(
      const db.PersonasCompanion(isDefault: Value(true)),
    );
  }

  Future<void> delete(String id) async {
    await (_database.delete(_database.personas)..where((t) => t.id.equals(id))).go();
  }

  Future<void> _clearDefault() async {
    await (_database.update(_database.personas)..where((t) => t.isDefault.equals(true))).write(
      const db.PersonasCompanion(isDefault: Value(false)),
    );
  }

  PersonaProfile _toDomain(db.Persona row) => PersonaProfile(
        id: row.id,
        name: row.name,
        systemPrompt: row.systemPrompt,
        isDefault: row.isDefault,
      );
}
