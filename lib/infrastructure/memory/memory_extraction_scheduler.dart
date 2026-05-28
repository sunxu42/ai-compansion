import 'dart:async';

import 'package:ai_compansion/data/repositories/session_repository.dart';
import 'package:ai_compansion/infrastructure/memory/memory_extraction_worker.dart';

/// Schedules memory extraction after session idle period.
class MemoryExtractionScheduler {
  MemoryExtractionScheduler({
    required this.worker,
    required this.sessions,
  });

  final MemoryExtractionWorker worker;
  final SessionRepository sessions;

  final Map<String, Timer> _idleTimers = {};

  void onSessionActivity(String sessionId) {
    _idleTimers[sessionId]?.cancel();
    schedule(sessionId);
  }

  void schedule(String sessionId) {
    worker.idleMinutes().then((minutes) {
      _idleTimers[sessionId] = Timer(Duration(minutes: minutes), () async {
        _idleTimers.remove(sessionId);
        await worker.runForSession(sessionId);
      });
    });
  }

  Future<void> flushAll() async {
    for (final timer in _idleTimers.values) {
      timer.cancel();
    }
    _idleTimers.clear();

    final sessionList = await sessions.watchSessions().first;
    for (final session in sessionList) {
      await worker.runForSession(session.id);
    }
  }

  void dispose() {
    for (final timer in _idleTimers.values) {
      timer.cancel();
    }
    _idleTimers.clear();
  }
}
