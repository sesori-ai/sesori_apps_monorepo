import "package:freezed_annotation/freezed_annotation.dart";

import "agent_info.dart";
import "sesori_state.dart";

part "sesori_agent_list.freezed.dart";
part "sesori_agent_list.g.dart";

/// `GET /agents?profile=`: the agents of one Sesori profile, without its
/// orchestrator, its retired agents included.
@Freezed(fromJson: true, toJson: true)
sealed class SesoriAgentList with _$SesoriAgentList {
  const factory({
    /// Oldest first.
    required List<SesoriAgentSummary> agents,

    /// Whether the bridge has `POST /agents/:id/model`, which sets the model
    /// and effort an agent runs on.
    // COMPATIBILITY 2026-12-12 (v2.0.0): Older bridges omit this capability because they have no model route.
    // Remove @Default and require the field once all supported production bridges send it.
    @Default(false) bool supportsSetModel,

    /// The harnesses an agent can move to with `POST /agents/:id/harness`,
    /// the ones `GET /sesori` lists.
    // COMPATIBILITY 2026-12-12 (v2.0.0): Older bridges omit it because they have no harness route; empty means the
    // app offers no harness change. Remove @Default and require the field once all supported bridges send it.
    @Default(<SesoriEligibleHarness>[]) List<SesoriEligibleHarness> harnesses,

    /// Whether the bridge has `POST /agents/:id/account`, which puts an agent
    /// or the orchestrator on another account of its harness.
    // COMPATIBILITY 2026-12-15 (v2.0.0): Older bridges omit this capability because they have no account route.
    // Remove @Default and require the field once all supported production bridges send it.
    @Default(false) bool supportsSetAccount,

    /// Why the profile's orchestrator can't work right now; null when nothing
    /// is known to keep it from working.
    // COMPATIBILITY 2026-12-31 (v2.0.3): Older bridges omit it, which reads as null.
    // Remove this note once all supported production bridges send it.
    required SesoriAgentOutage? orchestratorOutage,
  }) = _SesoriAgentList;

  factory fromJson(Map<String, dynamic> json) => _$SesoriAgentListFromJson(json);
}

@Freezed(fromJson: true, toJson: true)
sealed class SesoriAgentSummary with _$SesoriAgentSummary {
  const factory({
    required String id,
    required String name,

    /// A short tag the orchestrator gave the agent, if any.
    required String? label,

    /// The harness its session runs on.
    required String pluginId,
    required String sessionId,

    /// Which of the agent's sessions [sessionId] is: one more on each move,
    /// so of two reports the higher number names the newer session.
    required int sessionNumber,

    /// Null while it runs.
    required SesoriAgentPauseSummary? pause,

    /// When Sesori retired it, in UTC milliseconds; null while it is on the
    /// roster. A retired agent takes no more work; its history stays readable.
    required int? retiredAt,

    /// Why it can't work right now; null when nothing is known to keep it
    /// from working.
    // COMPATIBILITY 2026-12-31 (v2.0.3): Older bridges omit it, which reads as null.
    // Remove this note once all supported production bridges send it.
    required SesoriAgentOutage? outage,
  }) = _SesoriAgentSummary;

  factory fromJson(Map<String, dynamic> json) => _$SesoriAgentSummaryFromJson(json);
}

/// Why an agent, or the orchestrator, can't work although nobody paused it.
/// The bridge leaves out one that is over, and says so with
/// `SesoriProfilesChanged` when it ends.
@Freezed(unionKey: "type", fallbackUnion: "unknown", fromJson: true, toJson: true)
sealed class SesoriAgentOutage with _$SesoriAgentOutage {
  /// The allowance of its login is used up.
  const factory usedUp({
    /// When it comes back, in UTC milliseconds; null when the harness did not
    /// say.
    required int? resetAt,

    /// The one model it is used up for, as the harness names it; null when it
    /// is used up for all of them.
    required String? limitedModel,
  }) = SesoriAgentOutageUsedUp;

  /// Its last turn ended in an error.
  const factory failed() = SesoriAgentOutageFailed;

  /// A newer bridge's reason this app does not know.
  const factory unknown() = SesoriAgentOutageUnknown;

  factory fromJson(Map<String, dynamic> json) => _$SesoriAgentOutageFromJson(json);
}

/// Who paused an agent.
enum SesoriAgentPausedBy() {
  /// The user, from the app.
  user,

