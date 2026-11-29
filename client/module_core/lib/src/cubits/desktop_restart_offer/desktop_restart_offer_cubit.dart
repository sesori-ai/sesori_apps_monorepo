import "dart:async";

import "package:bloc/bloc.dart";
import "package:sesori_shared/sesori_shared.dart";

import "../../capabilities/server_connection/connection_service.dart";
import "../../capabilities/server_connection/models/connection_status.dart";
import "../../capabilities/server_connection/models/sse_event.dart";
import "../../capabilities/server_connection/target_bridge_change_tracker.dart";
import "../../foundation/models/product_analytics/product_analytics_event.dart";
import "../../foundation/platform/active_bridge_locality.dart";
import "../../logging/logging.dart";
import "../../repositories/desktop_update_offer_repository.dart";
import "../../repositories/models/analytics_delivery_result.dart";
import "../../repositories/models/desktop_update_offer_result.dart";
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
class DesktopRestartOfferCubit({
  required final ConnectionService _connectionService,
  required final DesktopUpdateOfferRepository _repository,
  required final SseEventTracker _sseEventTracker,
  required final ActiveBridgeLocality _activeBridgeLocality,
  required final ProductAnalyticsService _productAnalyticsService,
}) extends Cubit<DesktopRestartOfferState> {
  late final StreamSubscription<ConnectionStatus> _statuses;
  late final StreamSubscription<SseEvent> _events;
  late final StreamSubscription<Map<String, Map<String, SessionActivityInfo>>> _activity;
  late final TargetBridgeChangeTracker _targetChange = TargetBridgeChangeTracker(
    initialStatus: _connectionService.currentStatus,
  );

  /// What the connected bridge last offered; none while it offers nothing.
  DesktopUpdateOffer _offer = const DesktopUpdateOffer.none();

  /// Whether the connected bridge is a remote Desktop-supervised one, whose
  /// offer events count.
  bool _offersRestart = false;
  bool _wasConnected = false;
  bool _busy = false;

  /// After an accepted restart now, until the connection changes.
  bool _restarting = false;

  /// Bumped when the computer, or whether it offers a restart, changes, so a
  /// request answered afterwards leaves the state alone.
  int _targets = 0;

  /// Each load's number; only the latest load applies.
  int _loads = 0;

  this : super(const DesktopRestartOfferState.hidden()) {
    _statuses = _connectionService.status.listen(_onStatus);
    _events = _connectionService.events.listen(_onEvent);
    _activity = _sseEventTracker.sessionActivity.listen((_) => _emitState());
  }

  /// Asks the bridge to restart Desktop into its update at [timing].
  Future<DesktopRestartRequestOutcome> restart({required DesktopRestartTiming timing}) => _request(
    send: () => _repository.requestRestart(timing: timing),
    onAccepted: () {
      if (timing == DesktopRestartTiming.now) _restarting = true;
      _logRequested(timing: timing);
    },
  );

  /// Withdraws a restart that waits for the computer to be idle.
  Future<DesktopRestartRequestOutcome> cancelScheduled() =>
      _request(send: _repository.cancelPendingRestart, onAccepted: () {});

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
        // A reconnect loads again: the offer may have moved meanwhile, and a
        // restart now ends here.
        if (!_offersRestart || !wasConnected) {
          _offersRestart = true;
          unawaited(_load());
        }
      case ConnectionReconnecting() || ConnectionLost() || ConnectionBridgeOffline():
        if (targetChanged) _reset();
    }
  }

  void _onEvent(SseEvent event) {
    if (isClosed || !_offersRestart || _restarting) return;
    if (event.data case SesoriDesktopUpdateChanged(:final offer)) {
      _offer = offer;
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
        _restarting = false;
      case DesktopUpdateOfferUnsupported() || DesktopUpdateNotReady():
        _offer = const DesktopUpdateOffer.none();
        _restarting = false;
      case DesktopUpdateOfferFailure(:final error):
        // What is shown stays until the next reconnect or offer event.
        logw("Failed to load the Desktop update offer", error);
        return;
    }
    _emitState();
  }

  void _reset() {
    _targets++;
    _loads++;
    _offer = const DesktopUpdateOffer.none();
    _offersRestart = false;
    _busy = false;
    _restarting = false;
    _emitState();
  }

  void _emitState() {
    if (isClosed) return;
    emit(switch (_offer) {
      DesktopUpdateOfferNone() => const DesktopRestartOfferState.hidden(),
      DesktopUpdateOfferReady(:final update) || DesktopUpdateOfferRestartWhenIdle(:final update) when _restarting =>
        DesktopRestartOfferState.restarting(update: update),
      DesktopUpdateOfferReady(:final update) => DesktopRestartOfferState.ready(
        update: update,
        runningSessionCount: _runningSessionCount,
        busy: _busy,
      ),
      DesktopUpdateOfferRestartWhenIdle(:final update) => DesktopRestartOfferState.scheduled(
        update: update,
        runningSessionCount: _runningSessionCount,
        busy: _busy,
      ),
    });
  }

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
    await _statuses.cancel();
    await _events.cancel();
    await _activity.cancel();
    await super.close();
  }
}
