import "package:freezed_annotation/freezed_annotation.dart";
import "package:sesori_auth/sesori_auth.dart";
import "package:sesori_shared/sesori_shared.dart";

import "../../capabilities/server_connection/request_computer.dart";
import "../../repositories/models/plugin_management_result.dart";
import "../../services/models/plugin_install_state.dart";
import "../../services/plugin_management_service.dart";

part "plugin_management_state.freezed.dart";

@Freezed()
sealed class PluginManagementActionError with _$PluginManagementActionError {
  const factory invalidIdleTimeout() = PluginManagementInvalidIdleTimeout;

  const factory notFound() = PluginManagementActionNotFound;

  const factory conflict({
    required PluginLifecycleConflict conflict,
  }) = PluginManagementActionConflict;

  const factory uncertain() = PluginManagementActionUncertain;

  const factory request({
    required ApiError error,
  }) = PluginManagementActionRequestError;
}

@Freezed()
sealed class PluginManagementRefreshState with _$PluginManagementRefreshState {
  const factory idle() = PluginManagementRefreshIdle;

  const factory failed({
    required ApiError error,
  }) = PluginManagementRefreshFailed;
}

@Freezed()
sealed class PluginManagementActionTarget with _$PluginManagementActionTarget {
  const factory allHarnesses() = PluginManagementActionTargetAllHarnesses;

  const factory harness({
    required String pluginId,
  }) = PluginManagementActionTargetHarness;
}

@Freezed()
sealed class PluginManagementActionState with _$PluginManagementActionState {
  const factory idle() = PluginManagementActionIdle;

  const factory inProgress({
    required PluginManagementActionTarget target,
  }) = PluginManagementActionInProgress;

  const factory failed({
    required PluginManagementActionTarget target,
    required PluginManagementActionError error,
  }) = PluginManagementActionFailed;

  const factory forceConfirmationRequired({
    /// The computer whose harness is asked about.
    required OnlyComputer computer,
    required String pluginId,
    required PluginManagementForceAction action,
    required PluginLifecycleConflict conflict,
    required PluginLifecycleCommandRequest request,
  }) = PluginManagementActionForceConfirmationRequired;
}

@Freezed()
sealed class PluginAuthenticationPresentationError with _$PluginAuthenticationPresentationError {
  const factory notFound() = PluginAuthenticationPresentationNotFound;
  const factory unsupported() = PluginAuthenticationPresentationUnsupported;
  const factory conflict({
    required PluginAuthenticationConflict conflict,
  }) = PluginAuthenticationPresentationConflict;
  const factory uncertain() = PluginAuthenticationPresentationUncertain;
  const factory invalidChallenge() = PluginAuthenticationPresentationInvalidChallenge;
  const factory remote({required String message}) = PluginAuthenticationPresentationRemoteError;
  const factory request({required ApiError error}) = PluginAuthenticationPresentationRequestError;
}

sealed class const PluginAuthenticationChallengePresentation() {
  const factory deviceCode({required PluginAuthenticationDeviceCodeChallenge challenge}) =
      PluginAuthenticationDeviceCodePresentation;
  const factory browser({required PluginAuthenticationBrowserChallenge challenge}) =
      PluginAuthenticationBrowserPresentation;
  const factory pastedCode({required PluginAuthenticationPastedCodeChallenge challenge}) =
      PluginAuthenticationPastedCodePresentation;
  const factory link({required PluginAuthenticationLinkChallenge challenge}) = PluginAuthenticationLinkPresentation;
  const factory updateRequired({required PluginAuthenticationUnsupportedChallenge challenge}) =
      PluginAuthenticationUpdateRequiredPresentation;

  PluginAuthenticationChallenge get challenge;
}

final class const PluginAuthenticationDeviceCodePresentation({
  @override required final PluginAuthenticationDeviceCodeChallenge challenge,
}) extends PluginAuthenticationChallengePresentation;
final class const PluginAuthenticationBrowserPresentation({
  @override required final PluginAuthenticationBrowserChallenge challenge,
}) extends PluginAuthenticationChallengePresentation;
final class const PluginAuthenticationPastedCodePresentation({
  @override required final PluginAuthenticationPastedCodeChallenge challenge,
}) extends PluginAuthenticationChallengePresentation;
final class const PluginAuthenticationLinkPresentation({
  @override required final PluginAuthenticationLinkChallenge challenge,
}) extends PluginAuthenticationChallengePresentation;
final class const PluginAuthenticationUpdateRequiredPresentation({
  @override required final PluginAuthenticationUnsupportedChallenge challenge,
}) extends PluginAuthenticationChallengePresentation;

/// Why a pasted code needs another submission.
enum PluginAuthenticationCodeRetryReason() {
  /// The text is not a single bounded code.
  invalidCode,

  /// The submission failed or its response was lost.
  notConfirmed,
}

enum PluginAuthenticationBrowserRetryReason() {
  launchFailed,
  busy,

  /// The page was closed before it came back.
  pageClosed,
}

