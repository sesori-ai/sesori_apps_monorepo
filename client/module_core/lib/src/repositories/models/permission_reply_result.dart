/// What became of an answer to a permission request.
enum PermissionReplyResult() {
  /// The bridge took it, or the request was no longer pending and the bridge
  /// names no reason, as an older one never does.
  settled,

  /// Too late: nobody answered in time, so the step was not run.
  unanswered,

  /// Too late: the step was not run, because someone refused it elsewhere or
  /// nobody answered.
  refusedOrUnanswered,

  /// Someone had answered it already.
  alreadyAnswered,
}