  /// Its orchestrator, through `pause_agent`.
  sesori,

  /// The agent itself, through `pause_self`.
  self,

  /// A newer bridge's value this app does not know.
  unknown,
}

@Freezed(fromJson: true, toJson: true)
sealed class SesoriAgentPauseSummary with _$SesoriAgentPauseSummary {
  const factory({
    /// UTC milliseconds.
    required int pausedAt,
    required String reason,

    /// Who paused it.
    // COMPATIBILITY 2026-12-11 (v2.0.0): bridges before pause_agent and the
    // app's Pause omit it, and on them only the agent itself could pause.
    // Remove the default once no supported bridge predates the field.
    @JsonKey(unknownEnumValue: SesoriAgentPausedBy.unknown)
    @Default(SesoriAgentPausedBy.self)
    SesoriAgentPausedBy pausedBy,
  }) = _SesoriAgentPauseSummary;

  factory fromJson(Map<String, dynamic> json) => _$SesoriAgentPauseSummaryFromJson(json);
}

/// Request body for `POST /agents/:id/model`: the model, with its effort as
/// [AgentModel.variant], that the agent or the orchestrator `:id` runs its
/// next turns on. A null variant
/// runs the model at its default effort. The bridge answers with the agent
/// session's stored `SessionPromptDefaults`, 404 for an unknown agent, and 400
/// when the agent's harness does not offer the model or the effort.
@Freezed(fromJson: true, toJson: true)
sealed class SetAgentModelRequest with _$SetAgentModelRequest {
  const factory({required AgentModel model}) = _SetAgentModelRequest;

  factory fromJson(Map<String, dynamic> json) => _$SetAgentModelRequestFromJson(json);
}

/// Request body for `POST /agents/:id/harness`: moves the agent or the
/// orchestrator `:id` to a new session on the harness [pluginId], on [model]
/// with its effort as [AgentModel.variant], or on the harness's default model
/// when [model] is null, and on the added account [accountId] of that harness,
/// or on the computer's own login when it is null. Its running turn stops
/// first. The bridge answers with the agent's `SesoriAgentSummary` on its new
/// session, 404 for an unknown agent or an account the harness does not have,
/// 400 when the harness cannot run it, is the agent's own, or does not offer
/// the model or the effort, and 409 when its turn did not stop or it is moving
/// already.
@Freezed(fromJson: true, toJson: true)
sealed class SetAgentHarnessRequest with _$SetAgentHarnessRequest {
  const factory({
    required String pluginId,
    required AgentModel? model,

    /// Older apps leave it out, which keeps their move on the computer's own
    /// login, as before.
    required String? accountId,
  }) = _SetAgentHarnessRequest;

  factory fromJson(Map<String, dynamic> json) => _$SetAgentHarnessRequestFromJson(json);
}

/// Request body for `POST /agents/:id/account`: puts the agent or the
/// orchestrator `:id` on the added account [accountId] of its harness, or on
/// the computer's own login when it is null, from its next turn. Its running
/// turn stops first. The bridge answers with the agent's `Session`, 404 for
/// an unknown agent or an account its harness does not have, and 409 when its
/// turn did not stop, its harness kept its process, or it is moving.
@Freezed(fromJson: true, toJson: true)
sealed class SetAgentAccountRequest with _$SetAgentAccountRequest {
  const factory({required String? accountId}) = _SetAgentAccountRequest;

  factory fromJson(Map<String, dynamic> json) => _$SetAgentAccountRequestFromJson(json);
}

/// Why `POST /agents/:id/account` refused to switch the account for now.
enum SetAgentAccountRefusalReason() {
  /// The agent's running turn did not stop.
  turnNotStopped,

  /// The agent is moving to another harness or account already.
  moveInProgress,

  /// The harness still holds the agent's process.
  processKept,
  unknown,
}

/// The 409 body of `POST /agents/:id/account`: why it refused the switch.
@Freezed(fromJson: true, toJson: true)
sealed class SetAgentAccountRefusalResponse with _$SetAgentAccountRefusalResponse {
  const factory({
    @JsonKey(unknownEnumValue: SetAgentAccountRefusalReason.unknown) required SetAgentAccountRefusalReason reason,
  }) = _SetAgentAccountRefusalResponse;

  factory fromJson(Map<String, dynamic> json) => _$SetAgentAccountRefusalResponseFromJson(json);
}
