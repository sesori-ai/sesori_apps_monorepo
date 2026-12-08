import "package:freezed_annotation/freezed_annotation.dart";

import "session_activity_info.dart";

part "sesori_agent_activity.freezed.dart";

/// What Sesori or one of its agents is doing now, read from its session's
/// activity.
@Freezed()
sealed class SesoriAgentActivity with _$SesoriAgentActivity {
  const factory idle() = SesoriAgentIdle;

  /// A turn runs, with [backgroundTasks] sub-agents and commands beside it.
  const factory working({required int backgroundTasks}) = SesoriAgentWorking;
}

extension SesoriAgentActivityLookup on Map<String, Map<String, SessionActivityInfo>> {
  /// What session [sessionId] is doing, from this project-to-session activity
  /// map, which lists only the sessions that are active.
  SesoriAgentActivity activityOf({required String sessionId}) {
    for (final sessions in values) {
      if (sessions[sessionId] case final info? when info.isRunning) {
        return SesoriAgentActivity.working(backgroundTasks: info.backgroundTaskCount);
      }
    }
    return const SesoriAgentActivity.idle();
  }

  /// Whether a turn of one of [sessionIds] ended between [previous] and this
  /// map, the only signal that what the turn did may have changed.
  bool endsTurnOf({
    required Map<String, Map<String, SessionActivityInfo>> previous,
    required Iterable<String> sessionIds,
  }) => sessionIds.any(
    (sessionId) =>
        previous.activityOf(sessionId: sessionId) is SesoriAgentWorking &&
        activityOf(sessionId: sessionId) is SesoriAgentIdle,
  );
}
