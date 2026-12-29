import "dart:async";

import "package:get_it/get_it.dart";
import "package:injectable/injectable.dart";
import "package:rxdart/rxdart.dart";
import "package:sesori_shared/sesori_shared.dart";

import "../capabilities/server_connection/connection_service.dart";
import "../capabilities/server_connection/models/connection_status.dart";
import "../capabilities/server_connection/request_computer.dart";
import "../foundation/platform/active_bridge_locality.dart";
import "../logging/logging.dart";
import "../repositories/mcp_repository.dart";
import "../repositories/models/mcp_authentication_response.dart";
import "../repositories/models/plugin_management_result.dart";
import "models/mcp_authentication_client_state.dart";
import "plugin_authentication_browser_service.dart";
import "plugin_management_service.dart" show PluginManagementService;

/// One client observes the bridge's one native attempt; view closure is not cancellation.
@lazySingleton
class McpAuthenticationService({
  required final McpRepository _repository,
  required final ConnectionService _connectionService,
  required final PluginManagementService _managementService,
  required final PluginAuthenticationBrowserService _browserService,
  required final ActiveBridgeLocality _locality,
}) with Disposable {
  this {
    _subscriptions
      ..add(_connectionService.status.listen((status) => _onConnection(status: status)))
      ..add(_managementService.snapshots.listen((snapshot) => _onManagement(snapshot: snapshot)))
      ..add(
        _connectionService.events.listen((event) {
          if (event.data is SesoriMcpAuthenticationChanged) _invalidate();
        }),
      )
      ..add(_connectionService.dataMayBeStale.listen((_) => _invalidate()));
    unawaited(_managementService.refresh());
  }

  final _states = BehaviorSubject<McpAuthenticationClientState>.seeded(
    const McpAuthenticationClientState(
      observation: McpAuthenticationOffline(),
      request: McpAuthenticationRequestIdle(),
      browser: McpAuthenticationBrowserIdle(),
    ),
  );
  final _subscriptions = CompositeSubscription();
  ConnectionStatus _connection = _connectionService.currentStatus;
  String? _bridgeId;
  int _epoch = 0;
  int _observationVersion = 0;
  int _staleVersion = 0;
  int? _readingEpoch;

  /// The connection whose computer last said where its sign-in stands. An observation from before it may be outdated.
  int? _confirmedEpoch;
  int _mutationVersion = 0;
  _SignInPhase _phase = const _NoSignIn();

  /// The closing of earlier pages' listeners.
  Future<void> _closing = Future.value();

  /// The open sheets that show a sign-in. Without one, a late page has nowhere to lead back to.
  int _sheets = 0;

  ValueStream<McpAuthenticationClientState> get states => _states.stream;
  McpAuthenticationClientState get currentState => _states.value;

  void sheetOpened() => _sheets++;

  void sheetClosed() {
    _sheets--;
    if (_sheets == 0 && _phase is _LatePage) unawaited(_endSignIn());
  }

  void _onConnection({required ConnectionStatus status}) {
    final next = status;
    final previous = _connection;
    if (_states.isClosed) return;
    if (next is! ConnectionConnected || previous is! ConnectionConnected || next.config != previous.config) {
      final mayReturn = _mayReturn(from: previous, to: next);
      if (_awaitsReturn && mayReturn) {
        _suspend();
      } else {
        _reset(keepsLatePage: mayReturn);
      }
    }
    _connection = next;
  }

  /// Whether the computer waits for the page this app opened, or got its address and hasn't finished yet.
  bool get _awaitsReturn => switch (currentState.observation) {
    McpAuthenticationObserved(state: McpAuthenticationCallbackChallenge()) => _phase is _OwnSignIn,
    McpAuthenticationObserved() => _phase is _HandedOver,
    McpAuthenticationOffline() ||
    McpAuthenticationLoading() ||
    McpAuthenticationIdentityUnavailable() ||
    McpAuthenticationReadFailure() => false,
  };

  /// Whether [to] can still lead back to the computer [from] was for.
  bool _mayReturn({required ConnectionStatus from, required ConnectionStatus to}) {
    if (to is ConnectionDisconnected) return false;
    final (previous, next) = (from.targetBridgeId, to.targetBridgeId);
    return previous == null || previous == next;
  }

  void _onManagement({required PluginManagementLoadResult snapshot}) {
    if (_states.isClosed || _connection is! ConnectionConnected) return;
    if (snapshot case PluginManagementLoadResultSupported(:final response, refreshError: null)) {
      if (_bridgeId != response.bridgeId) {
        final sameComputer = switch (_phase) {
          _NoSignIn() => false,
          _OwnSignIn(:final bridgeId) || _LatePage(:final bridgeId) => bridgeId == response.bridgeId,
        };
        if (!sameComputer || _phase is _LatePage) _reset(keepsLatePage: sameComputer);
        _bridgeId = response.bridgeId;
        _invalidate();
      }
    } else if (_bridgeId == null && _phase is! _OwnSignIn) {
      _observe(
        observation: snapshot is PluginManagementLoadResultLoading
            ? const McpAuthenticationLoading()
            : McpAuthenticationIdentityUnavailable(cause: snapshot),
      );
    }
  }

  /// Stops trusting the connection, but keeps the open page's sign-in for the same computer's return.
  void _suspend() {
    _epoch++;
    _bridgeId = null;
    _request(request: const McpAuthenticationRequestIdle());
    if (_phase is _ReturnHeld || _phase is _HandedOver) {
      _browserState(browser: const McpAuthenticationBrowserReturned(computerAway: true));
    }
  }

  void _reset({required bool keepsLatePage}) {
    _epoch++;
    _bridgeId = null;
    if (!keepsLatePage || _phase is! _LatePage) unawaited(_endSignIn());
    _states.add(
      const McpAuthenticationClientState(
        observation: McpAuthenticationOffline(),
        request: McpAuthenticationRequestIdle(),
        browser: McpAuthenticationBrowserIdle(),
      ),
    );
  }

  /// Forgets the sign-in and closes its listener. Completes once every earlier one is closed too.
  Future<void> _endSignIn() {
    final phase = _phase;
    _phase = const _NoSignIn();
    switch (phase) {
      case _PageOpen(:final owner) || _LatePage(:final owner):
        _closing = Future.wait([_closing, _closePage(owner: owner)]);
      case _NoSignIn() || _PageGone() || _ReturnHeld() || _HandedOver():
        break;
    }
    return _closing;
  }

  Future<void> _closePage({required PluginAuthenticationBrowserOwner owner}) async {
    final failure = await _browserService.cancel(owner: owner);
    if (failure == null) return;
    loge(
      "MCP authentication browser cleanup failed",
      _McpAuthenticationBrowserCleanupException(innerError: failure.innerError),
      failure.stackTrace,
    );
  }

  /// Ends the sign-in the computer no longer waits for. Its open page can still lead back to the sheet.
  void _leavePage() {
    switch (_phase) {
      case _PageOpen(:final bridgeId, :final owner) when _sheets > 0:
        _phase = _LatePage(bridgeId: bridgeId, owner: owner);
        _browserService.discardReturn(owner: owner);
      case _OwnSignIn():
        unawaited(_endSignIn());
      case _NoSignIn() || _LatePage():
        break;
    }
  }

  bool _current({required int epoch}) =>
      !_states.isClosed && epoch == _epoch && _connection is ConnectionConnected && _bridgeId != null;

  void _invalidate() {
    _staleVersion++;
    unawaited(refresh());
  }

  Future<void> refresh() async {
    final epoch = _epoch;
    if (!_current(epoch: epoch) || _readingEpoch == epoch) return;
    final stale = _staleVersion;
    final observation = _observationVersion;
    _readingEpoch = epoch;
    if (currentState.observation is! McpAuthenticationObserved) _observe(observation: const McpAuthenticationLoading());
    final response = await _repository.getAuthentication();
    if (!_current(epoch: epoch)) return;
    _readingEpoch = null;
    if (observation == _observationVersion) {
      _apply(response: response);
    } else {
      _staleVersion++;
    }
    if (_staleVersion > stale) unawaited(refresh());
  }

  Future<void> start({required McpAuthenticationStartRequest request}) async {
    if (currentState.request is McpAuthenticationRequestPending) return;
    final computer = _connectionService.currentComputer;
    if (_phase is _LatePage) await _endSignIn();
    if (_bridgeId == null) await _managementService.refresh();
    if (currentState.request is McpAuthenticationRequestPending) return;
    await _mutate(
      kind: McpAuthenticationRequestKind.start,
      send: () => _repository.startAuthentication(request: request, computer: computer),
    );
  }

  Future<void> cancel() async {
    final native = currentState.observation;
    if (native is! McpAuthenticationObserved) return;
    final attempt = mcpAuthenticationAttempt(state: native.state);
    if (attempt == null ||
        native.state is McpAuthenticationCompleted ||
        native.state is McpAuthenticationCancelled ||
        native.state is McpAuthenticationFailed) {
      return;
    }
    if (attempt.cancellation == McpAuthenticationCancellation.nativeSettlement) return;
    if (currentState.request case McpAuthenticationRequestPending(kind: McpAuthenticationRequestKind.cancellation)) {
      return;
    }
    // Read-only preparation can be cancelled even before its native mode is known.
    final epoch = _epoch;
    if (!_current(epoch: epoch)) {
      // The computer can't hear it now; it ends the sign-in once its own wait is over.
      _reset(keepsLatePage: false);
      return;
    }
    final computer = _connectionService.currentComputer;
    await _mutate(
      kind: McpAuthenticationRequestKind.cancellation,
      send: () async {
        _browserState(browser: const McpAuthenticationBrowserIdle());
        await _endSignIn();
        if (!_current(epoch: epoch)) {
          return const McpAuthenticationReceived(result: McpAuthenticationResultUnknown());
        }
        return await _repository.cancelAuthentication(
          request: McpAuthenticationCancelRequest(attemptId: attempt.attemptId),
          computer: computer,
        );
      },
    );
  }

  Future<void> _mutate({
    required McpAuthenticationRequestKind kind,
    required Future<McpAuthenticationResponse> Function() send,
  }) async {
    final epoch = _epoch;
    if (!_current(epoch: epoch)) return;
    final mutation = ++_mutationVersion;
    final observation = _observationVersion;
    _request(request: McpAuthenticationRequestPending(kind: kind));
    final response = await send();
    if (!_current(epoch: epoch) || mutation != _mutationVersion) return;
    _request(
      request: switch (response) {
        McpAuthenticationRequestFailed(:final cause) => McpAuthenticationRequestUncertain(cause: cause),
        McpAuthenticationReceived(result: McpAuthenticationStateResult()) => const McpAuthenticationRequestIdle(),
        McpAuthenticationReceived() ||
        McpAuthenticationRouteMissing() => McpAuthenticationRequestRejected(response: response),
      },
    );
    if (observation == _observationVersion &&
        response is McpAuthenticationReceived &&
        response.result is McpAuthenticationStateResult) {
      _apply(response: response);
    }
    // Invalidation GETs continue while the start POST waits for native readiness.
    // A slow response cannot replace newer native truth; uncertainty requires GET recovery.
    _invalidate();
  }

  void _apply({required McpAuthenticationResponse response}) {
    _observationVersion++;
    if (response case McpAuthenticationReceived(result: McpAuthenticationStateResult(:final state))) {
      _confirmedEpoch = _epoch;
      final nextId = mcpAuthenticationAttempt(state: state)?.attemptId;
      final active = mcpAuthenticationRunning(state: state);
      final phase = _phase;
      final changedChallenge =
          phase is _PageOpen &&
          state is McpAuthenticationCallbackChallenge &&
          (phase.challenge.authorizationUri.toString() != state.authorizationUrl ||
              phase.challenge.expectedCallbackUri.toString() != state.expectedCallbackUrl);
      if (!active || phase is _OwnSignIn && phase.attemptId != nextId || changedChallenge) {
        _leavePage();
        _browserState(browser: const McpAuthenticationBrowserIdle());
      } else if (phase is _HandedOver && phase.epoch != _epoch) {
        // Back after a drop during the hand-over.
        if (state is McpAuthenticationCallbackChallenge) {
          // The address got lost, and it is never sent twice: end the sign-in here and on the computer.
          _phase = _PageGone(bridgeId: phase.bridgeId, attemptId: phase.attemptId);
          _observe(observation: McpAuthenticationObserved(state: state, refreshFailure: null));
          _browserState(browser: const McpAuthenticationBrowserReturnLost());
          unawaited(cancel());
          return;
        }
        _phase = _HandedOver(bridgeId: phase.bridgeId, attemptId: phase.attemptId, epoch: _epoch);
        _browserState(browser: const McpAuthenticationBrowserIdle());
      }
      _observe(observation: McpAuthenticationObserved(state: state, refreshFailure: null));
      unawaited(_handOverCallback());
    } else {
      final previous = currentState.observation;
      _observe(
        observation: previous is McpAuthenticationObserved
            ? McpAuthenticationObserved(state: previous.state, refreshFailure: response)
            : McpAuthenticationReadFailure(response: response),
      );
    }
  }

  /// Gives the computer the address the page returned with, once: only the computer and attempt the page was for,
  /// and only after that computer said on this connection that it still waits.
  Future<void> _handOverCallback() async {
    final held = _phase;
    if (held is! _ReturnHeld || !_current(epoch: _epoch) || held.bridgeId != _bridgeId) return;
    if (_confirmedEpoch != _epoch) return;
    if (currentState.observation
        case McpAuthenticationObserved(state: McpAuthenticationCallbackChallenge(:final attempt))
        when attempt.attemptId == held.attemptId) {
      final handedOver = _HandedOver(bridgeId: held.bridgeId, attemptId: held.attemptId, epoch: _epoch);
      _phase = handedOver;
      _browserState(browser: const McpAuthenticationBrowserReturned(computerAway: false));
      await _mutate(
        kind: McpAuthenticationRequestKind.continuation,
        send: () => _repository.continueAuthentication(
          request: McpAuthenticationContinueRequest(
            attemptId: held.attemptId,
            callbackUrl: held.callback.toString(),
          ),
          computer: _connectionService.currentComputer,
        ),
      );
      // After a drop, the next read of the same computer tells whether the address arrived.
      if (_states.isClosed || !identical(_phase, handedOver) || handedOver.epoch != _epoch) return;
      if (currentState.observation case McpAuthenticationObserved(state: McpAuthenticationCallbackChallenge())) {
        // The computer didn't take it; the user can open the page again.
        _phase = _PageGone(bridgeId: held.bridgeId, attemptId: held.attemptId);
      }
      _browserState(browser: const McpAuthenticationBrowserIdle());
    }
  }

  /// Recovery never launches a destination. Only this explicit user intent does.
  Future<void> openBrowser() async {
    await _closing;
    final state = switch (currentState.observation) {
      McpAuthenticationObserved(state: final McpAuthenticationCallbackChallenge challenge) => challenge,
      McpAuthenticationIdentityUnavailable() ||
      McpAuthenticationOffline() ||
      McpAuthenticationLoading() ||
      McpAuthenticationReadFailure() ||
      McpAuthenticationObserved() => null,
    };
    // While the connection is away, the page of a sign-in already under way can still open; its return is kept.
    final phase = _phase;
    final bridgeId = _bridgeId ?? (phase is _OwnSignIn ? phase.bridgeId : null);
    if (state == null || bridgeId == null) return;
    if (currentState.browser is McpAuthenticationBrowserReturned) return;
    final epoch = _epoch;
    final previous = phase is _PageOpen ? phase : null;
    if (currentState.browser is McpAuthenticationBrowserOpening ||
        currentState.browser is McpAuthenticationBrowserWaiting) {
      // The user may have closed the page; the first open still owns the callback.
      if (previous != null) await _browserService.reopen(owner: previous.owner);
      return;
    }
    final challenge = previous?.challenge ?? _repository.browserChallenge(state: state);
    if (challenge == null) {
      _browserState(
        browser: McpAuthenticationBrowserFailed(
          failure: PluginAuthenticationBrowserFlowFailed(
            innerError: const FormatException("Unsupported MCP authentication browser challenge"),
            stackTrace: StackTrace.current,
            retryableWithActiveListener: false,
          ),
        ),
      );
      return;
    }
    final owner =
        previous?.owner ??
        PluginAuthenticationBrowserOwner(
          bridgeId: bridgeId,
          connectionEpoch: epoch,
          purpose: PluginAuthenticationBrowserPurpose.mcp,
        );
    final result = await _browserService.authenticate(
      owner: owner,
      challenge: challenge,
      isLocalBridge: _locality.isLocalBridge(bridgeId: bridgeId),
      reuseActiveListener: previous != null,
      onPhase: (phase) {
        switch (phase) {
          case PluginAuthenticationBrowserPhase.opening:
            _phase = _PageOpen(
              bridgeId: bridgeId,
              attemptId: state.attempt.attemptId,
              owner: owner,
              challenge: challenge,
            );
          case PluginAuthenticationBrowserPhase.waiting:
            if (!_opened(owner: owner)) return;
        }
        _browserState(
          browser: switch (phase) {
            PluginAuthenticationBrowserPhase.opening => const McpAuthenticationBrowserOpening(),
            PluginAuthenticationBrowserPhase.waiting => const McpAuthenticationBrowserWaiting(),
          },
        );
      },
      onDetachedFailure: (failure) {
        if (!_opened(owner: owner)) return;
        _phase = _PageGone(bridgeId: bridgeId, attemptId: state.attempt.attemptId);
        _browserState(browser: McpAuthenticationBrowserFailed(failure: failure));
      },
    );
    // The sign-in may have ended while the browser was closing; that cleanup owns the rest.
    if (_states.isClosed || result is! PluginAuthenticationBrowserBusy && !_opened(owner: owner)) return;
    final pageGone = _PageGone(bridgeId: bridgeId, attemptId: state.attempt.attemptId);
    switch (result) {
      case PluginAuthenticationBrowserBusy():
        _browserState(browser: const McpAuthenticationBrowserBlocked());
      case PluginAuthenticationBrowserDirect():
        _browserState(browser: const McpAuthenticationBrowserWaiting());
      case PluginAuthenticationBrowserCaptured(:final callbackUri):
        _phase = _ReturnHeld(bridgeId: bridgeId, attemptId: state.attempt.attemptId, callback: callbackUri);
        _browserState(
          browser: McpAuthenticationBrowserReturned(computerAway: !_current(epoch: _epoch)),
        );
        await _handOverCallback();
      case PluginAuthenticationBrowserFlowCancelled():
        _phase = pageGone;
        _browserState(browser: const McpAuthenticationBrowserIdle());
        await cancel();
      case PluginAuthenticationBrowserFlowFailed():
        if (!result.retryableWithActiveListener) _phase = pageGone;
        _browserState(browser: McpAuthenticationBrowserFailed(failure: result));
    }
  }

  bool _opened({required PluginAuthenticationBrowserOwner owner}) => switch (_phase) {
    _PageOpen(owner: final open) => identical(open, owner),
    _NoSignIn() || _PageGone() || _ReturnHeld() || _HandedOver() || _LatePage() => false,
  };

  void _observe({required McpAuthenticationObservation observation}) => _states.add(
    McpAuthenticationClientState(
      observation: observation,
      request: currentState.request,
      browser: currentState.browser,
    ),
  );
  void _request({required McpAuthenticationRequestState request}) => _states.add(
    McpAuthenticationClientState(
      observation: currentState.observation,
      request: request,
      browser: currentState.browser,
    ),
  );
  void _browserState({required McpAuthenticationBrowserState browser}) => _states.add(
    McpAuthenticationClientState(
      observation: currentState.observation,
      request: currentState.request,
      browser: browser,
    ),
  );

  @override
  Future<void> onDispose() async {
    _epoch++;
    _bridgeId = null;
    final closing = _states.close();
    await _subscriptions.cancel();
    await _endSignIn();
    await closing;
  }
}

