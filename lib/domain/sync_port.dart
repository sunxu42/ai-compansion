abstract class SyncPort {
  Future<void> push();
  Future<void> pull();
}

class NoopSyncPort implements SyncPort {
  @override
  Future<void> push() async {}

  @override
  Future<void> pull() async {}
}
