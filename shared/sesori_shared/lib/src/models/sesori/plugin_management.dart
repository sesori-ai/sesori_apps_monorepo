import "package:freezed_annotation/freezed_annotation.dart";

import "../../converters/strict_int_json_converter.dart";
import "mcp.dart";
import "plugin_setup_metadata.dart";

part "plugin_management.freezed.dart";
part "plugin_management.g.dart";

enum PluginRuntimeState() {
  disabled,
  blocked,
  dormant,
  starting,
  active,
  degraded,
  stopping,
  failed,
  unknown;

  bool get isEnabled => switch (this) {
    PluginRuntimeState.blocked ||
    PluginRuntimeState.dormant ||
    PluginRuntimeState.starting ||
    PluginRuntimeState.active ||
    PluginRuntimeState.degraded ||
    PluginRuntimeState.stopping ||
    PluginRuntimeState.failed => true,
    PluginRuntimeState.disabled || PluginRuntimeState.unknown => false,
  };

  bool get isRoutable => switch (this) {
    PluginRuntimeState.dormant ||
    PluginRuntimeState.starting ||
    PluginRuntimeState.active ||
    PluginRuntimeState.degraded => true,
    PluginRuntimeState.disabled ||
    PluginRuntimeState.blocked ||
    PluginRuntimeState.stopping ||
    PluginRuntimeState.failed ||
    PluginRuntimeState.unknown => false,
  };
}

enum PluginManagementWorkState() {
  idle,
  busy,
  unknown,
}

enum PluginManagementCapability() {
  lifecycle,
  setupRefresh,
  idleTimeout,
  install,
  authentication,

  /// The harness signs in on a page the user opens, and nothing comes back
  /// through the app. Sent instead of [authentication].
  // COMPATIBILITY 2027-01-01 (v2.0.4): older apps read it as [unknown] and keep
  // showing the setup's action hint; bridges before it never send it.
  linkAuthentication,

  /// The harness can run sessions on added accounts beside the computer's
  /// own login. Older apps read it as [unknown] and show no account UI.
  accounts,

  /// The computer's own login can be signed in again while the harness is
  /// ready, replacing the login it has.
  // COMPATIBILITY 2026-12-15 (v2.0.0): bridges before it never send it, which
  // honestly means no sign-in again; older apps read it as [unknown].
  signInAgain,
  unknown,
}

extension PluginManagementCapabilities on Iterable<PluginManagementCapability> {
  /// Whether the app can sign the computer's own login in, in whichever way.
  bool get signsInComputer =>
      contains(PluginManagementCapability.authentication) || contains(PluginManagementCapability.linkAuthentication);
}

/// Whether a harness offers added accounts, as its plugin declares.
enum HarnessAccountsSupport() {
  supported,

  /// The harness offers accounts, but not on the platform the bridge runs on.
  unavailableOnThisPlatform,
  unknown,
}

/// What the bridge names an added account the user left unnamed.
enum HarnessAccountDefaultName() {
  /// The account's email, once its sign-in completes.
  accountEmail,

  /// "Account N", numbered in the order accounts were added.
  numbered,
  unknown,
}

/// What the user has to know before removing an added account of a harness.
enum HarnessAccountRemovalNotice() {
  /// Removing the account doesn't end its sign-in: Claude keeps it active
  /// until the user ends it on claude.ai.
  claudeAiSignInStaysActive,
  unknown,
}

enum PluginAuthenticationState() {
  idle,
  inProgress,
  unknown,
}

/// Whether the bridge is installing the harness' managed runtime right now,
/// including a startup upgrade the bridge began on its own.
enum PluginInstallActivity() {
  idle,
  inProgress,
  unknown,
}

enum PluginStopMode() {
  safe,
  force,
}

