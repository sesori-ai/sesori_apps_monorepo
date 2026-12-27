import "dart:async";

import "package:bloc/bloc.dart";

import "../../services/models/registered_bridges_load.dart";
import "../../services/registered_bridges_service.dart";

/// Whether the account's computers have loaded, for the Computers page. The
/// rows themselves come from `ComputerSwitcherCubit`.
class ComputerListCubit({
  required final RegisteredBridgesService _registeredBridgesService,
}) extends Cubit<RegisteredBridgesLoad> {
  late final StreamSubscription<RegisteredBridgesLoad> _subscription;

  this : super(_registeredBridgesService.load.value) {
    _subscription = _registeredBridgesService.load.listen(emit);
    retry();
  }

  /// Asks for the list again, unless the last one still holds.
  void retry() => unawaited(_registeredBridgesService.getRegisteredBridges());

  @override
  Future<void> close() async {
    await _subscription.cancel();
    return await super.close();
  }
}
