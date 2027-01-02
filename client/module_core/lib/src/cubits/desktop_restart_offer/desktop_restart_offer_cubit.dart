import "dart:async";

import "package:bloc/bloc.dart";
import "package:sesori_shared/sesori_shared.dart";

import "../../capabilities/server_connection/connection_service.dart";
import "../../capabilities/server_connection/models/connection_status.dart";
import "../../capabilities/server_connection/models/sse_event.dart";
import "../../capabilities/server_connection/request_computer.dart";
import "../../capabilities/server_connection/target_bridge_change_tracker.dart";
import "../../foundation/models/product_analytics/product_analytics_event.dart";
import "../../foundation/models/when_idle_restart.dart";
import "../../foundation/platform/active_bridge_locality.dart";
import "../../foundation/platform/bridge_capabilities.dart";
import "../../logging/logging.dart";
import "../../repositories/desktop_update_offer_repository.dart";
import "../../repositories/models/analytics_delivery_result.dart";
import "../../repositories/models/bridge_restart.dart";
import "../../repositories/models/desktop_update_offer_result.dart";
import "../../repositories/restart_impact_repository.dart";
import "../../services/bridge_restart_tracker.dart";
import "../../services/models/session_activity_info.dart";
import "../../services/product_analytics_service.dart";
import "../../services/sse_event_tracker.dart";
import "desktop_restart_offer_state.dart";

