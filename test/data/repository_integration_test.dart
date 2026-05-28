import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:ai_compansion/data/database/app_database.dart';
import 'package:ai_compansion/data/repositories/message_repository.dart';
import 'package:ai_compansion/domain/models/message.dart';

void main() {
  test('append message updates watch stream', () async {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    final personaId = await db.seedDefaultPersona();
    final sessionId = await db.insertSession(personaId: personaId, title: '测试');
    final messages = MessageRepository(db);

    final future = messages.watchBySession(sessionId).firstWhere((list) => list.isNotEmpty);

    await messages.append(
      sessionId: sessionId,
      role: MessageRole.user,
      source: MessageSource.text,
      content: '你好',
    );

    final list = await future;
    expect(list.length, 1);
    expect(list.first.content, '你好');
    expect(list.first.role, MessageRole.user);
    expect(list.first.source, MessageSource.text);
  });
}