/// Where the sign-in this app opened a page for stands.
sealed class const _SignInPhase();

final class const _NoSignIn() extends _SignInPhase;

/// A sign-in the computer waits for. It outlives a dropped connection.
sealed class const _OwnSignIn({required final String bridgeId, required final String attemptId}) extends _SignInPhase;

final class const _PageOpen({
  required super.bridgeId,
  required super.attemptId,
  required final PluginAuthenticationBrowserOwner owner,
  required final PluginAuthenticationBrowserChallenge challenge,
}) extends _OwnSignIn;

/// Its page failed, closed or returned in vain; the user can open it again.
final class const _PageGone({required super.bridgeId, required super.attemptId}) extends _OwnSignIn;

/// The page returned, and its address waits for the computer. Never stored or logged.
final class const _ReturnHeld({required super.bridgeId, required super.attemptId, required final Uri callback})
    extends _OwnSignIn;

/// The address was sent, once, on the connection of [epoch].
final class const _HandedOver({required super.bridgeId, required super.attemptId, required final int epoch})
    extends _OwnSignIn;

/// The open page of a sign-in the computer gave up on: it only leads the user back to the app.
final class const _LatePage({required final String bridgeId, required final PluginAuthenticationBrowserOwner owner})
    extends _SignInPhase;

final class const _McpAuthenticationBrowserCleanupException({required final Object innerError}) implements Exception {
  @override
  String toString() => "MCP authentication browser cleanup failed";
}
