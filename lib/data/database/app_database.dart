import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

import 'tables/extraction_jobs.dart';
import 'tables/memory_entries.dart';
import 'tables/messages.dart';
import 'tables/personas.dart';
import 'tables/sessions.dart';
import 'tables/settings.dart';

part 'app_database.g.dart';

@DriftDatabase(
  tables: [
    Settings,
    Personas,
    Sessions,
    Messages,
    MemoryEntries,
    ExtractionJobs,
  ],
)
class AppDatabase extends _$AppDatabase {
  AppDatabase(super.e);

  @override
  int get schemaVersion => 1;

  Future<String> seedDefaultPersona() async {
    const id = 'default-persona';
    final existing = await (select(personas)..where((t) => t.id.equals(id))).getSingleOrNull();
    if (existing != null) return id;
    await into(personas).insert(
      PersonasCompanion.insert(
        id: id,
        name: '默认伙伴',
        systemPrompt: '你是一个温暖、简洁的中文语音助手。',
        isDefault: true,
      ),
    );
    return id;
  }

  Future<String> insertSession({required String personaId, required String title}) async {
    final id = const Uuid().v4();
    final now = DateTime.now();
    await into(sessions).insert(
      SessionsCompanion.insert(
        id: id,
        title: title,
        personaId: personaId,
        createdAt: now,
        updatedAt: now,
        lastActiveAt: now,
      ),
    );
    return id;
  }

  Stream<List<Session>> watchSessions() {
    return (select(sessions)..orderBy([(t) => OrderingTerm.desc(t.lastActiveAt)])).watch();
  }
}