/// Phase of a phone-triggered managed runtime install, streamed via the
/// `plugin.install.progress` SSE event. `completed` and `failed` are terminal.
enum PluginInstallPhase() {
  downloading,
  verifying,
  extracting,
  finalizing,
  completed,
  failed,
  unknown,
}

enum PluginLifecycleConflictReason() {
  inFlight,
  busy,
  workStateUnknown,
  transitioning,

  /// The bridge is updating the harness in the background.
  // COMPATIBILITY 2027-01-02 (v2.0.4): older apps read it as [unknown] and show
  // their general refusal; bridges before it send [transitioning].
  updating,
  notEnabled,
  unsupported,
  unknown,
}

enum PluginAuthenticationConflictReason() {
  inFlight,

  /// The bridge is updating the harness in the background.
  // COMPATIBILITY 2027-01-02 (v2.0.4): older apps read it as [unknown] and show
  // their general refusal; bridges before it send [inFlight].
  updating,
  setupNotRequired,
  unsupported,
  noActive,
  wrongKind,
  alreadySubmitted,

  /// An added account's sign-in needs a harness whose setup is ready.
  // COMPATIBILITY 2026-12-14 (v2.0.0): only apps that know the accounts routes
  // can receive this; an older app would decode it as unknown.
  setupNotReady,
  unknown,
}

/// How far a running managed runtime install got. Only the downloading phase
/// carries data; terminal phases are not progress. On the wire the phase names
/// the variant, so the JSON matches the flat `plugin.install.progress` event.
@Freezed(unionKey: "phase", fallbackUnion: "unknown", fromJson: true, toJson: true)
sealed class PluginInstallProgress with _$PluginInstallProgress {
  /// [receivedBytes] is null only from an older bridge, which reports
  /// [percent] alone; [totalBytes] and [percent] are null while the size is
  /// unknown.
  @FreezedUnionValue("downloading")
  const factory downloading({
    required int? percent,
    required int? receivedBytes,
    required int? totalBytes,
  }) = PluginInstallProgressDownloading;

  @FreezedUnionValue("verifying")
  const factory verifying() = PluginInstallProgressVerifying;

  @FreezedUnionValue("extracting")
  const factory extracting() = PluginInstallProgressExtracting;

  @FreezedUnionValue("finalizing")
  const factory finalizing() = PluginInstallProgressFinalizing;

  /// A phase this build can't name, or no phase reported yet.
  const factory unknown() = PluginInstallProgressUnknown;

  factory fromJson(Map<String, dynamic> json) => _$PluginInstallProgressFromJson(json);
}