/// Offers to restart the connected computer's Sesori Desktop into the update
/// it has already verified, now or once the computer is idle.
///
/// Only a remote Desktop-supervised bridge offers it; this surface's own
/// bridge and command-line bridges never do. The offer stays put while the
/// connection drops and comes back for the same computer, and goes on a switch
/// to another computer or a disconnect.
///
/// A restart now from here walks [DesktopRestartStage]s as the connection
/// shows them, and ends in [DesktopRestartOfferState.updated] once the bridge
/// no longer offers that update. It marks the restart started in
/// [BridgeRestartTracker], so the connection banner reads the drop as a restart.
class DesktopRestartOfferCubit({
  required final ConnectionService _connectionService,
  required final DesktopUpdateOfferRepository _repository,
  required final RestartImpactRepository _restartImpactRepository,
  required final SseEventTracker _sseEventTracker,
  required final ActiveBridgeLocality _activeBridgeLocality,
  required final ProductAnalyticsService _productAnalyticsService,
  required final BridgeRestartTracker _bridgeRestartTracker,
}) extends Cubit<DesktopRestartOfferState> {
  /// How long "Updated to …" stays before the row goes.
  static const Duration updatedHold = Duration(seconds: 10);

  /// How long a restart may stay on stopping, still connected, before the app
  /// takes it that Desktop dropped it (a locked Mac, a failed relaunch) and
  /// offers the update again.
  static const Duration stoppingTimeout = Duration(seconds: 60);

  late final StreamSubscription<ConnectionStatus> _statuses;
  late final StreamSubscription<SseEvent> _events;
  late final StreamSubscription<Map<String, Map<String, SessionActivityInfo>>> _activity;
  late final StreamSubscription<BridgeRestart?> _restartRecord;
  late final TargetBridgeChangeTracker _targetChange = TargetBridgeChangeTracker(
    initialStatus: _connectionService.currentStatus,
  );

  /// What the connected bridge last offered; none while it offers nothing.
  DesktopUpdateOffer _offer = const DesktopUpdateOffer.none();

  /// Whether the connected bridge is a remote Desktop-supervised one, whose
  /// offer events count.
  bool _offersRestart = false;

  /// Whether that bridge reports loss-aware holds (>= 2.0.4). A legacy bridge
  /// only waits a fixed 15 quiet minutes and never sends `waitingFor`, so the
  /// row keeps the controls and wording that work against it.
  bool _bridgeLossAware = false;
  bool _wasConnected = false;
  bool _busy = false;

  /// A restart now from here, from its acceptance until a moment after it
  /// came back; none otherwise.
  _Restart? _restart;

  /// The update the last accepted restart never went into. Desktop can also be
  /// replaced without going offline, so it says nothing about other updates.
  DesktopUpdateVersion? _notRestarted;
  Timer? _updatedTimer;
  Timer? _stoppingTimer;

  /// The background commands a restart stops, as last asked.
  int _commandCount = 0;

  /// Bumped when the computer, or whether it offers a restart, changes, so a
  /// request answered afterwards leaves the state alone.
  int _targets = 0;

  /// Each load's number; only the latest load applies.
  int _loads = 0;

  this : super(const DesktopRestartOfferState.hidden()) {
    _statuses = _connectionService.status.listen(_onStatus);
    _events = _connectionService.events.listen(_onEvent);
    _activity = _sseEventTracker.sessionActivity.listen((_) => _emitState());
    _restartRecord = _bridgeRestartTracker.restart.listen((_) => _emitState());
  }

  /// The computer an action started now is for, taken before asking to confirm.
  OnlyComputer get computer => _connectionService.currentComputer;

  /// What a restart of [computer] would stop right now, null when it can't
  /// say. The offer is busy meanwhile.
  Future<RestartImpact?> restartImpact({required OnlyComputer computer}) async {
    final target = _targets;
    _busy = true;
    _emitState();
    final impact = await _restartImpactRepository.read(computer: computer);
    if (!isClosed && target == _targets) {
      _busy = false;
      _commandCount = impact?.commandCount ?? 0;
      _emitState();
    }
    return impact;
  }

  /// What the connected bridge waits for when it restarts Desktop once idle,
  /// with [impact] what a restart stops. A bridge that couldn't say that can't
  /// be asked to wait either.
  WhenIdleRestart whenIdleFor({required RestartImpact? impact}) {
    if (impact == null) return const WhenIdleRestart.notOffered();
    return _bridgeLossAware
        ? WhenIdleRestart.untilNothingIsLost(quietPluginIds: impact.unseenPluginIds)
        : const WhenIdleRestart.afterQuietWindow();
  }

  /// Asks the bridge to restart Desktop into its update at [timing].
  Future<DesktopRestartRequestOutcome> restart({
    required OnlyComputer computer,
    required DesktopRestartTiming timing,
  }) {
    _notRestarted = null;
    return _request(
      send: () => _repository.requestRestart(timing: timing, computer: computer),
      onAccepted: () {
        if (timing == DesktopRestartTiming.now) {
          switch (_offer) {
            case DesktopUpdateOfferReady(:final update) || DesktopUpdateOfferRestartWhenIdle(:final update):
              _startRestart(update: update);
            case DesktopUpdateOfferNone():
              break;
          }
        }
        _logRequested(timing: timing);
      },
    );
  }

  /// Withdraws a restart that waits for the computer to be idle.
  Future<DesktopRestartRequestOutcome> cancelScheduled() => _request(
    send: () => _repository.cancelPendingRestart(computer: _connectionService.currentComputer),
    onAccepted: () {},
  );

  Future<DesktopRestartRequestOutcome> _request({
    required Future<DesktopUpdateOfferResult> Function() send,
    required void Function() onAccepted,
  }) async {
    final target = _targets;
    _busy = true;
    _emitState();
    final result = await send();
    if (isClosed) return _outcomeOf(result: result);
    final sameTarget = target == _targets;
    if (sameTarget) _busy = false;
    switch (result) {
      case DesktopUpdateOfferLoaded(:final offer):
        if (sameTarget) {
          _offer = offer;
          onAccepted();
        }
      case DesktopUpdateNotReady():
        if (sameTarget) unawaited(_load());
      case DesktopUpdateOfferUnsupported():
        logw("The bridge has no Desktop update routes any more");
      case DesktopUpdateOfferFailure(:final error):
        logw("Failed to send a Desktop restart request", error);
    }
    _emitState();
    return _outcomeOf(result: result);
  }

  static DesktopRestartRequestOutcome _outcomeOf({required DesktopUpdateOfferResult result}) => switch (result) {
    DesktopUpdateOfferLoaded() => DesktopRestartRequestOutcome.accepted,
    DesktopUpdateNotReady() => DesktopRestartRequestOutcome.updateGone,
    DesktopUpdateOfferUnsupported() || DesktopUpdateOfferFailure() => DesktopRestartRequestOutcome.failed,
  };

  /// Starts walking the stages of a restart into [update].
  void _startRestart({required DesktopUpdateVersion update}) {
    final bridgeId = _connectionService.currentStatus.targetBridgeId;
    if (bridgeId == null) return;
    // A read sent before the restart can't decide it.
    _loads++;
    // The drop can arrive before the bridge's answer to the request.
    final stage = switch (_connectionService.currentStatus) {
      ConnectionConnected() || ConnectionDisconnected() => _Stage.stopping,
      ConnectionBridgeOffline() => _Stage.installing,
      ConnectionReconnecting() || ConnectionLost() => _Stage.reconnecting,
    };
    _restart = _Restarting(update: update, stage: stage);
    _bridgeRestartTracker.markStarted(bridgeId: bridgeId, app: RestartingApp.sesoriDesktop);
    _stoppingTimer?.cancel();
    _stoppingTimer = switch (stage) {
      _Stage.stopping => Timer(stoppingTimeout, _abandonRestart),
      _Stage.installing || _Stage.reconnecting => null,
    };
  }

  /// Moves a restart from here to [stage]; nothing when none runs.
  void _advance({required _Stage stage}) {
    if (_restart case _Restarting(:final update)) {
      // Desktop went: the restart is under way.
      _stoppingTimer?.cancel();
      _restart = _Restarting(update: update, stage: stage);
      _emitState();
    }
  }

  /// Desktop never went after the restart was accepted: the update is offered
  /// again, saying so, so it can be retried.
  void _abandonRestart() {
    final restart = _restart;
    if (isClosed || restart is! _Restarting) return;
    _stoppingTimer?.cancel();
    _restart = null;
    _notRestarted = restart.update;
    if (_connectionService.currentStatus.targetBridgeId case final bridgeId?) {
      _bridgeRestartTracker.markAbandoned(bridgeId: bridgeId);
    }
    _emitState();
  }

  void _onStatus(ConnectionStatus status) {
    if (isClosed) return;
    final targetChanged = _targetChange.changed(status: status);
    final wasConnected = _wasConnected;
    _wasConnected = status is ConnectionConnected;
    switch (status) {
      case ConnectionDisconnected():
        _reset();
      case ConnectionConnected(:final health):
        final local = switch (status.targetBridgeId) {
          final bridgeId? => _activeBridgeLocality.isLocalBridge(bridgeId: bridgeId),
          null => false,
        };
        if (health.bridgeKind != BridgeKind.desktop || local) {
          if (_offersRestart || targetChanged) _reset();
          return;
        }
        if (targetChanged) _reset();
        // The bridge's version maps to this capability behind the
        // repository/foundation boundary, so the legacy controls stay the safe
        // default when the version can't be read (see BridgeCapabilities).
        _bridgeLossAware = BridgeCapabilities.fromHealth(health: health).lossAwareRestart;
        // A reconnect loads again: the offer may have moved meanwhile, and a
        // restart now waits for it to learn whether the update arrived.
        if (!_offersRestart || !wasConnected) {
          _offersRestart = true;
          if (!wasConnected) _advance(stage: _Stage.reconnecting);
          unawaited(_load());
        }
      // A reset on a switch leaves no restart to advance.
      case ConnectionBridgeOffline():
        if (targetChanged) _reset();
        _notRestarted = null;
        _advance(stage: _Stage.installing);
        _emitState();
      case ConnectionReconnecting():
        if (targetChanged) _reset();
        _advance(stage: _Stage.reconnecting);
      case ConnectionLost():
        if (targetChanged) _reset();
    }
  }

  void _onEvent(SseEvent event) {
    if (isClosed || !_offersRestart) return;
    // A scheduled restart fired: it walks the same stages as one from here.
    if (event.data case SesoriDesktopUpdateRestartStarted(:final update) when _restart == null) {
      _startRestart(update: update);
      _emitState();
      return;
    }
    if (event.data case SesoriDesktopUpdateChanged(:final offer)) {
      switch (_restart) {
        case _Restarting(stage: _Stage.reconnecting) when _wasConnected:
          // The bridge is back and spoke first: its offer decides the restart.
          _loads++;
          _offer = offer;
          _settleRestart();
        case _Restarting(stage: _Stage.stopping, :final update) when offer != DesktopUpdateOffer.ready(update: update):
          // Still connected, and the offer moved on from the update it
          // restarts into (the bridge echoes that one): Desktop never went.
          _offer = offer;
          _abandonRestart();
        case _Restarting(stage: _Stage.stopping):
          // The echo: kept, so a restart Desktop never starts offers it.
          _offer = offer;
          return;
        case _Restarting():
          // Until Desktop has gone and come back, its offer says nothing new.
          return;
        case _Updated() || null:
          _offer = offer;
      }
      _emitState();
    }
  }

  Future<void> _load() async {
    final load = ++_loads;
    final result = await _repository.load();
    if (isClosed || load != _loads) return;
    switch (result) {
      case DesktopUpdateOfferLoaded(:final offer):
        _offer = offer;
      case DesktopUpdateOfferUnsupported() || DesktopUpdateNotReady():
        _offer = const DesktopUpdateOffer.none();
      case DesktopUpdateOfferFailure(:final error):
        logw("Failed to load the Desktop update offer", error);
        // What is shown stays until the next reconnect or offer event. A
        // restart can't say whether it updated, so it stops and its row hides.
        if (_restart is _Restarting) {
          _restart = null;
          _offer = const DesktopUpdateOffer.none();
          _emitState();
        }
        return;
    }
    _settleRestart();
    _emitState();
  }

  /// Ends a restart once the reconnected bridge's offer is known: still
  /// offering the same update means Desktop came back without it.
  void _settleRestart() {
    if (_restart case _Restarting(:final update)) {
      _restart = _offers(update: update) ? null : _Updated(update: update);
      if (_restart is _Updated) {
        _updatedTimer = Timer(updatedHold, () {
          _restart = null;
          _emitState();
        });
      }
    }
  }

  bool _offers({required DesktopUpdateVersion update}) => switch (_offer) {
    DesktopUpdateOfferReady(update: final offered) ||
    DesktopUpdateOfferRestartWhenIdle(update: final offered) => offered == update,
    DesktopUpdateOfferNone() => false,
  };

  void _reset() {
    _commandCount = 0;
    _targets++;
    _loads++;
    _offer = const DesktopUpdateOffer.none();
    _offersRestart = false;
    _bridgeLossAware = false;
    _busy = false;
    _restart = null;
    _notRestarted = null;
    _updatedTimer?.cancel();
    _stoppingTimer?.cancel();
    _emitState();
  }

  void _emitState() {
    if (isClosed) return;
    emit(switch (_restart) {
      _Restarting(:final update, :final stage) => DesktopRestartOfferState.restarting(
        update: update,
        slow: _slow,
        stage: switch (stage) {
          _Stage.stopping => DesktopRestartStage.stopping(
            runningSessionCount: _runningSessionCount,
            commandCount: _commandCount,
          ),
          _Stage.installing => const DesktopRestartStage.installing(),
          _Stage.reconnecting => const DesktopRestartStage.reconnecting(),
        },
      ),
      _Updated(:final update) => DesktopRestartOfferState.updated(update: update),
      null => switch (_offer) {
        DesktopUpdateOfferNone() => const DesktopRestartOfferState.hidden(),
        DesktopUpdateOfferReady(:final update) => DesktopRestartOfferState.ready(
          update: update,
          runningSessionCount: _runningSessionCount,
          busy: _busy,
          notRestarted: _notRestarted == update,
        ),
        DesktopUpdateOfferRestartWhenIdle(:final update, :final waitingFor) => DesktopRestartOfferState.scheduled(
          update: update,
          waitingFor: waitingFor,
          runningSessionCount: _runningSessionCount,
          busy: _busy,
          lossAware: _bridgeLossAware,
        ),
      },
    });
  }

  /// Whether this computer's Desktop restart takes longer than usual.
  bool get _slow => switch (_bridgeRestartTracker.restart.value) {
    BridgeRestart(:final bridgeId, :final app, :final step) =>
      step != BridgeRestartStep.restarting &&
          app == RestartingApp.sesoriDesktop &&
          bridgeId == _connectionService.currentStatus.targetBridgeId,
    null => false,
  };

  int get _runningSessionCount => _sseEventTracker.currentSessionActivity.values
      .expand((sessions) => sessions.values)
      .where((session) => session.isRunning)
      .length;

  void _logRequested({required DesktopRestartTiming timing}) {
    unawaited(
      _productAnalyticsService
          .logEvent(
            event: DesktopRestartRequestedEvent(timing: AnalyticsDesktopRestartTiming.of(timing: timing)),
            occurredAtUtc: DateTime.now().toUtc(),
          )
          .then<void>((result) {
            if (result == AnalyticsDeliveryResult.failed && _productAnalyticsService.state.isActive) {
              logw("Failed to deliver the Desktop restart analytics event");
            }
          })
          .catchError((Object error, StackTrace stackTrace) {
            logw("Failed to deliver the Desktop restart analytics event", error, stackTrace);
          }),
    );
  }

  @override
  Future<void> close() async {
    _updatedTimer?.cancel();
    _stoppingTimer?.cancel();
    await _statuses.cancel();
    await _events.cancel();
    await _activity.cancel();
    await _restartRecord.cancel();
    await super.close();
  }
}

/// A restart now from here.
sealed class const _Restart();

/// Desktop accepted a restart into [update], which the app sees at [stage].
final class const _Restarting({
  required final DesktopUpdateVersion update,
  required final _Stage stage,
}) extends _Restart;

/// Desktop came back on [update].
final class const _Updated({required final DesktopUpdateVersion update}) extends _Restart;

enum _Stage() {
  stopping,
  installing,
  reconnecting,
}
