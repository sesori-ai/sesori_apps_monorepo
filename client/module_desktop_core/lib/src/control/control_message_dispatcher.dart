import "dart:async";
import "dart:convert";

import "package:injectable/injectable.dart";
import "package:sesori_dart_core/sesori_dart_core.dart";
import "package:sesori_shared/sesori_shared.dart";

import "../foundation/control_channel_server.dart";
import "../repositories/control_command_repository.dart";
import "../services/desktop_restart_impact_service.dart";
import "../services/desktop_update_service.dart";
import "../services/hosted_bridge_identity_key_service.dart";
import "../trackers/bridge_prompt_tracker.dart";
import "../trackers/bridge_status_tracker.dart";

/// Single inbound consumer of helper→GUI control messages.
///
/// Decodes each frame once and writes strictly DOWNWARD: token requests are
/// answered from the auth seam, status/registered land in the status tracker
/// (with the current account owner) and a registered identity key goes to the
/// key directory, prompts land in the prompt tracker, and a
/// remote restart goes to the update service. It never touches cubits or UI —
/// those read the same trackers and services.
@lazySingleton
class ControlMessageDispatcher({
  required final ControlChannelServer _server,
  required final AuthTokenProvider _tokenProvider,
  required final AuthSession _authSession,
  required final BridgeStatusTracker _statusTracker,
  required final BridgePromptTracker _promptTracker,
  required final DesktopUpdateService _updateService,
  required final ControlCommandRepository _controlCommands,
  required final HostedBridgeIdentityKeyService _identityKeyService,
  required final DesktopRestartImpactService _restartImpactService,
}) {
  StreamSubscription<ControlChannelEvent>? _eventSubscription;

  /// Bumped on every connect/disconnect: an async token reply is bound to the
  /// connection its request arrived on and dropped when that changes.
  int _connectionEpoch = 0;

  Future<void> start() async {
    if (_eventSubscription != null) {
      throw StateError("ControlMessageDispatcher is already started");
    }
    // Seed persisted bridge identity before any helper can be spawned. The
    // server is newly created for this desktop process, so no live frame can
    // arrive during this startup read.
    await _statusTracker.initialize();
    // ONE ordered stream for lifecycle + frames: a status frame can never be
    // processed on the wrong side of the connect/disconnect it belongs to.
    _eventSubscription = _server.events.listen(_onEvent);
  }

  void _onEvent(ControlChannelEvent event) {
    switch (event) {
      case ControlChannelConnected():
        _connectionEpoch++;
        _statusTracker.markHelperConnected();
      case ControlChannelDisconnected():
        _connectionEpoch++;
        _statusTracker.markHelperDisconnected();
        // Prompts are per-connection: a dropped helper resolves its own
        // pending asks as unanswerable, so ours are stale.
        _promptTracker.clear();
      case ControlChannelFrame(:final text):
        _onFrame(text);
    }
  }

  void _onFrame(String frame) {
    final ControlMessage message;
    try {
      message = ControlMessage.fromJson(jsonDecodeMap(frame));
    } on Object catch (error, stackTrace) {
      // A malformed frame must not kill the pipeline.
      logw("Dropping an undecodable control frame", error, stackTrace);
      return;
    }

    switch (message) {
      case ControlTokenRequest():
        unawaited(_respondToken(request: message));
      case ControlStatus():
        _statusTracker.applyStatus(status: message);
      case ControlRegistered(:final bridgeId, :final identityKey):
        final AuthState authState = _authSession.currentState;
        if (authState is AuthAuthenticated) {
          _statusTracker.handleRegistered(
            bridgeId: bridgeId,
            accountId: authState.user.id,
          );
          unawaited(_identityKeyService.syncIdentityKey(bridgeId: bridgeId, identityKey: identityKey));
        } else {
          logw("Ignoring a bridge registration received without an authenticated account");
        }
      case ControlPromptRequest():
        _promptTracker.addPrompt(prompt: message);
      case ControlRestartToUpdate():
        _updateService.requestRemoteRestart();
      case ControlCheckForUpdates():
        unawaited(_answerUpdateCheck());
      case ControlRestartImpactResponse(:final id, :final impact):
        _restartImpactService.handleAnswer(id: id, impact: impact);
      case ControlUpdateOffer(:final offer):
        _statusTracker.applyUpdateOffer(offer: offer);
      case ControlRestartImpactRequest() ||
          ControlRestartWhenIdle() ||
          ControlCancelScheduledRestart() ||
          ControlTokenRetryLater() ||
          ControlTokenResponse() ||
          ControlPromptResponse() ||
          ControlShutdown() ||
          ControlUnregisterAndExit() ||
          ControlUpdateAvailability() ||
          ControlUpdateCheckFinished():
        // GUI→helper-direction variants are never inbound commands.
        logd("Ignoring a GUI-direction control message arriving inbound");
    }
  }

  /// Runs a client's update check and answers the helper. A ready update is
  /// re-sent as availability first, so the client shows the restart offer
  /// before the check ends and never flashes "Check for updates".
  Future<void> _answerUpdateCheck() async {
    final int epoch = _connectionEpoch;
    final DesktopUpdateCheckResult result = await _updateService.checkForRemote();
    if (_eventSubscription == null || epoch != _connectionEpoch) {
      logd("Dropping an update check answer for a connection that no longer exists");
      return;
    }
    try {
      switch (result) {
        case DesktopUpdateCheckResult.ready:
          _controlCommands.reportUpdateAvailability(state: _updateService.currentState);
        case DesktopUpdateCheckResult.upToDate ||
            DesktopUpdateCheckResult.systemManaged ||
            DesktopUpdateCheckResult.developmentBuild ||
            DesktopUpdateCheckResult.needsAuthorization ||
            DesktopUpdateCheckResult.failed:
          break;
      }
      _controlCommands.reportCheckFinished(result: result);
    } on Object catch (error, stackTrace) {
      // Best-effort: the helper may have dropped meanwhile; its own answer
      // timeout ends the client's wait.
      logw("Failed to answer the helper's update check", error, stackTrace);
    }
  }

  Future<void> _respondToken({required ControlTokenRequest request}) async {
    final int epoch = _connectionEpoch;
    String? accessToken;
    try {
      accessToken = await _tokenProvider.getFreshAccessToken(forceRefresh: request.forceRefresh);
    } on Object catch (error, stackTrace) {
      logw("Token refresh for the helper failed", error, stackTrace);
      accessToken = null;
    }
    if (_eventSubscription == null || epoch != _connectionEpoch) {
      // The requesting connection is gone (helper dropped/respawned, or the
      // dispatcher was disposed). Token ids are process-local on the helper
      // side, so a stale bearer reply must never cross onto a different
      // connection; the new helper simply re-pulls.
      logd("Dropping a token response for a connection that no longer exists");
      return;
    }
    _send(
      message: accessToken == null && _authSession.currentState is AuthAuthenticated
          ? ControlMessage.tokenRetryLater(id: request.id)
          : ControlMessage.tokenResponse(id: request.id, accessToken: accessToken),
    );
  }

  void _send({required ControlMessage message}) {
    final String encoded = jsonEncode(message.toJson());
    try {
      _server.send(encoded);
    } on Object catch (error, stackTrace) {
      // Best-effort: the helper may have dropped mid-round-trip; it re-pulls
      // after reconnecting.
      logw("Failed to send a control message to the helper", error, stackTrace);
    }
  }

  @disposeMethod
  Future<void> dispose() async {
    await _eventSubscription?.cancel();
    _eventSubscription = null;
  }
}
