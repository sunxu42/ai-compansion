import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ai_compansion/data/database/app_database.dart';

void main() {
  test('insert default persona and session', () async {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    final personaId = await db.seedDefaultPersona();
    final sessionId = await db.insertSession(personaId: personaId, title: '新对话');
    final sessions = await db.watchSessions().first;
    expect(sessions.length, 1);
    expect(sessions.first.id, sessionId);
  });
}
