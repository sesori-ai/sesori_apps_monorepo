import "package:injectable/injectable.dart";

import "../foundation/models/product_analytics/product_analytics_event.dart";
import "../platform/route_dispatcher.dart";
import "../services/selected_computer_service.dart";

/// The single entry point for switching computers. A switch always lands on
/// the shell's home on the new computer: whatever is open over it closes and
/// the stack is replaced before the connection retargets, so no deeper screen
/// ever has its computer change underneath it.
@lazySingleton
class ComputerSwitchDispatcher({
  required final SelectedComputerService _selectedComputerService,
  required final RouteDispatcher _routeDispatcher,
}) {
  Future<void> switchTo({required String bridgeId, required ComputerSwitchSource source}) async {
    _routeDispatcher.returnHome();
    await _selectedComputerService.select(bridgeId: bridgeId, source: source);
  }

  /// Moves the app to this computer's own bridge, whose id [bridgeId] just
  /// appeared or changed. The shell stays as it is when the app doesn't leave
  /// a computer by it.
  Future<void> followLocalComputer({required String bridgeId}) async {
    if (_selectedComputerService.followingLeavesComputer(bridgeId: bridgeId)) _routeDispatcher.returnHome();
    await _selectedComputerService.followLocalComputer(bridgeId: bridgeId);
  }
}
