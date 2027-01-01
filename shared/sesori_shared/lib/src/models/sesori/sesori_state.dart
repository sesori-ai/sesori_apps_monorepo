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

    /// Whether `POST /agents/:id/harness` and `POST /agents/:id/model` take a
    /// profile's orchestrator, so the app can move Sesori to another harness
    /// and set its model.
    // COMPATIBILITY 2026-12-18 (v2.0.0): Older bridges omit it because their routes refuse the orchestrator; the
    // app then asks the user to update Sesori. Remove @Default and require the field once all supported bridges send it.
    @Default(false) bool supportsOrchestratorHarness,

    /// Whether the bridge has the `/added-mcp-servers` routes.
    // COMPATIBILITY 2026-12-28 (v2.0.2): Older bridges omit it because they lack the routes; the app then asks the user to
    // update Sesori. Remove @Default and require the field once all supported bridges send it.
    @Default(false) bool supportsAddedMcpServers,

    /// Whether the bridge has the `/added-mcp-servers/sign-in` routes and keeps
    /// such a sign-in going.
    // COMPATIBILITY 2026-12-31 (v2.0.2): Older bridges omit it because they lack the routes; the app then offers only
    // a key. Remove @Default and require the field once all supported bridges send it.
    @Default(false) bool supportsAddedMcpSignIn,

    /// Whether the user may allow an MCP server setup request with another
    /// sign-in than the one it names.
    // COMPATIBILITY 2026-12-31 (v2.0.4): Older bridges omit it because they take only the sign-in the request names; the
    // app then offers no other. Remove @Default and require the field once all supported bridges send it.
    @Default(false) bool supportsAddedMcpSetupSignInChoice,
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

/// The orchestrator's session, which the app opens as Sesori's chat, and its
/// roster id, under which `GET /agents/:id/work` lists its own work.
@Freezed(fromJson: true, toJson: true)
sealed class SesoriOrchestratorSummary with _$SesoriOrchestratorSummary {
  const factory({
    required String agentId,
    required String projectId,
    required String sessionId,

    /// Which of the orchestrator's sessions [sessionId] is: one more on each move,
    /// so of two reports the higher number names the newer session.
    required int sessionNumber,
  }) = _SesoriOrchestratorSummary;

  factory fromJson(Map<String, dynamic> json) => _$SesoriOrchestratorSummaryFromJson(json);
}

/// Why a harness cannot start a Sesori session now.
enum SesoriHarnessUnavailableReason() {
  /// Its runtime is being installed or updated.
  installing,
  notInstalled,

  /// The installed runtime is too old.
  outdated,
  signInRequired,

  /// The runtime is present but unsupported or otherwise unusable.
  unusable,
  failed,

  /// It is stopping for a restart or an idle stop.
  stopping,

  /// It is turned off, or being turned off.
  turnedOff,

  /// Its first setup check since the bridge started still runs.
  checking,

  /// Its setup could not be determined.
  setupUnknown,

  /// A reason this app does not know yet.
  unknown,
}

@Freezed(fromJson: true, toJson: true)
sealed class SesoriEligibleHarness with _$SesoriEligibleHarness {
  const factory({
    required String pluginId,

    /// The harness's display name.
    required String name,

    /// Whether Sesori can start on it now: it is enabled and set up.
    required bool available,

    /// Why Sesori cannot start on it now; null while it is [available].
    // COMPATIBILITY 2026-12-11: older bridges omit it, so an unavailable
    // harness from one has none either.
    @JsonKey(unknownEnumValue: SesoriHarnessUnavailableReason.unknown)
    required SesoriHarnessUnavailableReason? unavailableReason,
  }) = _SesoriEligibleHarness;

  factory fromJson(Map<String, dynamic> json) => _$SesoriEligibleHarnessFromJson(json);
}
