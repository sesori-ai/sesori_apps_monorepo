import "dart:async";

import "package:injectable/injectable.dart";
import "package:sesori_shared/sesori_shared.dart";

import "../platform/route_dispatcher.dart";
import "../services/models/registered_bridges_load.dart";
import "../services/registered_bridges_service.dart";
import "../services/selected_computer_service.dart";

/// Moves the app off a computer that was removed from the account on another
/// device, which would otherwise show as offline forever. It acts only when
/// the auth server just answered with the list, and lands on the shell's home
/// before the connection retargets, as a switch does. The user picked nothing,
/// so [left] says which computer it was.
@lazySingleton
class GoneComputerDispatcher({
  required final RegisteredBridgesService _registeredBridgesService,
  required final SelectedComputerService _selectedComputerService,
  required final RouteDispatcher _routeDispatcher,
}) {
  StreamSubscription<RegisteredBridgesLoad>? _loadSubscription;
  StreamSubscription<List<BridgeSummary>>? _bridgesSubscription;
  final StreamController<String?> _left = StreamController<String?>.broadcast();

  /// Every computer named since the app started: the list that lacks the gone
  /// one can no longer name it.
  final Map<String, String> _names = {};

  /// The name of each computer the app leaves, once; null when no list named it.
  Stream<String?> get left => _left.stream;

  /// Call once at startup, before the relay connects.
  void start() {
    _bridgesSubscription ??= _registeredBridgesService.bridges.listen((bridges) {
      for (final bridge in bridges) {
        _names[bridge.id] = bridge.name;
      }
    });
    _loadSubscription ??= _registeredBridgesService.load
        .where((load) => load is RegisteredBridgesLoaded)
        .listen((_) => _leaveGoneComputer());
  }

  void _leaveGoneComputer() {
    final gone = _selectedComputerService.goneTargetId;
    if (gone == null) return;
    // A sheet open over the home shows the removed computer's data.
    _routeDispatcher.dismissPopups();
    _routeDispatcher.replaceStack(stack: RouteStack(paths: [_routeDispatcher.homePath]));
    unawaited(_selectedComputerService.leaveGone());
    _left.add(_names[gone]);
  }

  @disposeMethod
  Future<void> dispose() async {
    await _loadSubscription?.cancel();
    await _bridgesSubscription?.cancel();
    await _left.close();
  }
}
