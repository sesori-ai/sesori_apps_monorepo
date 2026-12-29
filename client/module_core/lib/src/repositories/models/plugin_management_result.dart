import "package:sesori_auth/sesori_auth.dart";
import "package:sesori_shared/sesori_shared.dart";

sealed class const PluginManagementLoadResult() {
  const factory loading() = PluginManagementLoadResultLoading;

  const factory supported({
    required PluginManagementResponse response,
    required ApiError? refreshError,
  }) = PluginManagementLoadResultSupported;

  const factory unsupported() = PluginManagementLoadResultUnsupported;

  const factory failure({required ApiError error}) = PluginManagementLoadResultFailure;
}

final class const PluginManagementLoadResultLoading() extends PluginManagementLoadResult;

final class const PluginManagementLoadResultSupported({
  required final PluginManagementResponse response,

  /// Non-null when this publication replays a retained snapshot after a
  /// refresh failure against the same bridge identity.
  required final ApiError? refreshError,
}) extends PluginManagementLoadResult;

final class const PluginManagementLoadResultUnsupported() extends PluginManagementLoadResult;

final class const PluginManagementLoadResultFailure({required final ApiError error}) extends PluginManagementLoadResult;

extension PluginManagementLoadResultAccounts on PluginManagementLoadResult {
  /// The added account [accountId] of harness [pluginId]. Null for the
  /// computer's own login, an account no longer listed, and a snapshot that
  /// lists no harnesses.
  HarnessAccountSummary? account({required String pluginId, required String? accountId}) =>
      harnessAccounts(pluginId: pluginId).where((account) => account.id == accountId).firstOrNull;

  /// Whether harness [pluginId] is being stopped.
  bool isStopping({required String pluginId}) => switch (this) {
    PluginManagementLoadResultSupported(:final response) => response.plugins.any(
      (plugin) => plugin.setup.id == pluginId && plugin.runtimeState == PluginRuntimeState.stopping,
    ),
    PluginManagementLoadResultLoading() ||
    PluginManagementLoadResultUnsupported() ||
    PluginManagementLoadResultFailure() => false,
  };

  /// The email of harness [pluginId]'s computer login, when the harness
  /// keeps one.
  String? computerAccountEmail({required String pluginId}) => switch (this) {
    PluginManagementLoadResultSupported(:final response) =>
      response.plugins.where((plugin) => plugin.setup.id == pluginId).firstOrNull?.computerAccountEmail,
    PluginManagementLoadResultLoading() ||
    PluginManagementLoadResultUnsupported() ||
    PluginManagementLoadResultFailure() => null,
  };

  /// The accounts added for harness [pluginId] beside the computer's own
  /// login, oldest first. Empty while the snapshot lists no harnesses.
  List<HarnessAccountSummary> harnessAccounts({required String pluginId}) => switch (this) {
    PluginManagementLoadResultSupported(:final response) =>
      response.plugins.where((plugin) => plugin.setup.id == pluginId).firstOrNull?.accounts ?? const [],
    PluginManagementLoadResultLoading() ||
    PluginManagementLoadResultUnsupported() ||
    PluginManagementLoadResultFailure() => const [],
  };
}

sealed class const PluginManagementMutationResult() {
  const factory success({
    required PluginManagementResponse response,
  }) = PluginManagementMutationResultSuccess;

  const factory notFound() = PluginManagementMutationResultNotFound;

  const factory conflict({
    required PluginLifecycleConflict conflict,
  }) = PluginManagementMutationResultConflict;

  /// The mutation request was sent but its outcome cannot be confirmed by its
  /// response, or its connection/bridge identity fence moved. Snapshot-only
  /// supersession does not invalidate a correlated acknowledgment. Consumers
  /// render uncertainty as requiring refresh, never as rejection or success.
  const factory uncertain() = PluginManagementMutationResultUncertain;

  const factory failure({required ApiError error}) = PluginManagementMutationResultFailure;
}

final class const PluginManagementMutationResultSuccess({required final PluginManagementResponse response})
    extends PluginManagementMutationResult;

final class const PluginManagementMutationResultNotFound() extends PluginManagementMutationResult;

final class const PluginManagementMutationResultConflict({required final PluginLifecycleConflict conflict})
    extends PluginManagementMutationResult;

final class const PluginManagementMutationResultUncertain() extends PluginManagementMutationResult;

final class const PluginManagementMutationResultFailure({required final ApiError error})
    extends PluginManagementMutationResult;

/// Why a plugin authentication start or cancel did not succeed.
sealed class const PluginAuthenticationFailure() {
  /// The bridge does not know this plugin.
  const factory notFound() = PluginAuthenticationFailureNotFound;

  /// The plugin's lifecycle forbids the request right now.
  const factory conflict({
    required PluginAuthenticationConflict conflict,
  }) = PluginAuthenticationFailureConflict;

  /// This plugin does not support interactive authentication.
  const factory unsupported() = PluginAuthenticationFailureUnsupported;

  /// The request may or may not have reached the bridge, so the caller must
  /// not assume either outcome.
  const factory uncertain() = PluginAuthenticationFailureUncertain;

  /// Any other transport or protocol failure, carrying its cause.
  const factory request({required ApiError error}) = PluginAuthenticationFailureRequest;
}

