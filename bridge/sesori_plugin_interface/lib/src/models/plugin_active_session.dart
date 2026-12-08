import "package:freezed_annotation/freezed_annotation.dart";

part "plugin_active_session.freezed.dart";
part "plugin_active_session.g.dart";

/// Plugin-side equivalent of [ActiveSession] from `sesori_shared`.
///
/// Represents a root session that is currently active, along with the IDs of
/// its direct child sessions that are also active (busy or retrying).
@freezed
sealed class PluginActiveSession with _$PluginActiveSession {
  const factory({
    required String id,

    /// Whether the main agent itself works. A command it left running in the
    /// background is not its work: it reports in [backgroundCommands].
    @Default(false) bool mainAgentRunning,
    @Default(false) bool awaitingInput,
    @Default(false) bool isRetrying,
    @Default([]) List<String> childSessionIds,

    /// Shell commands left running in the background while the main agent
    /// does not run; empty while it runs.
    @Default([]) List<PluginBackgroundCommand> backgroundCommands,
  }) = _PluginActiveSession;
}

/// A shell command an agent launched in the background that keeps running
/// after the agent's turn ended.
@freezed
sealed class PluginBackgroundCommand with _$PluginBackgroundCommand {
  const factory({
    /// The harness's id for the command, opaque outside the plugin; what
    /// `BackgroundCommandStopPluginApi.stopBackgroundCommand` takes.
    required String id,

    /// The command line, or null when the harness reports none.
    required String? command,

    /// When the plugin saw the command start, or null when unknown.
    required DateTime? startedAt,

    /// Whether `BackgroundCommandStopPluginApi.stopBackgroundCommand` can stop
    /// this command alone.
    required bool stoppable,
  }) = _PluginBackgroundCommand;
}
