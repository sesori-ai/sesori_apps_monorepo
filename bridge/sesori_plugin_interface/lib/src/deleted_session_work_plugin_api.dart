/// Optional support for a plugin whose `deleteSession` returns while the
/// deleted session's work may still go on. A plugin whose delete waits for that
/// work to end does not implement it.
abstract interface class DeletedSessionWorkPluginApi() {
  /// Completes once nothing of deleted [sessionId] can work any more, at once
  /// when nothing can already. Never fails, and has no time limit: a harness
  /// process shared with other sessions may keep the work alive.
  Future<void> deletedSessionWorkEnded({required String sessionId});
}
