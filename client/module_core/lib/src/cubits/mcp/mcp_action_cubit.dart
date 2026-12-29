import "dart:async";

import "package:bloc/bloc.dart";
import "package:sesori_shared/sesori_shared.dart";

import "../../capabilities/server_connection/request_computer.dart";
import "../../services/mcp_service.dart";
import "../../services/models/mcp_action_client_state.dart";

/// Observes the inventory view's action owner without owning its disposal.
class McpActionCubit({required final McpService _service}) extends Cubit<McpActionClientState> {
  this : super(_service.currentAction) {
    _subscription = _service.actions.listen((state) {
      if (!isClosed) emit(state);
    });
  }
  late final StreamSubscription<McpActionClientState> _subscription;

  /// The computer an action started now is for, taken before asking to confirm.
  OnlyComputer get computer => _service.computer;

  Future<void> execute({required OnlyComputer computer, required McpEntryAction action}) =>
      _service.executeAction(action: action, computer: computer);

  @override
  Future<void> close() async {
    await _subscription.cancel();
    await super.close();
  }
}