@Freezed(fromJson: true, toJson: true)
sealed class PluginManagementMetadata with _$PluginManagementMetadata {
  const factory({
    required PluginSetupMetadata setup,
    @JsonKey(unknownEnumValue: PluginRuntimeState.unknown) required PluginRuntimeState runtimeState,
    @JsonKey(unknownEnumValue: PluginManagementWorkState.unknown) required PluginManagementWorkState workState,
    // COMPATIBILITY 2026-08-12 (v1.8.0): Older bridge payloads omit
    // authenticationState, which honestly means no authentication operation
    // was active. Remove @Default after the minimum supported bridge sends it.
    @JsonKey(unknownEnumValue: PluginAuthenticationState.unknown)
    @Default(PluginAuthenticationState.idle)
    PluginAuthenticationState authenticationState,

    /// An install the bridge is running for this harness, so a client that
    /// joined after its progress events still shows it as installing. A
    /// background update of a harness that is already ready reports idle.
    // COMPATIBILITY 2026-12-11 (v2.0.0): Older bridge payloads omit
    // installActivity (null): they report installs only through progress events,
    // so null says nothing about a running install. Make it non-nullable once the
    // minimum supported bridge sends it.
    @JsonKey(unknownEnumValue: PluginInstallActivity.unknown) required PluginInstallActivity? installActivity,

    /// The latest progress of the install [installActivity] reports, so a
    /// client that joined mid-install shows how far it got. Null while no
    /// install runs, and before the running one reports its first phase.
    // COMPATIBILITY 2026-12-11 (v2.0.0): Older bridge payloads omit
    // installProgress, which reads as null: the client shows their installs
    // without progress, as before. Older clients ignore the field. Nothing to
    // remove later, since null keeps its meaning while no install runs.
    required PluginInstallProgress? installProgress,
    required int idleTimeoutMins,
    required bool hasIdleTimeoutOverride,
    @JsonKey(unknownEnumValue: PluginManagementCapability.unknown)
    required Set<PluginManagementCapability> managementCapabilities,

    /// Where this harness answers MCP inventory; empty when it has no MCP
    /// support.
    // COMPATIBILITY 2026-11-09 (v1.12.0): Older bridge payloads omit mcpScopes;
    // null means the bridge did not report them, so clients keep offering
    // harness-wide MCP as before. Make it non-nullable once the minimum
    // supported bridge sends it.
    @JsonKey(unknownEnumValue: McpScopeKind.unknown) required Set<McpScopeKind>? mcpScopes,
    required String? actionHint,

    /// Why a failed harness could not start, in words its plugin wrote for the
    /// user. Null when the harness has not failed or gave no such reason; older
    /// bridges omit it, which reads the same.
    required String? failureReason,

    /// The accounts added for this harness beside the computer's own login,
    /// oldest first. Empty when none were added or the harness has no
    /// [PluginManagementCapability.accounts].
    // COMPATIBILITY 2026-12-14 (v2.0.0): Bridges before harness accounts omit
    // accounts, which honestly means none were added. Remove @Default once the
    // minimum supported bridge always sends it.
    @Default(<HarnessAccountSummary>[]) List<HarnessAccountSummary> accounts,

    /// Whether this harness offers added accounts. Null when its plugin has no
    /// accounts on any platform.
    // COMPATIBILITY 2026-12-14 (v2.0.0): Bridges before harness accounts omit
    // accountsSupport, which reads as null: no account UI. Nothing to remove
    // later, since null keeps its meaning.
    @JsonKey(unknownEnumValue: HarnessAccountsSupport.unknown) required HarnessAccountsSupport? accountsSupport,

    /// What an unnamed added account is called. Null when the harness has no
    /// accounts; older bridges omit it, which reads the same.
    @JsonKey(unknownEnumValue: HarnessAccountDefaultName.unknown)
    required HarnessAccountDefaultName? accountDefaultName,

    /// What to tell the user before removing an added account. Null when the
    /// harness has nothing to tell.
    // COMPATIBILITY 2026-12-31 (v2.0.3): Older bridges omit it, which reads as
    // null: no notice. Nothing to remove later, since null keeps its meaning.
    @JsonKey(unknownEnumValue: HarnessAccountRemovalNotice.unknown)
    required HarnessAccountRemovalNotice? accountRemovalNotice,

    /// The email of the computer's own login, when the harness keeps one on
    /// this computer. Null when it keeps none, or the harness has no accounts.
    // COMPATIBILITY 2026-12-15 (v2.0.0): Bridges before account emails omit
    // it, which reads as null: no email shown. Nothing to remove later.
    required String? computerAccountEmail,
  }) = _PluginManagementMetadata;

  factory fromJson(Map<String, dynamic> json) => _$PluginManagementMetadataFromJson(json);
}

/// An account added for a harness beside the computer's own login. The bridge
/// keeps its sign-in secret; only the id, the name the user sees and the email
/// its login reports travel.
@Freezed(fromJson: true, toJson: true)
sealed class HarnessAccountSummary with _$HarnessAccountSummary {
  const factory({
    required String id,
    required String label,

    /// The email the account's login reports, when the harness keeps one on
    /// the computer. Null when it keeps none.
    // COMPATIBILITY 2026-12-15 (v2.0.0): Bridges before account emails omit
    // it, which reads as null: no email shown. Nothing to remove later.
    required String? email,
  }) = _HarnessAccountSummary;

