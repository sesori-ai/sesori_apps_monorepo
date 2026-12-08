import "package:freezed_annotation/freezed_annotation.dart";
import "package:sesori_shared/sesori_shared.dart";

import "session_sending.dart";

part "session_activity_info.freezed.dart";

/// Describes the activity state of a single root session.
///
/// Used by the session list to show whether the main agent is running and
/// how many background tasks are active: running child sessions and
/// background commands.
@Freezed()
sealed class SessionActivityInfo with _$SessionActivityInfo {
  const factory({
    @Default(false) bool mainAgentRunning,
    @Default(false) bool awaitingInput,

    /// Running child sessions plus [backgroundCommands].
    @Default(0) int backgroundTaskCount,

    /// Commands the session's agent left running after its turn ended.
    @Default([]) List<ActiveSessionBackgroundCommand> backgroundCommands,
    @Default(false) bool isRetrying,

    /// The shared [ActiveSessionRunningCalculator] rule, applied once where
    /// this info is built.
    required bool isRunning,
    required int? lastUserActivityAt,
    required int? updatedAt,

    /// The bridge's send of this session into another, from any device; null
    /// when it sends none.
    required SessionSending? sending,
  }) = _SessionActivityInfo;
}
