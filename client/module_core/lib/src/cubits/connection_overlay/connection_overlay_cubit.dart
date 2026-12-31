import "dart:async";

import "package:bloc/bloc.dart";
import "package:meta/meta.dart";
import "package:rxdart/rxdart.dart";
import "package:sesori_shared/sesori_shared.dart";

import "../../capabilities/server_connection/connection_service.dart";
import "../../capabilities/server_connection/models/connection_status.dart";
import "../../capabilities/server_connection/target_bridge_change_tracker.dart";
import "../../repositories/models/bridge_restart.dart";
import "../../services/bridge_restart_tracker.dart";
import "../../services/registered_bridges_service.dart";
import "connection_overlay_state.dart";

/// Drives the app-wide connection banner. Derives what the banner should show
/// from the [ConnectionService] status combined with the
/// [RegisteredBridgesService] latch: a bridge-offline park only warrants the
/// banner when the account actually has a registered bridge — a never-registered
/// account parks offline as a normal part of onboarding and must not be alarmed.
///
/// The combine is reactive on purpose. `ConnectionBridgeOffline` is emitted once
/// per park, so a one-shot registration check at park time could be wrong if the
/// latch resolves (or flips) afterwards; combining the streams re-derives the
/// banner whenever an input changes.
///
/// A bridge-offline park during a restart this app asked that computer for
/// ([BridgeRestartTracker]) reads as the computer restarting instead.
class ConnectionOverlayCubit(
  final ConnectionService _connectionService,
  final RegisteredBridgesService _registeredBridgesService, {
  required final BridgeRestartTracker _bridgeRestartTracker,
  @visibleForTesting final Duration _reconnectingGrace = defaultReconnectingGrace,
}) extends Cubit<ConnectionOverlayState> {
  late final StreamSubscription<void> _subscription;
  Timer? _reconnectingGraceTimer;
  final TargetBridgeChangeTracker _targetChange = TargetBridgeChangeTracker(
    initialStatus: _connectionService.currentStatus,
  );

  /// How long a reconnect must persist before [ConnectionOverlayState.reconnecting]
  /// is surfaced. Routine fast reconnects (foreground resume, a bridge handover)
  /// complete within this window, so the banner appears only when the relay link
  /// is genuinely interrupted. Meanwhile the previous state is retained, except
  /// that a connection-lost banner is cleared at once: it says automatic
  /// reconnect has stopped, which is no longer true once a reconnect runs. This
  /// is what keeps a phone resume quiet — a relay drop observed while the app is
  /// backgrounded parks in connection lost, and the resume reconnect replaces it
  /// before the first foreground frame. A reconnect to another computer retains
  /// nothing either: the previous computer's state is not the new one's.
  static const Duration defaultReconnectingGrace = Duration(seconds: 3);

  // ignore: no_slop_linter/prefer_required_named_parameters, public cubit constructor API
  this
    : super(
        _derive(
          status: _connectionService.currentStatus,
          isRegistered: _registeredBridgesService.isRegistered.value,
          restart: _bridgeRestartTracker.restart.value,
          bridges: _registeredBridgesService.bridges.value,
        ),
      ) {
    _subscription = Rx.combineLatest4(
      _connectionService.status,
      _registeredBridgesService.isRegistered,
      _bridgeRestartTracker.restart,
      _registeredBridgesService.bridges,
      (status, isRegistered, restart, bridges) => (
        status: status,
        derived: _derive(
          status: status,
          isRegistered: isRegistered,
          restart: restart,
          bridges: bridges,
        ),
      ),
    ).listen(_onDerived);
  }

  void _onDerived(({ConnectionStatus status, ConnectionOverlayState derived}) update) {
    if (isClosed) return;
    final derived = update.derived;
    final retargeted = _targetChange.changed(status: update.status);
    if (derived is ConnectionOverlayReconnecting) {
      if (state is ConnectionOverlayReconnecting) return;
      if (retargeted) {
        // The new computer gets its own full grace.
        _reconnectingGraceTimer?.cancel();
        _reconnectingGraceTimer = null;
      }
      if (state is ConnectionOverlayConnectionLost || retargeted) {
        emit(const ConnectionOverlayState.hidden(connected: false));
      }
      _reconnectingGraceTimer ??= Timer(_reconnectingGrace, () {
        _reconnectingGraceTimer = null;
        if (!isClosed) emit(const ConnectionOverlayState.reconnecting());
      });
      return;
    }
    _reconnectingGraceTimer?.cancel();
    _reconnectingGraceTimer = null;
    // Guard equality ourselves: the first combineLatest4 emission replays
    // the same inputs the seeded state was derived from, and bloc does not
    // dedupe a cubit's very first emit — so without this it would surface
    // as a redundant (hidden -> hidden) rebuild on startup.
    if (derived != state) emit(derived);
  }

  /// [bridges] names the computer of a restart.
  static ConnectionOverlayState _derive({
    required ConnectionStatus status,
    required bool isRegistered,
    required BridgeRestart? restart,
    required List<BridgeSummary> bridges,
  }) {
    return switch (status) {
      ConnectionLost(:final reason) => ConnectionOverlayState.connectionLost(reason: reason),
      // A restart keeps its banner until the computer is back.
      ConnectionReconnecting() =>
        _restarting(status: status, restart: restart, bridges: bridges) ?? const ConnectionOverlayState.reconnecting(),
      ConnectionBridgeOffline() =>
        _restarting(status: status, restart: restart, bridges: bridges) ??
            (isRegistered
                ? const ConnectionOverlayState.bridgeOffline()
                : const ConnectionOverlayState.hidden(connected: false)),
      ConnectionConnected() => const ConnectionOverlayState.hidden(connected: true),
      ConnectionDisconnected() => const ConnectionOverlayState.hidden(connected: false),
    };
  }

  /// How long after a restart started the computer can still be seen going
  /// down for it. Seen later than that, it came back and left again.
  static const Duration _goingDownWindow = Duration(minutes: 2);

  /// The restart banner, when [restart] is of the computer [status] targets
  /// and the account's list names it; otherwise the offline park reads as
  /// usual.
  static ConnectionOverlayState? _restarting({
    required ConnectionStatus status,
    required BridgeRestart? restart,
    required List<BridgeSummary> bridges,
  }) {
    if (restart == null || restart.bridgeId != status.targetBridgeId) return null;
    final computer = bridges.where((bridge) => bridge.id == restart.bridgeId).firstOrNull;
    if (computer == null) return null;
    final lastSeenAt = computer.lastSeenAt;
    if (lastSeenAt != null && lastSeenAt.isAfter(restart.startedAt.add(_goingDownWindow))) return null;
    return ConnectionOverlayState.bridgeRestarting(computerName: computer.name, app: restart.app, step: restart.step);
  }

  void reconnect() => _connectionService.reconnect();

  @override
  Future<void> close() async {
    _reconnectingGraceTimer?.cancel();
    _reconnectingGraceTimer = null;
    await _subscription.cancel();
    await super.close();
  }
}