  factory fromJson(Map<String, dynamic> json) => _$HarnessAccountSummaryFromJson(json);
}

/// Answer of `GET /plugin/:id/accounts/:accountId/sessions/count`: how many
/// sessions that are not archived run on the account, so removing it can say
/// how many move to the computer's own login.
// COMPATIBILITY 2026-12-14 (v2.0.0): new route; bridges before it answer 404,
// which the app shows as an unknown count.
@Freezed(fromJson: true, toJson: true)
sealed class HarnessAccountSessionCountResponse with _$HarnessAccountSessionCountResponse {
  const factory({required int count}) = _HarnessAccountSessionCountResponse;

  factory fromJson(Map<String, dynamic> json) => _$HarnessAccountSessionCountResponseFromJson(json);
}

/// Body of `POST /plugin/:id/accounts`, which starts signing a new account
/// into a harness.
// COMPATIBILITY 2026-12-14 (v2.0.0): new route; v1.16.0 apps never send it.
@Freezed(fromJson: true, toJson: true, copyWith: false, equal: false, toStringOverride: false)
sealed class AddHarnessAccountRequest with _$AddHarnessAccountRequest {
  static const maxLabelLength = 100;

  /// [label] names the account; without it the bridge uses the name the
  /// harness suggests, else "Account N".
  const factory({
    required String? label,

    /// As [StartPluginAuthenticationRequest.acceptsBrowserReturn].
    // COMPATIBILITY 2026-12-31 (v2.0.3): apps before the browser sign-in omit it, which
    // reads as false: they get a code. Remove @Default once every supported app sends it.
    @Default(false) bool acceptsBrowserReturn,
  }) = _AddHarnessAccountRequest;

  factory fromJson(Map<String, dynamic> json) => _$AddHarnessAccountRequestFromJson(json);
}

/// Body of `POST /plugin/:id/authentication` and
/// `POST /plugin/:id/accounts/:accountId/authentication`, which start a sign-in.
@Freezed(fromJson: true, toJson: true, copyWith: false, equal: false, toStringOverride: false)
sealed class StartPluginAuthenticationRequest with _$StartPluginAuthenticationRequest {
  const factory({
    /// Whether the app can open the harness's sign-in page and pass its return
    /// on, so a harness that offers both may skip the code.
    // COMPATIBILITY 2026-12-31 (v2.0.3): apps before the browser sign-in send an empty
    // body, which reads as false: they get a code. Remove @Default once every supported app sends it.
    @Default(false) bool acceptsBrowserReturn,
  }) = _StartPluginAuthenticationRequest;

  factory fromJson(Map<String, dynamic> json) => _$StartPluginAuthenticationRequestFromJson(json);
}

/// Body of `PATCH /plugin/:id/accounts/:accountId`, which renames an added
/// account. [label] is trimmed, non-empty and at most
/// [AddHarnessAccountRequest.maxLabelLength] characters.
// COMPATIBILITY 2026-12-17 (v2.0.0): new route; an older bridge answers 404.
@Freezed(fromJson: true, toJson: true, copyWith: false, equal: false, toStringOverride: false)
sealed class RenameHarnessAccountRequest with _$RenameHarnessAccountRequest {
  const factory({required String label}) = _RenameHarnessAccountRequest;

  factory fromJson(Map<String, dynamic> json) => _$RenameHarnessAccountRequestFromJson(json);
}

@Freezed(
  unionKey: "type",
  fallbackUnion: "unknown",
  fromJson: true,
  toJson: true,
  copyWith: false,
  equal: false,
  toStringOverride: false,
)
sealed class PluginAuthenticationChallengeResponse with _$PluginAuthenticationChallengeResponse {
  @FreezedUnionValue("deviceCode")
  const factory deviceCode({
    required String verificationUrl,
    required String userCode,
  }) = PluginAuthenticationDeviceCodeChallengeResponse;

