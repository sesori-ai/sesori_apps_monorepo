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

  /// Readings that came while the newest load was on its way: newer than
  /// what it returns.
  Map<String, HarnessWeeklyAllowance> _sinceLoad = {};

  Future<void> _load() async {
    final load = ++_loads;
    _sinceLoad = {};
    final allowances = await _repository.load();
    if (isClosed || load != _loads) return;
    emit(_merged(allowances: allowances, readings: _sinceLoad));
  }

  void _apply(HarnessWeeklyAllowance allowance) {
    _sinceLoad[allowance.pluginId] = allowance;
    emit(_merged(allowances: state, readings: {allowance.pluginId: allowance}));
  }

  /// [allowances] with each harness in [readings] replaced, sorted by name.
  List<HarnessWeeklyAllowance> _merged({
    required List<HarnessWeeklyAllowance> allowances,
    required Map<String, HarnessWeeklyAllowance> readings,
  }) => _sorted([
    ...allowances.where((allowance) => !readings.containsKey(allowance.pluginId)),
    ...readings.values,
  ]);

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
