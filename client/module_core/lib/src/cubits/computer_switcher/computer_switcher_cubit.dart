import "dart:async";

import "package:bloc/bloc.dart";
import "package:sesori_shared/sesori_shared.dart";

import "../../capabilities/server_connection/connection_service.dart";
import "../../capabilities/server_connection/models/connection_status.dart";
import "../../foundation/platform/active_bridge_locality.dart";
import "../../repositories/sesori_repository.dart";
import "../../services/registered_bridges_service.dart";
import "../../services/selected_computer_service.dart";
import "computer_switcher_state.dart";

/// Feeds a computer switcher: the account's computers, the one the app works
/// on, this surface's own, and what waits on the others.
///
/// Mirrors the registered list as its owner publishes it; the surface that
/// names the computer (the Projects bar's identity) is what fetches it. A
/// switch itself goes through `ComputerSwitchDispatcher`, which owns the
/// navigation that comes with it.
class ComputerSwitcherCubit({
  required final RegisteredBridgesService _registeredBridgesService,
  required final ConnectionService _connectionService,
  required final SelectedComputerService _selectedComputerService,
  required final ActiveBridgeLocality _activeBridgeLocality,
  required final SesoriRepository _sesoriRepository,
}) extends Cubit<ComputerSwitcherState> {
  late final StreamSubscription<List<BridgeSummary>> _bridgesSubscription;
  late final StreamSubscription<ConnectionStatus> _statusSubscription;
  late final StreamSubscription<String?> _localIdSubscription;

  /// Whether [refreshWaitingCounts] is reading, so a second call while it
  /// reads does nothing.
  bool _readingCounts = false;

  this
    : super(
        ComputerSwitcherState(
          computers: _registeredBridgesService.bridges.value,
          targetId: _connectionService.currentStatus.targetBridgeId,
          localId: _activeBridgeLocality.localBridgeId,
          waitingCounts: const {},
        ),
      ) {
    // skip(1): the replayed current values are already in the initial state.
    _bridgesSubscription = _registeredBridgesService.bridges.skip(1).listen((computers) {
      emit(
        ComputerSwitcherState(
          computers: computers,
          targetId: state.targetId,
          localId: state.localId,
          waitingCounts: state.waitingCounts,
        ),
      );
    });
    _statusSubscription = _connectionService.status
        .skip(1)
        // A disconnected status names no target, which does not unpick the
        // computer; an unpinned connection has forgotten it.
        .where((status) => status is! ConnectionDisconnected)
        .listen((status) => _adoptTarget(targetId: status.targetBridgeId));
    _localIdSubscription = _activeBridgeLocality.localBridgeIdStream.listen((localId) {
      if (localId == state.localId) return;
      emit(
        ComputerSwitcherState(
          computers: state.computers,
          targetId: state.targetId,
          localId: localId,
          waitingCounts: state.waitingCounts,
        ),
      );
    });
    // Before any connection names a target, the stored pick is the target.
    if (state.targetId == null) unawaited(_readStoredTarget());
  }

  /// Reads how many questions and To-dos wait on each other online computer,
  /// one computer at a time, each count showing as it arrives. A computer
  /// that cannot be read loses its count.
  Future<void> refreshWaitingCounts() async {
    if (_readingCounts) return;
    _readingCounts = true;
    try {
      final others = state.computers.where(
        (computer) => computer.id != state.currentId && computer.status == BridgeRegistrationStatus.active,
      );
      for (final computer in others.toList()) {
        final count = await _sesoriRepository.waitingCountOn(bridgeId: computer.id);
        if (isClosed) return;
        emit(
          ComputerSwitcherState(
            computers: state.computers,
            targetId: state.targetId,
            localId: state.localId,
            waitingCounts: {
              for (final entry in state.waitingCounts.entries)
                if (entry.key != computer.id) entry.key: entry.value,
              computer.id: ?count,
            },
          ),
        );
      }
    } finally {
      _readingCounts = false;
    }
  }

  Future<void> _readStoredTarget() async {
    final targetId = await _selectedComputerService.targetBridgeId();
    if (isClosed || targetId == null || state.targetId != null) return;
    _adoptTarget(targetId: targetId);
  }

  void _adoptTarget({required String? targetId}) {
    if (targetId == state.targetId) return;
    emit(
      ComputerSwitcherState(
        computers: state.computers,
        targetId: targetId,
        localId: state.localId,
        waitingCounts: state.waitingCounts,
      ),
    );
  }

  @override
  Future<void> close() async {
    await _bridgesSubscription.cancel();
    await _statusSubscription.cancel();
    await _localIdSubscription.cancel();
    await super.close();
  }
}
