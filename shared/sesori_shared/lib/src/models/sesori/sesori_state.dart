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

    /// How many of the profile's questions and To-dos wait for the user.
    required int openCount,

    /// Whether the profile has lost its orchestrator, so its chat has no
    /// session until the bridge recreates one.
    required bool orchestratorMissing,
  }) = _SesoriProfileSummary;

  factory fromJson(Map<String, dynamic> json) => _$SesoriProfileSummaryFromJson(json);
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
