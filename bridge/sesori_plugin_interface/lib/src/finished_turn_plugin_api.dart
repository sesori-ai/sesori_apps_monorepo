/// Optional support for telling a turn that finished while no bridge ran from
/// one that was cut off. Only for a harness whose turns outlive the bridge and
/// which records how each one ended.
abstract interface class FinishedTurnPluginApi() {
  /// When the newest turn of [sessionId] ran to its end without an error or a
  /// stop. Null when it ended otherwise, has not ended, or the harness can't
  /// tell.
  Future<DateTime?> newestTurnFinishedAt({required String sessionId});
}
