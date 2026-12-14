import "dart:async";

import "package:bloc/bloc.dart";

import "../../capabilities/server_connection/connection_service.dart";
import "../../capabilities/server_connection/models/connection_status.dart";
import "../../repositories/models/harness_weekly_allowance.dart";
import "../../repositories/weekly_allowance_repository.dart";

/// The weekly allowance left on each harness, sorted by name: loaded when
/// created and on every reconnect, then kept current by the readings sent
/// after turns. No polling.
class WeeklyAllowanceCubit({
  required final WeeklyAllowanceRepository _repository,
  required final ConnectionService _connectionService,
}) extends Cubit<List<HarnessWeeklyAllowance>> {
  late final StreamSubscription<HarnessWeeklyAllowance> _changesSubscription;
  late final StreamSubscription<ConnectionStatus> _statusSubscription;

  this : super(const []) {
    _changesSubscription = _repository.changes.listen(_apply);
    // Readings sent while the app was away are not replayed.
    _statusSubscription = _connectionService.status
        .skip(1)
        .where((status) => status is ConnectionConnected)
        .listen((_) => unawaited(_load()));
    unawaited(_load());
  }

  /// Bumped by every load, so only the newest one lands.
  int _loads = 0;

  Future<void> _load() async {
    final load = ++_loads;
    final allowances = await _repository.load();
    if (isClosed || load != _loads) return;
    emit(_sorted(allowances));
  }

  void _apply(HarnessWeeklyAllowance allowance) =>
      emit(_sorted([...state.where((other) => other.pluginId != allowance.pluginId), allowance]));

  List<HarnessWeeklyAllowance> _sorted(List<HarnessWeeklyAllowance> allowances) => List.unmodifiable(
    <HarnessWeeklyAllowance>[...allowances]..sort((a, b) => a.displayName.compareTo(b.displayName)),
  );

  @override
  Future<void> close() async {
    await _changesSubscription.cancel();
    await _statusSubscription.cancel();
    await super.close();
  }
}