final class const PluginAuthenticationFailureNotFound() extends PluginAuthenticationFailure;

final class const PluginAuthenticationFailureConflict({required final PluginAuthenticationConflict conflict})
    extends PluginAuthenticationFailure;

final class const PluginAuthenticationFailureUnsupported() extends PluginAuthenticationFailure;

final class const PluginAuthenticationFailureUncertain() extends PluginAuthenticationFailure;

final class const PluginAuthenticationFailureRequest({required final ApiError error})
    extends PluginAuthenticationFailure;

sealed class const PluginAuthenticationChallenge();

final class const PluginAuthenticationDeviceCodeChallenge({
  required final Uri verificationUri,
  required final String userCode,
}) extends PluginAuthenticationChallenge;

final class const PluginAuthenticationBrowserChallenge({
  required final Uri authorizationUri,
  required final Uri expectedCallbackUri,
}) extends PluginAuthenticationChallenge;

/// The user opens [authorizationUri] and pastes the code the provider shows
/// after approval. Never auto-driven.
final class const PluginAuthenticationPastedCodeChallenge({required final Uri authorizationUri})
    extends PluginAuthenticationChallenge;

final class const PluginAuthenticationUnsupportedChallenge() extends PluginAuthenticationChallenge;

sealed class const PluginAuthenticationStartResult() {
  const factory challenge({
    required PluginAuthenticationChallenge challenge,
  }) = PluginAuthenticationStartChallenge;

  const factory failed({
    required PluginAuthenticationFailure failure,
  }) = PluginAuthenticationStartFailed;
}

final class const PluginAuthenticationStartChallenge({required final PluginAuthenticationChallenge challenge})
    extends PluginAuthenticationStartResult;

final class const PluginAuthenticationStartFailed({required final PluginAuthenticationFailure failure})
    extends PluginAuthenticationStartResult;

sealed class const PluginAuthenticationCancelResult() {
  const factory success() = PluginAuthenticationCancelSuccess;

  const factory failed({
    required PluginAuthenticationFailure failure,
  }) = PluginAuthenticationCancelFailed;
}

final class const PluginAuthenticationCancelSuccess() extends PluginAuthenticationCancelResult;

final class const PluginAuthenticationCancelFailed({required final PluginAuthenticationFailure failure})
    extends PluginAuthenticationCancelResult;

enum PluginAuthenticationContinuationRejection() {
  noActive,
  wrongKind,
  alreadySubmitted,
}

sealed class const PluginAuthenticationContinuationResult() {
  const factory applied() = PluginAuthenticationContinuationApplied;

  /// The redirect or pasted code failed validation, locally or at the bridge.
  const factory invalidInput() = PluginAuthenticationContinuationInvalidInput;

  const factory notFound() = PluginAuthenticationContinuationNotFound;

  const factory rejected({required PluginAuthenticationContinuationRejection reason}) =
      PluginAuthenticationContinuationRejected;

  const factory uncertain() = PluginAuthenticationContinuationUncertain;

  const factory request({required ApiError error}) = PluginAuthenticationContinuationRequestFailure;
}

final class const PluginAuthenticationContinuationApplied() extends PluginAuthenticationContinuationResult;

final class const PluginAuthenticationContinuationInvalidInput() extends PluginAuthenticationContinuationResult;

final class const PluginAuthenticationContinuationNotFound() extends PluginAuthenticationContinuationResult;

final class const PluginAuthenticationContinuationRejected({
  required final PluginAuthenticationContinuationRejection reason,
}) extends PluginAuthenticationContinuationResult;

final class const PluginAuthenticationContinuationUncertain() extends PluginAuthenticationContinuationResult;

final class const PluginAuthenticationContinuationRequestFailure({required final ApiError error})
    extends PluginAuthenticationContinuationResult;

/// Which login an authentication start signs in.
sealed class const PluginAuthenticationTarget() {
  /// The harness' own login on the computer.
  const factory computer() = PluginAuthenticationTargetComputer;

  /// A new account; a null [label] lets the bridge name it.
  const factory newAccount({required String? label}) = PluginAuthenticationTargetNewAccount;

  /// An account already added, signed in again.
  const factory existingAccount({required String accountId}) = PluginAuthenticationTargetExistingAccount;
}

final class const PluginAuthenticationTargetComputer() extends PluginAuthenticationTarget;

final class const PluginAuthenticationTargetNewAccount({required final String? label})
    extends PluginAuthenticationTarget;

final class const PluginAuthenticationTargetExistingAccount({required final String accountId})
    extends PluginAuthenticationTarget;

sealed class const HarnessAccountRemoveResult() {
  /// Also returned when the bridge no longer has the account: it is gone either way.
  const factory removed() = HarnessAccountRemoveResultRemoved;

  /// The request was sent but its outcome is unknown.
  const factory uncertain() = HarnessAccountRemoveResultUncertain;

  const factory failure({required ApiError error}) = HarnessAccountRemoveResultFailure;
}

final class const HarnessAccountRemoveResultRemoved() extends HarnessAccountRemoveResult;

final class const HarnessAccountRemoveResultUncertain() extends HarnessAccountRemoveResult;

final class const HarnessAccountRemoveResultFailure({required final ApiError error}) extends HarnessAccountRemoveResult;
