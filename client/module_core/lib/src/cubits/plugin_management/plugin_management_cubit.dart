import "package:bloc/bloc.dart";
import "package:collection/collection.dart";
import "package:rxdart/rxdart.dart";
import "package:sesori_shared/sesori_shared.dart";

import "../../capabilities/server_connection/request_computer.dart";
import "../../foundation/models/harness_text_edit.dart";
import "../../logging/logging.dart";
import "../../platform/url_launcher.dart";
import "../../repositories/harness_text_draft_repository.dart";
import "../../repositories/models/plugin_management_result.dart";
import "../../services/models/plugin_install_state.dart";
import "../../services/plugin_management_service.dart";
import "plugin_management_state.dart";

class PluginManagementCubit({
  required final PluginManagementService _service,
  required final UrlLauncher _urlLauncher,
  required final HarnessTextDraftRepository _textDrafts,
}) extends Cubit<PluginManagementState> {
  this : super(const PluginManagementState.loading()) {
    _subscriptions
      ..add(_service.snapshots.listen((snapshot) => _onSnapshot(snapshot: snapshot)))
      ..add(_service.installStates.listen((installs) => _onInstallStates(installs: installs)))
      ..add(_service.authenticationTerminal.listen(_onAuthenticationTerminal))
      ..add(_service.authenticationBrowserStates.listen(_onAuthenticationBrowserStates));
  }

  final CompositeSubscription _subscriptions = CompositeSubscription();
  int _authenticationGeneration = 0;
  ({OnlyComputer computer, String pluginId, PluginAuthenticationTarget target})? _lastAuthenticationStart;

  /// The computer an action started now is for. A flow that asks something
  /// first takes it before it asks.
  OnlyComputer get computer => _service.computer;

  /// What the user typed for [edit] on [computer] that could not be saved.
  String? unsavedText({required OnlyComputer computer, required HarnessTextEdit edit}) =>
      _textDrafts.get(bridgeId: computer.bridgeId, edit: edit);

  /// Forgets it, once the user cancelled the edit.
  void dropUnsavedText({required OnlyComputer computer, required HarnessTextEdit edit}) =>
      _textDrafts.remove(bridgeId: computer.bridgeId, edit: edit);

  /// Keeps [text] until its computer has it. Null when nothing was typed.
  void _keepText({required OnlyComputer computer, required HarnessTextEdit edit, required String? text}) {
    if (text == null) return dropUnsavedText(computer: computer, edit: edit);
    _textDrafts.save(bridgeId: computer.bridgeId, edit: edit, text: text);
  }

  /// Forgets [text] once its computer has it, but not a newer text typed since.
  void _dropSavedText({required OnlyComputer computer, required HarnessTextEdit edit, required String? text}) {
    if (unsavedText(computer: computer, edit: edit) == text) dropUnsavedText(computer: computer, edit: edit);
  }

  Future<void> refresh() => _service.refresh();

  /// Signs the harness in to [target]: the computer's login, a new account or
  /// an added one again. All three run the same sign-in challenge. False when
  /// it could not start, which nothing on the page shows.
  Future<bool> startAuthentication({
    required OnlyComputer computer,
    required String pluginId,
    required PluginAuthenticationTarget target,
  }) async {
    final newName = HarnessTextEdit.newAccountName(pluginId: pluginId);
    if (target case PluginAuthenticationTargetNewAccount(:final label)) {
      _keepText(computer: computer, edit: newName, text: label);
    }
    final current = state;
    if (isClosed || current is! PluginManagementReady) return false;
    if (current.authentication is! PluginAuthenticationPresentationIdle &&
        current.authentication is! PluginAuthenticationPresentationFailed &&
        current.authentication is! PluginAuthenticationPresentationSucceeded &&
        current.authentication is! PluginAuthenticationPresentationCancelled) {
      return false;
    }
    if (current.harnessControlsBlocked(pluginId: pluginId)) return false;
    final generation = ++_authenticationGeneration;
    _lastAuthenticationStart = (computer: computer, pluginId: pluginId, target: target);
    emit(
      current.copyWith(
        authentication: PluginAuthenticationPresentationState.starting(pluginId: pluginId),
        authenticationTarget: target,
      ),
    );
    final result = await _service.startAuthentication(pluginId: pluginId, target: target, computer: computer);
    if (target case PluginAuthenticationTargetNewAccount(:final label)
        when result is PluginAuthenticationStartChallenge) {
      _dropSavedText(computer: computer, edit: newName, text: label);
    }
    if (isClosed) return true;
    final latest = state;
    if (latest is! PluginManagementReady) return true;
    final currentAuthentication = latest.authentication;
    if (generation != _authenticationGeneration ||
        currentAuthentication is! PluginAuthenticationPresentationStarting ||
        currentAuthentication.pluginId != pluginId) {
      return true;
    }
    final challenge = _service.authenticationChallenges.valueOrNull?[pluginId];
    switch (result) {
      // A sign-in already open elsewhere in the app refuses a new one. When both
      // are for the computer's own login, it goes on here instead.
      case PluginAuthenticationStartFailed(failure: PluginAuthenticationFailureRequest())
          when target is PluginAuthenticationTargetComputer && _service.signsInComputer(pluginId: pluginId):
      case PluginAuthenticationStartChallenge():
        final presentation = challenge == null ? null : _presentationForChallenge(challenge);
        if (presentation == null) {
          _setAuthenticationFailure(
            pluginId: pluginId,
            error: const PluginAuthenticationPresentationError.invalidChallenge(),
          );
          return true;
        }
        _setAuthentication(
          challenge is PluginAuthenticationBrowserChallenge
              ? _browserPresentation(
                  pluginId: pluginId,
                  challenge: challenge,
                  browserState: _service.authenticationBrowserStates.valueOrNull?[pluginId],
                )
              : PluginAuthenticationPresentationState.challenge(pluginId: pluginId, challenge: presentation),
        );
        // There is nothing to read or copy first.
        if (challenge is PluginAuthenticationLinkChallenge) await launchAuthenticationBrowser();
      case PluginAuthenticationStartFailed(:final failure):
        _setAuthenticationFailure(
          pluginId: pluginId,
          error: _presentationErrorFor(failure: failure),
        );
    }
    return true;
  }

  /// Starts [pluginId]'s sign-in again for the login and the computer its last
  /// start targeted.
  Future<void> retryAuthentication({required String pluginId}) {
    final last = _lastAuthenticationStart;
    final (:computer, :target) = last != null && last.pluginId == pluginId
        ? (computer: last.computer, target: last.target)
        : (computer: this.computer, target: const PluginAuthenticationTarget.computer());
    return startAuthentication(computer: computer, pluginId: pluginId, target: target);
  }

  Future<void> launchAuthenticationBrowser() async {
    final current = state;
    if (isClosed || current is! PluginManagementReady) return;
    final challenge = _authenticationChallengeData(current.authentication);
    if (challenge == null) return;
    switch (challenge.challenge) {
      case PluginAuthenticationBrowserChallenge():
        await _service.retryBrowserAuthentication(pluginId: challenge.pluginId);
      case PluginAuthenticationDeviceCodeChallenge(verificationUri: final uri) ||
          PluginAuthenticationPastedCodeChallenge(authorizationUri: final uri) ||
          PluginAuthenticationLinkChallenge(authorizationUri: final uri):
        final generation = _authenticationGeneration;
        bool launched;
        try {
          launched = await _urlLauncher.launch(uri);
        } on Object catch (error, stackTrace) {
          logw(
            "Failed to open the harness sign-in page",
            ExternalLinkLaunchFailure(url: uri, innerError: error),
            stackTrace,
          );
          launched = false;
        }
        if (isClosed || generation != _authenticationGeneration) return;
        final latest = state;
        if (latest is! PluginManagementReady) return;
        final latestChallenge = _authenticationChallengeData(latest.authentication);
        if (latestChallenge?.pluginId != challenge.pluginId || latestChallenge?.challenge != challenge.challenge) {
          return;
        }
        if (latest.authentication is! PluginAuthenticationPresentationChallenge &&
            latest.authentication is! PluginAuthenticationPresentationCodeRetry &&
            latest.authentication is! PluginAuthenticationPresentationBrowserLaunchFailedState) {
          return;
        }
        if (launched) {
          // The page is open now, so an earlier failure to open it is over.
          if (latest.authentication is PluginAuthenticationPresentationBrowserLaunchFailedState) {
            _setAuthentication(
              PluginAuthenticationPresentationState.challenge(
                pluginId: challenge.pluginId,
                challenge: _presentationForChallenge(challenge.challenge),
              ),
            );
          }
          return;
        }
        _setAuthentication(
          PluginAuthenticationPresentationState.browserLaunchFailed(
            reason: PluginAuthenticationBrowserRetryReason.launchFailed,
            pluginId: challenge.pluginId,
            challenge: challenge.challenge,
          ),
        );
      case PluginAuthenticationUnsupportedChallenge():
        return;
    }
  }

  /// Goes on with the harness's way with a code instead of the open browser
  /// sign-in.
  Future<void> useAuthenticationCode() async {
    final current = state;
    if (isClosed || current is! PluginManagementReady) return;
    final data = _authenticationChallengeData(current.authentication);
    if (data == null || data.challenge is! PluginAuthenticationBrowserChallenge) return;
    await _service.useAuthenticationCode(pluginId: data.pluginId);
  }

  /// Submits the code the user pasted for a pasted-code challenge. Invalid or
  /// unconfirmed submissions keep the field editable with a hint.
  Future<void> submitAuthenticationCode({required String code}) async {
    final current = state;
    if (isClosed || current is! PluginManagementReady) return;
    final authentication = current.authentication;
    final data = _authenticationChallengeData(authentication);
    final challenge = data?.challenge;
    if (data == null ||
        challenge is! PluginAuthenticationPastedCodeChallenge ||
        authentication is! PluginAuthenticationPresentationChallenge &&
            authentication is! PluginAuthenticationPresentationCodeRetry &&
            authentication is! PluginAuthenticationPresentationBrowserLaunchFailedState) {
      return;
    }
    final pluginId = data.pluginId;
    final submitting = PluginAuthenticationPresentationState.codeSubmitting(pluginId: pluginId, challenge: challenge);
    _setAuthentication(submitting);
    final result = await _service.submitAuthenticationCode(pluginId: pluginId, code: code);
    final latest = state;
    if (isClosed || latest is! PluginManagementReady || !identical(latest.authentication, submitting)) return;
    switch (result) {
      case PluginAuthenticationContinuationApplied() ||
          PluginAuthenticationContinuationRejected(reason: PluginAuthenticationContinuationRejection.alreadySubmitted):
        _setAuthentication(
          PluginAuthenticationPresentationState.codeSubmitted(pluginId: pluginId, challenge: challenge),
        );
      case PluginAuthenticationContinuationInvalidInput():
        _setAuthentication(
          PluginAuthenticationPresentationState.codeRetry(
            pluginId: pluginId,
            challenge: challenge,
            reason: PluginAuthenticationCodeRetryReason.invalidCode,
          ),
        );
      // The code may have landed; a resubmission then reports alreadySubmitted.
      case PluginAuthenticationContinuationUncertain() || PluginAuthenticationContinuationRequestFailure():
        _setAuthentication(
          PluginAuthenticationPresentationState.codeRetry(
            pluginId: pluginId,
            challenge: challenge,
            reason: PluginAuthenticationCodeRetryReason.notConfirmed,
          ),
        );
      // The service settles a login the bridge no longer runs.
      case PluginAuthenticationContinuationNotFound():
        _setAuthenticationFailure(pluginId: pluginId, error: const PluginAuthenticationPresentationError.notFound());
      case PluginAuthenticationContinuationRejected():
        _setAuthenticationFailure(pluginId: pluginId, error: const PluginAuthenticationPresentationError.uncertain());
    }
  }

  Future<void> cancelAuthentication() async {
    final current = state;
    if (isClosed || current is! PluginManagementReady) return;
    if (current.authentication is PluginAuthenticationPresentationCancelling) return;
    final challenge = _authenticationChallengeData(current.authentication);
    if (challenge == null) return;
    final generation = _authenticationGeneration;
    _setAuthentication(
      PluginAuthenticationPresentationState.cancelling(
        pluginId: challenge.pluginId,
        challenge: challenge.challenge,
      ),
    );
    final result = await _service.cancelAuthentication(pluginId: challenge.pluginId);
    final latestAuthentication = switch (state) {
      PluginManagementReady(:final authentication) => authentication,
      PluginManagementLoading() || PluginManagementUnsupported() || PluginManagementFailure() => null,
    };
    if (isClosed ||
        generation != _authenticationGeneration ||
        latestAuthentication is! PluginAuthenticationPresentationCancelling ||
        latestAuthentication.pluginId != challenge.pluginId) {
      return;
    }
    switch (result) {
      case PluginAuthenticationCancelSuccess():
        break;
      // An uncertain cancel is not a failure: the request may still have
      // landed, so keep the challenge on screen in its uncertain form.
      case PluginAuthenticationCancelFailed(failure: PluginAuthenticationFailureUncertain()):
        _setAuthentication(
          PluginAuthenticationPresentationState.cancellingUncertain(
            pluginId: challenge.pluginId,
            challenge: challenge.challenge,
          ),
        );
      case PluginAuthenticationCancelFailed(:final failure):
        _setAuthenticationFailure(
          pluginId: challenge.pluginId,
          error: _presentationErrorFor(failure: failure),
        );
    }
  }

  /// Start and cancel present the same failures the same way.
  PluginAuthenticationPresentationError _presentationErrorFor({required PluginAuthenticationFailure failure}) {
    return switch (failure) {
      PluginAuthenticationFailureNotFound() => const PluginAuthenticationPresentationError.notFound(),
      PluginAuthenticationFailureConflict(:final conflict) => PluginAuthenticationPresentationError.conflict(
        conflict: conflict,
      ),
      PluginAuthenticationFailureUnsupported() => const PluginAuthenticationPresentationError.unsupported(),
      PluginAuthenticationFailureUncertain() => const PluginAuthenticationPresentationError.uncertain(),
      PluginAuthenticationFailureRequest(:final error) => PluginAuthenticationPresentationError.request(error: error),
    };
  }

  void dismissAuthentication() => _setAuthentication(const PluginAuthenticationPresentationState.idle());

  Future<void> enable({required String pluginId}) => _runCommand(
    computer: computer,
    pluginId: pluginId,
    request: const PluginLifecycleCommandRequest.enable(),
    forceAction: null,
    replacePendingConfirmation: false,
  );

  Future<void> disable({required String pluginId}) => _runCommand(
    computer: computer,
    pluginId: pluginId,
    request: const PluginLifecycleCommandRequest.disable(mode: PluginStopMode.safe),
    forceAction: PluginManagementForceAction.disable,
    replacePendingConfirmation: false,
  );

  Future<void> restart({required String pluginId}) => _runCommand(
    computer: computer,
    pluginId: pluginId,
    request: const PluginLifecycleCommandRequest.restart(mode: PluginStopMode.safe),
    forceAction: PluginManagementForceAction.restart,
    replacePendingConfirmation: false,
  );

  /// Installs the harness' managed runtime. The bridge accepts immediately;
  /// phase progress arrives through [PluginManagementReady.installs].
  Future<void> install({required String pluginId}) => _runCommand(
    computer: computer,
    pluginId: pluginId,
    request: const PluginLifecycleCommandRequest.install(),
    forceAction: null,
    replacePendingConfirmation: false,
  );

  Future<void> refreshSetup({required String pluginId}) => _runCommand(
    computer: computer,
    pluginId: pluginId,
    request: const PluginLifecycleCommandRequest.refresh(),
    forceAction: null,
    replacePendingConfirmation: false,
  );

  /// Removes an added account. Its new list arrives with the next management
  /// snapshot; only a failure is kept on the harness' action. False when it
  /// could not start.
  Future<bool> removeAccount({
    required OnlyComputer computer,
    required String pluginId,
    required String accountId,
  }) async {
    final target = PluginManagementActionTarget.harness(pluginId: pluginId);
    final pending = _beginAction(target: target, replacePendingConfirmation: false);
    if (pending == null) return false;
    final result = await _service.removeAccount(pluginId: pluginId, accountId: accountId, computer: computer);
    if (!_ownsAction(target: target, action: pending)) return true;
    _setAction(
      target: target,
      action: switch (result) {
        HarnessAccountRemoveResultRemoved() => const PluginManagementActionState.idle(),
        HarnessAccountRemoveResultUncertain() => PluginManagementActionState.failed(
          target: target,
          error: const PluginManagementActionError.uncertain(),
        ),
        HarnessAccountRemoveResultFailure(:final error) => PluginManagementActionState.failed(
          target: target,
          error: PluginManagementActionError.request(error: error),
        ),
      },
    );
    return true;
  }

  /// Renames an added account and answers whether it was. Only its name
  /// changes, so it runs beside a sign-in or a harness action. The new name
  /// arrives with the next management snapshot.
  Future<bool> renameAccount({
    required OnlyComputer computer,
    required String pluginId,
    required String accountId,
    required String label,
  }) async {
    final edit = HarnessTextEdit.accountName(pluginId: pluginId, accountId: accountId);
    _keepText(computer: computer, edit: edit, text: label);
    final error = await _service.renameAccount(
      pluginId: pluginId,
      accountId: accountId,
      label: label,
      computer: computer,
    );
    if (error != null) {
      logw("Couldn't rename a harness account", error);
      return false;
    }
    _dropSavedText(computer: computer, edit: edit, text: label);
    return true;
  }

  /// How many unarchived sessions use the account, or null when unknown.
  Future<int?> countAccountSessions({required String pluginId, required String accountId}) =>
      _service.countAccountSessions(pluginId: pluginId, accountId: accountId);

  /// The timeout changes answer false when they could not start.
  Future<bool> applyIdleTimeoutToAll({
    required OnlyComputer computer,
    required PluginManagementIdleTimeoutInput input,
  }) => _runTimeoutPlan(
    computer: computer,
    target: const PluginManagementActionTarget.allHarnesses(),
    edit: const HarnessTextEdit.defaultIdleTimeout(),
    text: _minutesTyped(input: input),
    plan: _service.planApplyAllIdleTimeout(input: input),
  );

  Future<bool> setIdleTimeoutOverride({
    required OnlyComputer computer,
    required String pluginId,
    required PluginManagementIdleTimeoutInput input,
  }) => _runTimeoutPlan(
    computer: computer,
    target: PluginManagementActionTarget.harness(pluginId: pluginId),
    edit: HarnessTextEdit.idleTimeout(pluginId: pluginId),
    text: _minutesTyped(input: input),
    plan: _service.planSetIdleTimeoutOverride(pluginId: pluginId, input: input),
  );

  Future<bool> clearIdleTimeoutOverride({required OnlyComputer computer, required String pluginId}) => _runTimeoutPlan(
    computer: computer,
    target: PluginManagementActionTarget.harness(pluginId: pluginId),
    edit: HarnessTextEdit.idleTimeout(pluginId: pluginId),
    text: null,
    plan: _service.planClearIdleTimeoutOverride(pluginId: pluginId),
  );

  /// False when [confirmation] no longer applies and nothing was sent.
  Future<bool> confirmForce({required PluginManagementActionForceConfirmationRequired confirmation}) async {
    final target = PluginManagementActionTarget.harness(pluginId: confirmation.pluginId);
    if (!_ownsAction(target: target, action: confirmation)) return false;
    return await _runCommand(
      computer: confirmation.computer,
      pluginId: confirmation.pluginId,
      request: confirmation.request,
      forceAction: null,
      replacePendingConfirmation: true,
    );
  }

  void dismissForceConfirmation({required PluginManagementActionForceConfirmationRequired confirmation}) {
    final target = PluginManagementActionTarget.harness(pluginId: confirmation.pluginId);
    if (!_ownsAction(target: target, action: confirmation)) return;
    _setAction(target: target, action: const PluginManagementActionState.idle());
  }

  void dismissActionError({required PluginManagementActionFailed failure}) {
    if (!_ownsAction(target: failure.target, action: failure)) return;
    _setAction(target: failure.target, action: const PluginManagementActionState.idle());
  }

  void dismissRefreshError() {
    if (isClosed) return;
    final current = state;
    if (current is! PluginManagementReady || current.refresh is! PluginManagementRefreshFailed) return;
    emit(current.copyWith(refresh: const PluginManagementRefreshState.idle()));
  }

  /// False when it could not start.
  Future<bool> _runCommand({
    required OnlyComputer computer,
    required String pluginId,
    required PluginLifecycleCommandRequest request,
    required PluginManagementForceAction? forceAction,
    required bool replacePendingConfirmation,
  }) async {
    final target = PluginManagementActionTarget.harness(pluginId: pluginId);
    final pending = _beginAction(target: target, replacePendingConfirmation: replacePendingConfirmation);
    if (pending == null) return false;

    final result = await _service.command(pluginId: pluginId, request: request, computer: computer);
    if (!_ownsAction(target: target, action: pending)) return true;

    _setAction(
      target: target,
      action: _actionStateFor(
        result: result,
        target: target,
        force: forceAction == null ? null : _ForceContext(computer: computer, pluginId: pluginId, action: forceAction),
      ),
    );
    return true;
  }

  static String? _minutesTyped({required PluginManagementIdleTimeoutInput input}) => switch (input) {
    PluginManagementIdleTimeoutInputNoTimeout() => null,
    PluginManagementIdleTimeoutInputCustom(:final input) => input,
  };

  Future<bool> _runTimeoutPlan({
    required OnlyComputer computer,
    required PluginManagementActionTarget target,
    required HarnessTextEdit edit,
    required String? text,
    required PluginManagementCommandPlan plan,
  }) async {
    _keepText(computer: computer, edit: edit, text: text);
    switch (plan) {
      case PluginManagementCommandPlanInvalidInput():
        _emitImmediateFailure(
          target: target,
          error: const PluginManagementActionError.invalidIdleTimeout(),
        );
      case PluginManagementCommandPlanRequest(:final request):
        final pending = _beginAction(target: target, replacePendingConfirmation: false);
        if (pending == null) return false;
        final result = await _service.updateIdleTimeout(request: request, computer: computer);
        if (result is PluginManagementMutationResultSuccess) {
          _dropSavedText(computer: computer, edit: edit, text: text);
        }
        if (!_ownsAction(target: target, action: pending)) return true;
        // An idle-timeout update offers no force affordance, so a conflict here
        // is simply a failure.
        _setAction(
          target: target,
          action: _actionStateFor(result: result, target: target, force: null),
        );
    }
    return true;
  }

  /// The one mutation-result to action-state mapping. [force] is non-null only
  /// where the caller can offer a force retry, and carries both values that
  /// offer needs so neither can go missing.
  PluginManagementActionState _actionStateFor({
    required PluginManagementMutationResult result,
    required PluginManagementActionTarget target,
    required _ForceContext? force,
  }) {
    return switch (result) {
      PluginManagementMutationResultSuccess() => const PluginManagementActionState.idle(),
      PluginManagementMutationResultNotFound() => PluginManagementActionState.failed(
        target: target,
        error: const PluginManagementActionError.notFound(),
      ),
      PluginManagementMutationResultConflict(:final conflict) => _conflictActionStateFor(
        conflict: conflict,
        target: target,
        force: force,
      ),
      PluginManagementMutationResultUncertain() => PluginManagementActionState.failed(
        target: target,
        error: const PluginManagementActionError.uncertain(),
      ),
      PluginManagementMutationResultFailure(:final error) => PluginManagementActionState.failed(
        target: target,
        error: PluginManagementActionError.request(error: error),
      ),
    };
  }

  PluginManagementActionState _conflictActionStateFor({
    required PluginLifecycleConflict conflict,
    required PluginManagementActionTarget target,
    required _ForceContext? force,
  }) {
    final failed = PluginManagementActionState.failed(
      target: target,
      error: PluginManagementActionError.conflict(conflict: conflict),
    );
    if (force == null) return failed;
    return switch (_service.assessForce(conflict: conflict, action: force.action)) {
      PluginManagementForceAssessmentRequiresConfirmation(:final request) =>
        PluginManagementActionState.forceConfirmationRequired(
          computer: force.computer,
          pluginId: force.pluginId,
          action: force.action,
          conflict: conflict,
          request: request,
        ),
      PluginManagementForceAssessmentNotForceable() => failed,
    };
  }

  bool _canBeginAction({
    required PluginManagementActionTarget target,
    required bool replacePendingConfirmation,
  }) {
    if (isClosed) return false;
    final current = state;
    if (current is! PluginManagementReady) return false;
    final action = current.actionFor(target: target);
    if (action.blocksControls &&
        !(replacePendingConfirmation && action is PluginManagementActionForceConfirmationRequired)) {
      return false;
    }
    switch (target) {
      case PluginManagementActionTargetAllHarnesses():
        if (current.globalControlsBlocked) return false;
      case PluginManagementActionTargetHarness(:final pluginId):
        if (current.globalAction.blocksControls || current.harnessActivityBlocked(pluginId: pluginId)) {
          return false;
        }
    }
    return true;
  }

  PluginManagementActionInProgress? _beginAction({
    required PluginManagementActionTarget target,
    required bool replacePendingConfirmation,
  }) {
    if (!_canBeginAction(target: target, replacePendingConfirmation: replacePendingConfirmation)) return null;
    final pending = PluginManagementActionInProgress(target: target);
    _setAction(target: target, action: pending);
    return pending;
  }

  bool _ownsAction({required PluginManagementActionTarget target, required PluginManagementActionState action}) {
    final current = state;
    return !isClosed && current is PluginManagementReady && identical(current.actionFor(target: target), action);
  }

  void _setAction({required PluginManagementActionTarget target, required PluginManagementActionState action}) {
    final current = state;
    if (isClosed || current is! PluginManagementReady) return;
    switch (target) {
      case PluginManagementActionTargetAllHarnesses():
        emit(current.copyWith(globalAction: action));
      case PluginManagementActionTargetHarness(:final pluginId):
        final actions = Map<String, PluginManagementActionState>.of(current.harnessActions);
        if (action is PluginManagementActionIdle) {
          actions.remove(pluginId);
        } else {
          actions[pluginId] = action;
        }
        emit(current.copyWith(harnessActions: actions));
    }
  }

  void _emitImmediateFailure({
    required PluginManagementActionTarget target,
    required PluginManagementActionError error,
  }) {
    if (!_canBeginAction(target: target, replacePendingConfirmation: false)) return;
    _setAction(
      target: target,
      action: PluginManagementActionState.failed(target: target, error: error),
    );
  }

  void _onSnapshot({required PluginManagementLoadResult snapshot}) {
    if (isClosed) return;
    switch (snapshot) {
      case PluginManagementLoadResultLoading():
        emit(const PluginManagementState.loading());
      case PluginManagementLoadResultSupported(:final response, :final refreshError):
        final previous = switch (state) {
          final PluginManagementReady ready when ready.response.bridgeId == response.bridgeId => ready,
          PluginManagementReady() ||
          PluginManagementLoading() ||
          PluginManagementUnsupported() ||
          PluginManagementFailure() => null,
        };
        // Read the service's current progress rather than the previous state:
        // installs keep running across loading/reconnect transitions and while
        // this cubit is recreated (the screen builds a new one per visit), so
        // seeding from an empty map would hide a live install until its next
        // progress event.
        final installs = _service.installStates.valueOrNull ?? const <String, PluginInstallState>{};
        emit(
          PluginManagementState.ready(
            response: response,
            refresh: switch (refreshError) {
              final error? => PluginManagementRefreshState.failed(error: error),
              null => const PluginManagementRefreshState.idle(),
            },
            globalAction: previous?.globalAction ?? const PluginManagementActionState.idle(),
            harnessActions: previous?.harnessActions ?? const {},
            authentication: switch (state) {
              PluginManagementReady(:final authentication) => authentication,
              PluginManagementLoading() ||
              PluginManagementUnsupported() ||
              PluginManagementFailure() => _reattachedAuthentication(),
            },
            authenticationTarget: _lastAuthenticationStart?.target,
            installs: installs,
          ),
        );
      case PluginManagementLoadResultUnsupported():
        emit(const PluginManagementState.unsupported());
      case PluginManagementLoadResultFailure(:final error):
        final current = state;
        final authenticationIsActive = switch (current) {
          PluginManagementReady(:final authentication) => switch (authentication) {
            PluginAuthenticationPresentationStarting() ||
            PluginAuthenticationPresentationChallenge() ||
            PluginAuthenticationPresentationBrowserOpening() ||
            PluginAuthenticationPresentationBrowserSwitchingToCode() ||
            PluginAuthenticationPresentationBrowserWaiting() ||
            PluginAuthenticationPresentationBrowserFinalizing() ||
            PluginAuthenticationPresentationBrowserLaunchFailedState() ||
            PluginAuthenticationPresentationCodeRetry() ||
            PluginAuthenticationPresentationCodeSubmitting() ||
            PluginAuthenticationPresentationCodeSubmitted() ||
            PluginAuthenticationPresentationCancelling() ||
            PluginAuthenticationPresentationCancellingUncertain() ||
            PluginAuthenticationPresentationFailed(error: PluginAuthenticationPresentationUncertain()) => true,
            PluginAuthenticationPresentationIdle() ||
            PluginAuthenticationPresentationSucceeded() ||
            PluginAuthenticationPresentationCancelled() ||
            PluginAuthenticationPresentationFailed() => false,
          },
          PluginManagementLoading() || PluginManagementUnsupported() || PluginManagementFailure() => false,
        };
        if (current is PluginManagementReady && authenticationIsActive) {
          // Keep the terminal listener attached to an active login. The service
          // still owns the failed snapshot and rejects mutations until recovery.
          emit(current.copyWith(refresh: PluginManagementRefreshState.failed(error: error)));
        } else {
          emit(PluginManagementState.failure(error: error));
        }
    }
  }

  PluginAuthenticationPresentationState _reattachedAuthentication() {
    final challenges = _service.authenticationChallenges.valueOrNull;
    if (challenges == null || challenges.isEmpty) return const PluginAuthenticationPresentationState.idle();
    final entry = challenges.entries.first;
    return switch (entry.value) {
      final PluginAuthenticationBrowserChallenge challenge => _browserPresentation(
        pluginId: entry.key,
        challenge: challenge,
        browserState: _service.authenticationBrowserStates.valueOrNull?[entry.key],
      ),
      PluginAuthenticationDeviceCodeChallenge() ||
      PluginAuthenticationPastedCodeChallenge() ||
      PluginAuthenticationLinkChallenge() ||
      PluginAuthenticationUnsupportedChallenge() => PluginAuthenticationPresentationState.challenge(
        pluginId: entry.key,
        challenge: _presentationForChallenge(entry.value),
      ),
    };
  }

  void _onAuthenticationTerminal(PluginAuthenticationTerminalUpdate update) {
    if (isClosed) return;
    final current = state;
    if (current is! PluginManagementReady) return;
    final authentication = current.authentication;
    final currentPluginId = switch (authentication) {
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
    if (currentPluginId != update.pluginId) return;
    _authenticationGeneration++;
    switch (update.progress) {
      case PluginAuthenticationCompletedProgress(:final appliesAfterRestart):
        _setAuthentication(
          PluginAuthenticationPresentationState.succeeded(
            pluginId: update.pluginId,
            appliesAfterRestart: appliesAfterRestart,
          ),
        );
      case PluginAuthenticationCancelledProgress():
        _setAuthentication(PluginAuthenticationPresentationState.cancelled(pluginId: update.pluginId));
      case PluginAuthenticationFailedProgress(:final message):
        _setAuthenticationFailure(
          pluginId: update.pluginId,
          error: PluginAuthenticationPresentationError.remote(message: message),
        );
      case PluginAuthenticationUnknownProgress():
        _setAuthenticationFailure(
          pluginId: update.pluginId,
          error: const PluginAuthenticationPresentationError.uncertain(),
        );
    }
  }

  void _onAuthenticationBrowserStates(Map<String, PluginAuthenticationBrowserState> browserStates) {
    if (isClosed) return;
    final current = state;
    if (current is! PluginManagementReady) return;
    final data = _authenticationChallengeData(current.authentication);
    final challenge = switch (data?.challenge) {
      final PluginAuthenticationBrowserChallenge challenge => challenge,
      PluginAuthenticationDeviceCodeChallenge() ||
      PluginAuthenticationPastedCodeChallenge() ||
      PluginAuthenticationLinkChallenge() ||
      PluginAuthenticationUnsupportedChallenge() ||
      null => null,
    };
    if (data == null || challenge == null) return;
    final browserState = browserStates[data.pluginId];
    if (browserState == null) return;
    _setAuthentication(
      _browserPresentation(pluginId: data.pluginId, challenge: challenge, browserState: browserState),
    );
  }

  void _setAuthentication(PluginAuthenticationPresentationState authentication) {
    if (isClosed) return;
    final current = state;
    if (current is! PluginManagementReady) return;
    emit(current.copyWith(authentication: authentication));
  }

  void _setAuthenticationFailure({
    required String? pluginId,
    required PluginAuthenticationPresentationError error,
  }) {
    _setAuthentication(PluginAuthenticationPresentationState.failed(pluginId: pluginId, error: error));
  }

  void _onInstallStates({required Map<String, PluginInstallState> installs}) {
    if (isClosed) return;
    final current = state;
    // A non-ready state has no card to update; the next ready snapshot reads
    // the service's current progress, so nothing is lost by ignoring it here.
    if (current is! PluginManagementReady) return;
    if (const MapEquality<String, PluginInstallState>().equals(current.installs, installs)) return;
    emit(current.copyWith(installs: installs));
  }

  @override
  Future<void> close() async {
    await _subscriptions.dispose();
    return await super.close();
  }
}

({String pluginId, PluginAuthenticationChallenge challenge})? _authenticationChallengeData(
  PluginAuthenticationPresentationState state,
) => switch (state) {
  PluginAuthenticationPresentationChallenge(:final pluginId, :final challenge) => (
    pluginId: pluginId,
    challenge: challenge.challenge,
  ),
  PluginAuthenticationPresentationBrowserOpening(:final pluginId, :final challenge) ||
  PluginAuthenticationPresentationBrowserSwitchingToCode(:final pluginId, :final challenge) ||
  PluginAuthenticationPresentationBrowserWaiting(:final pluginId, :final challenge) ||
  PluginAuthenticationPresentationBrowserFinalizing(:final pluginId, :final challenge) => (
    pluginId: pluginId,
    challenge: challenge,
  ),
  PluginAuthenticationPresentationBrowserLaunchFailedState(:final pluginId, :final challenge) ||
  PluginAuthenticationPresentationCancelling(:final pluginId, :final challenge) ||
  PluginAuthenticationPresentationCancellingUncertain(:final pluginId, :final challenge) => (
    pluginId: pluginId,
    challenge: challenge,
  ),
  PluginAuthenticationPresentationCodeRetry(:final pluginId, :final challenge) ||
  PluginAuthenticationPresentationCodeSubmitting(:final pluginId, :final challenge) ||
  PluginAuthenticationPresentationCodeSubmitted(:final pluginId, :final challenge) => (
    pluginId: pluginId,
    challenge: challenge,
  ),
  PluginAuthenticationPresentationIdle() ||
  PluginAuthenticationPresentationStarting() ||
  PluginAuthenticationPresentationSucceeded() ||
  PluginAuthenticationPresentationCancelled() ||
  PluginAuthenticationPresentationFailed() => null,
};

PluginAuthenticationPresentationState _browserPresentation({
  required String pluginId,
  required PluginAuthenticationBrowserChallenge challenge,
  required PluginAuthenticationBrowserState? browserState,
}) => switch (browserState) {
  PluginAuthenticationBrowserOpening() => PluginAuthenticationPresentationState.browserOpening(
    pluginId: pluginId,
    challenge: challenge,
  ),
  PluginAuthenticationBrowserSwitchingToCode() => PluginAuthenticationPresentationState.browserSwitchingToCode(
    pluginId: pluginId,
    challenge: challenge,
  ),
  PluginAuthenticationBrowserWaiting() ||
  null => PluginAuthenticationPresentationState.browserWaiting(pluginId: pluginId, challenge: challenge),
  PluginAuthenticationBrowserFinalizing() => PluginAuthenticationPresentationState.browserFinalizing(
    pluginId: pluginId,
    challenge: challenge,
  ),
  PluginAuthenticationBrowserReplacedByCode(challenge: final codeChallenge) =>
    PluginAuthenticationPresentationState.challenge(
      pluginId: pluginId,
      challenge: _presentationForChallenge(codeChallenge),
    ),
  PluginAuthenticationBrowserCancelling() => PluginAuthenticationPresentationState.cancelling(
    pluginId: pluginId,
    challenge: challenge,
  ),
  PluginAuthenticationBrowserCancellingUncertain() => PluginAuthenticationPresentationState.cancellingUncertain(
    pluginId: pluginId,
    challenge: challenge,
  ),
  PluginAuthenticationBrowserBlocked() => PluginAuthenticationPresentationState.browserLaunchFailed(
    reason: PluginAuthenticationBrowserRetryReason.busy,
    pluginId: pluginId,
    challenge: challenge,
  ),
  PluginAuthenticationBrowserPageClosed() => PluginAuthenticationPresentationState.browserLaunchFailed(
    reason: PluginAuthenticationBrowserRetryReason.pageClosed,
    pluginId: pluginId,
    challenge: challenge,
  ),
  PluginAuthenticationBrowserRetryableFailure() => PluginAuthenticationPresentationState.browserLaunchFailed(
    reason: PluginAuthenticationBrowserRetryReason.launchFailed,
    pluginId: pluginId,
    challenge: challenge,
  ),
  PluginAuthenticationBrowserFatalFailure() => PluginAuthenticationPresentationState.cancelling(
    pluginId: pluginId,
    challenge: challenge,
  ),
};

PluginAuthenticationChallengePresentation _presentationForChallenge(PluginAuthenticationChallenge challenge) =>
    switch (challenge) {
      final PluginAuthenticationDeviceCodeChallenge challenge => PluginAuthenticationChallengePresentation.deviceCode(
        challenge: challenge,
      ),
      final PluginAuthenticationBrowserChallenge challenge => PluginAuthenticationChallengePresentation.browser(
        challenge: challenge,
      ),
      final PluginAuthenticationPastedCodeChallenge challenge => PluginAuthenticationChallengePresentation.pastedCode(
        challenge: challenge,
      ),
      final PluginAuthenticationLinkChallenge challenge => PluginAuthenticationChallengePresentation.link(
        challenge: challenge,
      ),
      final PluginAuthenticationUnsupportedChallenge challenge =>
        PluginAuthenticationChallengePresentation.updateRequired(challenge: challenge),
    };

/// The plugin and action a conflict may be force-retried with. Non-null only
/// where the caller can offer that retry, so a force action can never travel
/// without the plugin it applies to.
final class const _ForceContext({
  required final OnlyComputer computer,
  required final String pluginId,
  required final PluginManagementForceAction action,
});
