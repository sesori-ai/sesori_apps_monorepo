import "dart:async";

import "package:injectable/injectable.dart";

import "../platform/route_dispatcher.dart";
import "../services/models/registered_bridges_load.dart";
import "../services/registered_bridges_service.dart";
import "../services/selected_computer_service.dart";

/// Moves the app off a computer that was removed from the account on another
/// device, which would otherwise show as offline forever. It acts only when
/// the auth server just answered with the list, and lands on the shell's home
/// before the connection retargets, as a switch does.
@lazySingleton
class GoneComputerDispatcher({
  required final RegisteredBridgesService _registeredBridgesService,
  required final SelectedComputerService _selectedComputerService,
  required final RouteDispatcher _routeDispatcher,
}) {
  StreamSubscription<RegisteredBridgesLoad>? _loadSubscription;

  /// Call once at startup, before the relay connects.
  void start() {
    _loadSubscription ??= _registeredBridgesService.load
        .where((load) => load is RegisteredBridgesLoaded)
        .listen((_) => _leaveGoneComputer());
  }

  void _leaveGoneComputer() {
    if (_selectedComputerService.goneTargetId == null) return;
    // A sheet open over the home shows the removed computer's data.
    _routeDispatcher.dismissPopups();
    _routeDispatcher.replaceStack(stack: RouteStack(paths: [_routeDispatcher.homePath]));
    unawaited(_selectedComputerService.leaveGone());
  }

  @disposeMethod
  Future<void> dispose() async {
    await _loadSubscription?.cancel();
  }
}
