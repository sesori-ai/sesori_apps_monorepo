import "package:freezed_annotation/freezed_annotation.dart";

part "sesori_state.freezed.dart";
part "sesori_state.g.dart";

/// `GET /sesori`: the Sesori profiles on a computer and the harnesses Sesori
/// can run on. No profile means Sesori is not set up there yet.
@Freezed(fromJson: true, toJson: true)
sealed class SesoriState with _$SesoriState {
  const factory({
    /// Profiles in use, oldest first.
    required List<SesoriProfileSummary> profiles,

    /// Every harness that serves Sesori's tools, in presentation order.
    required List<SesoriEligibleHarness> eligibleHarnesses,
  }) = _SesoriState;

  factory fromJson(Map<String, dynamic> json) => _$SesoriStateFromJson(json);
}

@Freezed(fromJson: true, toJson: true)
sealed class SesoriProfileSummary with _$SesoriProfileSummary {
  const factory({
    required String id,
    required String name,

    /// The harness Sesori runs on in this profile, kept while its
    /// orchestrator is missing.
    required String pluginId,

    /// How many of the profile's questions and To-dos wait for the user.
    required int openCount,

    /// How many agents work for the profile's orchestrator.
    required int agentCount,

    /// How many skills the profile's agents have learned or been given.
    required int skillCount,

    /// Whether any of the profile's agents has a completed item on its work
    /// list.
    // COMPATIBILITY 2026-12-09 (v2.0.0): 2.0 pre-release bridges omit it, which
    // decodes as false. Make it required once those bridges are gone.
    @Default(false) bool hasCompletedAgentWork,

    /// The session the profile's chat shows, or null while the profile has no
    /// orchestrator: setup failed after storing it, and the bridge starts a
    /// new one at its next start.
    required SesoriOrchestratorSummary? orchestrator,
  }) = _SesoriProfileSummary;

  factory fromJson(Map<String, dynamic> json) => _$SesoriProfileSummaryFromJson(json);
}

/// The orchestrator's session, which the app opens as Sesori's chat.
@Freezed(fromJson: true, toJson: true)
sealed class SesoriOrchestratorSummary with _$SesoriOrchestratorSummary {
  const factory({required String projectId, required String sessionId}) = _SesoriOrchestratorSummary;

  factory fromJson(Map<String, dynamic> json) => _$SesoriOrchestratorSummaryFromJson(json);
}

@Freezed(fromJson: true, toJson: true)
sealed class SesoriEligibleHarness with _$SesoriEligibleHarness {
  const factory({
    required String pluginId,

    /// The harness's display name.
    required String name,

    /// Whether Sesori can start on it now: it is enabled and set up.
    required bool available,
  }) = _SesoriEligibleHarness;

  factory fromJson(Map<String, dynamic> json) => _$SesoriEligibleHarnessFromJson(json);
}