  @FreezedUnionValue("browser")
  const factory browser({
    required String authorizationUrl,
    required String expectedCallbackUrl,
  }) = PluginAuthenticationBrowserChallengeResponse;

  /// The user opens [authorizationUrl], approves access, and pastes the code
  /// the provider shows afterwards through [PluginAuthenticationCodeRequest].
  @FreezedUnionValue("pastedCode")
  const factory pastedCode({
    required String authorizationUrl,
  }) = PluginAuthenticationPastedCodeChallengeResponse;

  /// The user opens [authorizationUrl] and approves there; the harness notices by
  /// itself. [matchingCode] is a code the page should show too, if there is one.
  /// With [showsHost] the app says which site the page is on.
  // COMPATIBILITY 2027-01-01 (v2.0.4): only for apps that know
  // [PluginManagementCapability.linkAuthentication]; older ones never start it.
  @FreezedUnionValue("link")
  const factory link({
    required String authorizationUrl,
    required String? matchingCode,
    required bool showsHost,
  }) = PluginAuthenticationLinkChallengeResponse;

  const factory unknown() = PluginAuthenticationUnknownChallengeResponse;

  factory fromJson(Map<String, dynamic> json) {
    if (json["type"] is! String) {
      throw const FormatException("Plugin authentication challenge type is required");
    }
    return _$PluginAuthenticationChallengeResponseFromJson(json);
  }
}

@Freezed(fromJson: true, toJson: true, copyWith: false, equal: false, toStringOverride: false)
sealed class PluginAuthenticationRedirectRequest with _$PluginAuthenticationRedirectRequest {
  static const maxRedirectUrlLength = 4096;

  const factory({required String redirectUrl}) = _PluginAuthenticationRedirectRequest;

  factory fromJson(Map<String, dynamic> json) => _$PluginAuthenticationRedirectRequestFromJson(json);
}

@Freezed(fromJson: true, toJson: true, copyWith: false, equal: false, toStringOverride: false)
sealed class PluginAuthenticationCodeRequest with _$PluginAuthenticationCodeRequest {
  static const maxCodeLength = 512;

  static final _codeSeparators = RegExp(r"[\s\p{Cc}]", unicode: true);

  const factory({required String code}) = _PluginAuthenticationCodeRequest;

  factory fromJson(Map<String, dynamic> json) => _$PluginAuthenticationCodeRequestFromJson(json);

  /// The backend-neutral rule the app and the bridge both apply to pasted
  /// text: the trimmed code, or null when it is empty, longer than
  /// [maxCodeLength], or contains whitespace or control characters. The
  /// plugin validates its own code shape.
  static String? normalizeCode({required String code}) {
    final trimmed = code.trim();
    if (trimmed.isEmpty || trimmed.length > maxCodeLength || _codeSeparators.hasMatch(trimmed)) return null;
    return trimmed;
  }
}

@Freezed(
  unionKey: "type",
  fallbackUnion: "unknown",
  fromJson: true,
  toJson: true,
  copyWith: false,
)
sealed class PluginAuthenticationProgress with _$PluginAuthenticationProgress {
  /// [appliesAfterRestart] is set when the computer signed in again but the
  /// running harness was busy, so it keeps its old login until it restarts.
  @FreezedUnionValue("completed")
  const factory completed({
    // COMPATIBILITY 2026-12-15 (v2.0.0): bridges before sign-in again omit it,
    // which reads as false; older apps ignore it. Remove @Default once the
    // minimum supported bridge always sends it.
    @Default(false) bool appliesAfterRestart,
  }) = PluginAuthenticationCompletedProgress;

  @FreezedUnionValue("failed")
  const factory failed({
    required String message,
  }) = PluginAuthenticationFailedProgress;