@Freezed()
sealed class PluginAuthenticationPresentationState with _$PluginAuthenticationPresentationState {
  const factory idle() = PluginAuthenticationPresentationIdle;
  const factory starting({required String pluginId}) = PluginAuthenticationPresentationStarting;
  const factory challenge({
    required String pluginId,
    required PluginAuthenticationChallengePresentation challenge,
  }) = PluginAuthenticationPresentationChallenge;
  const factory browserOpening({
    required String pluginId,
    required PluginAuthenticationBrowserChallenge challenge,
  }) = PluginAuthenticationPresentationBrowserOpening;
  const factory browserSwitchingToCode({
    required String pluginId,
    required PluginAuthenticationBrowserChallenge challenge,
  }) = PluginAuthenticationPresentationBrowserSwitchingToCode;
  const factory browserWaiting({
    required String pluginId,
    required PluginAuthenticationBrowserChallenge challenge,
  }) = PluginAuthenticationPresentationBrowserWaiting;
  const factory browserFinalizing({
    required String pluginId,
    required PluginAuthenticationBrowserChallenge challenge,
  }) = PluginAuthenticationPresentationBrowserFinalizing;
  const factory browserLaunchFailed({
    required PluginAuthenticationBrowserRetryReason reason,
    required String pluginId,
    required PluginAuthenticationChallenge challenge,
  }) = PluginAuthenticationPresentationBrowserLaunchFailedState;
  const factory codeRetry({
    required String pluginId,
    required PluginAuthenticationPastedCodeChallenge challenge,
    required PluginAuthenticationCodeRetryReason reason,
  }) = PluginAuthenticationPresentationCodeRetry;
  const factory codeSubmitting({
    required String pluginId,
    required PluginAuthenticationPastedCodeChallenge challenge,
  }) = PluginAuthenticationPresentationCodeSubmitting;

  /// The bridge accepted the code; terminal progress settles the login.
  const factory codeSubmitted({
    required String pluginId,
    required PluginAuthenticationPastedCodeChallenge challenge,
  }) = PluginAuthenticationPresentationCodeSubmitted;
  const factory cancelling({
    required String pluginId,
    required PluginAuthenticationChallenge challenge,
  }) = PluginAuthenticationPresentationCancelling;
  const factory cancellingUncertain({
    required String pluginId,
    required PluginAuthenticationChallenge challenge,
  }) = PluginAuthenticationPresentationCancellingUncertain;

  /// [appliesAfterRestart] says the harness was busy and keeps its old login
  /// until it restarts.
  const factory succeeded({
    required String pluginId,
    required bool appliesAfterRestart,
  }) = PluginAuthenticationPresentationSucceeded;
  const factory cancelled({required String pluginId}) = PluginAuthenticationPresentationCancelled;
  const factory failed({
    required String? pluginId,
    required PluginAuthenticationPresentationError error,
  }) = PluginAuthenticationPresentationFailed;
}

@Freezed()
sealed class PluginManagementState with _$PluginManagementState {
  const factory loading() = PluginManagementLoading;

  const factory unsupported() = PluginManagementUnsupported;

  const factory failure({required ApiError error}) = PluginManagementFailure;

  const factory ready({
    required PluginManagementResponse response,
    required PluginManagementRefreshState refresh,
    required PluginManagementActionState globalAction,
    required Map<String, PluginManagementActionState> harnessActions,
    required PluginAuthenticationPresentationState authentication,

    /// The login the last sign-in this cubit started signs in, which names
    /// the one [authentication] shows. Null when none started here, such as
    /// for a sign-in still open from before the settings were reopened.
    required PluginAuthenticationTarget? authenticationTarget,

    /// In-progress installs and retained terminal failures, keyed by plugin id.
    required Map<String, PluginInstallState> installs,
  }) = PluginManagementReady;
}

// Action entries are immutable attempt identities. Refresh keeps the same
// entries; reset drops them so a late completion or sheet cannot claim a retry.
extension PluginManagementReadyActions on PluginManagementReady {
  PluginManagementActionState actionFor({required PluginManagementActionTarget target}) => switch (target) {
    PluginManagementActionTargetAllHarnesses() => globalAction,
    PluginManagementActionTargetHarness(:final pluginId) =>
      harnessActions[pluginId] ?? const PluginManagementActionState.idle(),
  };

  bool get globalControlsBlocked =>
      globalAction.blocksControls || harnessActions.values.any((action) => action.blocksControls);

  bool harnessControlsBlocked({required String pluginId}) =>
      globalAction.blocksControls ||
      (harnessActions[pluginId]?.blocksControls ?? false) ||
      harnessActivityBlocked(pluginId: pluginId);

  // Local owners reserve the target. Management metadata can remain inProgress
  // after a terminal event and failed refresh; remote conflicts belong to the bridge.
  bool harnessActivityBlocked({required String pluginId}) =>
      installs[pluginId] is PluginInstallInProgress || authenticationPluginId == pluginId;

  String? get authenticationPluginId => switch (authentication) {
    PluginAuthenticationPresentationStarting(:final pluginId) ||
    PluginAuthenticationPresentationChallenge(:final pluginId) ||
    PluginAuthenticationPresentationBrowserOpening(:final pluginId) ||
    PluginAuthenticationPresentationBrowserSwitchingToCode(:final pluginId) ||
    PluginAuthenticationPresentationBrowserWaiting(:final pluginId) ||
    PluginAuthenticationPresentationBrowserFinalizing(:final pluginId) ||
    PluginAuthenticationPresentationBrowserLaunchFailedState(:final pluginId) ||
    PluginAuthenticationPresentationCodeRetry(:final pluginId) ||
    PluginAuthenticationPresentationCodeSubmitting(:final pluginId) ||
    PluginAuthenticationPresentationCodeSubmitted(:final pluginId) ||
    PluginAuthenticationPresentationCancelling(:final pluginId) ||
    PluginAuthenticationPresentationCancellingUncertain(:final pluginId) => pluginId,
    PluginAuthenticationPresentationIdle() ||
    PluginAuthenticationPresentationSucceeded() ||
    PluginAuthenticationPresentationCancelled() ||
    PluginAuthenticationPresentationFailed() => null,
  };
}

extension PluginManagementActionStateControls on PluginManagementActionState {
  bool get blocksControls =>
      this is PluginManagementActionInProgress || this is PluginManagementActionForceConfirmationRequired;
}
