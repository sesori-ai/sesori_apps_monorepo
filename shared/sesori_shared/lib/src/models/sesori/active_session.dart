import "package:freezed_annotation/freezed_annotation.dart";

part "active_session.freezed.dart";
part "active_session.g.dart";

/// A root session that is currently active, along with its direct child sessions
/// that are also active (busy or retrying).
///
/// A session is considered active when either the main agent or any of its
/// direct child tasks are running, or a command it left running in the
/// background still runs. Such a command alone does not make the session
/// Running, though an archive still stops it. Only direct descendants are
/// tracked — deeper nesting is ignored.
@Freezed(fromJson: true, toJson: true)
sealed class ActiveSession with _$ActiveSession {
  const factory({
    required String id,
    @Default(false) bool mainAgentRunning,
    @Default(false) bool awaitingInput,
    @Default([]) List<String> childSessionIds,
    @Default(false) bool isRetrying,
    // COMPATIBILITY 2026-08-13 (v1.8.0): Bridges before v1.8.0 omit active-root
    // ordering facts, which decode to null. Make both non-null once those
    // bridges are unsupported.
    required int? lastUserActivityAt,
    required int? updatedAt,

    /// The send of this session into another that the bridge is running, or
    /// null when it sends none. Bridges that predate it omit it, which reads
    /// as not sending.
    required ActiveSessionSending? sending,

    /// Shell commands the session left running in the background while its
    /// main agent does not run. They do not make the session running: the
    /// main agent's own work, retries and child sessions do.
    // COMPATIBILITY 2026-12-08 (v1.17.0): Bridges before v1.17.0 omit
    // background commands and report them as main-agent work, which the empty
    // default keeps. Make it required once those bridges are unsupported.
    @Default([]) List<ActiveSessionBackgroundCommand> backgroundCommands,
  }) = _ActiveSession;

  factory fromJson(Map<String, dynamic> json) => _$ActiveSessionFromJson(json);
}

/// A shell command an agent launched in the background that keeps running
/// after the agent's turn ended.
@Freezed(fromJson: true, toJson: true)
sealed class ActiveSessionBackgroundCommand with _$ActiveSessionBackgroundCommand {
  const factory({
    /// The id `POST /session/background-command/stop` takes.
    required String id,

    /// The command's first line, at most 200 characters and ending with an
    /// ellipsis when cut; null when the harness reports none.
    required String? command,

    /// When the command started, in epoch ms; null when unknown.
    required int? startedAt,

    /// Whether the bridge can stop this command alone: the harness supports it.
    required bool stoppable,
  }) = _ActiveSessionBackgroundCommand;

  factory fromJson(Map<String, dynamic> json) => _$ActiveSessionBackgroundCommandFromJson(json);
}

/// A send of an active session into another, from its start until the target
/// accepts or the send fails.
@Freezed(fromJson: true, toJson: true)
sealed class ActiveSessionSending with _$ActiveSessionSending {
  const factory({
    /// The target's title when the send started; null when it had none.
    required String? targetTitle,
  }) = _ActiveSessionSending;

  factory fromJson(Map<String, dynamic> json) => _$ActiveSessionSendingFromJson(json);
}