  @FreezedUnionValue("cancelled")
  const factory cancelled() = PluginAuthenticationCancelledProgress;

  const factory unknown() = PluginAuthenticationUnknownProgress;

  factory fromJson(Map<String, dynamic> json) => _$PluginAuthenticationProgressFromJson(json);
}

@Freezed(fromJson: true, toJson: true)
sealed class PluginManagementResponse with _$PluginManagementResponse {
  const factory({
    required String snapshotToken,
    required String bridgeId,
    required String? defaultPluginId,
    required int defaultIdleTimeoutMins,
    required List<PluginManagementMetadata> plugins,
  }) = _PluginManagementResponse;

  factory fromJson(Map<String, dynamic> json) => _$PluginManagementResponseFromJson(json);
}

@Freezed(unionKey: "type", fromJson: true, toJson: true, copyWith: false)
sealed class PluginLifecycleCommandRequest with _$PluginLifecycleCommandRequest {
  @FreezedUnionValue("enable")
  const factory enable() = PluginLifecycleEnableRequest;

  @FreezedUnionValue("disable")
  const factory disable({
    required PluginStopMode mode,
  }) = PluginLifecycleDisableRequest;

  @FreezedUnionValue("restart")
  const factory restart({
    required PluginStopMode mode,
  }) = PluginLifecycleRestartRequest;

  @FreezedUnionValue("refresh")
  const factory refresh() = PluginLifecycleRefreshRequest;

  /// Installs the plugin's pinned managed runtime, then enables, re-inspects,
  /// and starts the plugin when ready. Accepted immediately; progress streams
  /// via `plugin.install.progress` SSE and the terminal outcome invalidates
  /// the management snapshot. Only valid for plugins advertising
  /// [PluginManagementCapability.install].
  @FreezedUnionValue("install")
  const factory install() = PluginLifecycleInstallRequest;

  factory fromJson(Map<String, dynamic> json) => _$PluginLifecycleCommandRequestFromJson(json);
}

@Freezed(unionKey: "type", fromJson: true, toJson: true, copyWith: false)
sealed class PluginIdleTimeoutUpdateRequest with _$PluginIdleTimeoutUpdateRequest {
  @FreezedUnionValue("applyAll")
  const factory applyAll({
    @strictIntJsonConverter required int idleTimeoutMins,
  }) = PluginIdleTimeoutApplyAllRequest;

  @FreezedUnionValue("setOverride")
  const factory setOverride({
    required String pluginId,
    @strictIntJsonConverter required int idleTimeoutMins,
  }) = PluginIdleTimeoutSetOverrideRequest;

  @FreezedUnionValue("clearOverride")
  const factory clearOverride({
    required String pluginId,
  }) = PluginIdleTimeoutClearOverrideRequest;

  factory fromJson(Map<String, dynamic> json) => _$PluginIdleTimeoutUpdateRequestFromJson(json);
}

@Freezed(fromJson: true, toJson: true)
sealed class PluginLifecycleConflict with _$PluginLifecycleConflict {
  const factory({
    required String pluginId,
    @JsonKey(unknownEnumValue: PluginLifecycleConflictReason.unknown)
    required List<PluginLifecycleConflictReason> reasons,
    required PluginManagementMetadata current,
  }) = _PluginLifecycleConflict;

  factory fromJson(Map<String, dynamic> json) => _$PluginLifecycleConflictFromJson(json);
}

@Freezed(fromJson: true, toJson: true)
sealed class PluginAuthenticationConflict with _$PluginAuthenticationConflict {
  const factory({
    required String pluginId,
    @JsonKey(unknownEnumValue: PluginAuthenticationConflictReason.unknown)
    required List<PluginAuthenticationConflictReason> reasons,
    required PluginManagementMetadata current,
  }) = _PluginAuthenticationConflict;

  factory fromJson(Map<String, dynamic> json) => _$PluginAuthenticationConflictFromJson(json);
}
