import "dart:async";

import "package:injectable/injectable.dart";
import "package:sesori_shared/sesori_shared.dart";

import "../capabilities/server_connection/connection_service.dart";
import "../capabilities/server_connection/models/connection_status.dart";
import "../foundation/models/product_analytics/product_analytics_event.dart";
import "../foundation/platform/active_bridge_locality.dart";
import "../logging/logging.dart";
import "../repositories/models/analytics_delivery_result.dart";
import "models/registered_bridges_load.dart";
import "product_analytics_service.dart";
import "registered_bridges_service.dart";

/// Chooses which computer the app works on. The target lives in
/// [ConnectionService], and the registered list only names computers, never
/// chooses one. Held here are whether the user has picked another computer than
/// this one in the current sign-in, which keeps [followLocalComputer] from
/// undoing it, and the names for [leftGone].
@lazySingleton
class SelectedComputerService({
  required final ConnectionService _connectionService,
  required final ActiveBridgeLocality _activeBridgeLocality,
  required final RegisteredBridgesService _registeredBridgesService,
  required final ProductAnalyticsService _productAnalyticsService,
}) {
  bool _pickedAnotherComputer = false;

  /// Every computer named since the app started: the list that lacks a gone
  /// one can no longer name it.
  final Map<String, String> _names = {};
  final StreamController<String?> _leftGone = StreamController<String?>.broadcast();
  late final StreamSubscription<List<BridgeSummary>> _bridgesSubscription;

  this {
    _bridgesSubscription = _registeredBridgesService.bridges.listen((bridges) {
      for (final bridge in bridges) {
        _names[bridge.id] = bridge.name;
      }
    });
  }

  /// The name of each computer [leaveGone] left, once; null when no list named it.
  Stream<String?> get leftGone => _leftGone.stream;

  /// The computer the app works on: the live connection's target, else the
  /// stored one, else `null` when none is known yet.
  Future<String?> targetBridgeId() async =>
      _connectionService.currentStatus.targetBridgeId ?? await _connectionService.readTargetBridgeId();

  /// Resolves the target before the first connection: the stored target wins,
  /// then [localBridgeId], the bridge this surface supervises on its own
  /// computer; otherwise no target is pinned and the relay picks the most
  /// recently connected bridge.
  Future<void> ensureInitialTarget({required String? localBridgeId}) async {
    if (await _connectionService.readTargetBridgeId() != null) return;
    if (localBridgeId == null) return;
    await _connectionService.retarget(bridgeId: localBridgeId);
  }

  /// Whether [followLocalComputer] to [bridgeId] takes the app off a computer it
  /// already works on, which may have screens open.
  bool followingLeavesComputer({required String bridgeId}) {
    final current = _connectionService.currentStatus.targetBridgeId;
    return !_pickedAnotherComputer && current != null && current != bridgeId;
  }

  /// Points the app at this computer's own bridge, whose id [bridgeId] just
  /// appeared or changed (a fresh install, a new login, or a re-registration),
  /// unless the user has picked another computer in this sign-in. Without this
  /// the connection keeps the relay's default computer or an id that is gone.
  /// Navigation is the caller's, as in [select].
  Future<void> followLocalComputer({required String bridgeId}) async {
    if (_pickedAnotherComputer) return;
    await _connectionService.retarget(bridgeId: bridgeId);
  }

  /// Forgets the user's pick at sign-out, so the next sign-in starts on this
  /// computer again.
  void forgetPick() => _pickedAnotherComputer = false;

  /// Switches the app to the computer [bridgeId], reporting where the switch
  /// started. Navigation is the caller's: every switch goes through
  /// `ComputerSwitchDispatcher`, which also returns the app to Projects.
  Future<void> select({required String bridgeId, required ComputerSwitchSource source}) async {
    // Picking this computer is no pick to protect: following it stays right.
    _pickedAnotherComputer = bridgeId != _activeBridgeLocality.localBridgeId;
    final target = _registeredBridgesService.bridges.value.where((bridge) => bridge.id == bridgeId).firstOrNull;
    _reportSwitch(
      event: ProductAnalyticsEvent.computerSwitched(
        source: source,
        targetOnline: target?.status == BridgeRegistrationStatus.active,
      ),
    );
    await _connectionService.retarget(bridgeId: bridgeId);
  }

  /// Leaves the removed computer [bridgeId]. Returns the computer to move to
  /// when the app still works on it: the most recently seen other computer that
  /// is online, else the most recently seen other one. `null` when the app works
  /// elsewhere. When none remains, `null` too, and the target is forgotten, so
  /// the app connects to the next computer set up, as on a first setup.
  /// [wasCurrent] says whether it was the current computer without being the
  /// stored target, as the list's first.
  Future<String?> leaveRemoved({required String bridgeId, required bool wasCurrent}) async {
    // The user may have switched away from it, or to it, while the removal ran.
    final target = await targetBridgeId();
    final others = _registeredBridgesService.bridges.value.where((bridge) => bridge.id != bridgeId);
    if (others.isEmpty) {
      // Any other target is gone too, except this computer's own bridge, which
      // may have registered before the list knows it.
      final localId = _activeBridgeLocality.localBridgeId;
      if (localId != null && target == localId) return null;
      forgetPick();
      await _connectionService.retarget(bridgeId: null);
      return null;
    }
    if (target != bridgeId && (target != null || !wasCurrent)) return null;
    return _nextOf(computers: others)?.id;
  }

  /// The computer the app waits on although it is gone from the account's list,
  /// removed on another device, or null. Only a connection parked offline counts, and
  /// never this computer's own bridge, which registers again by itself. Ask
  /// right after the list loaded: a failed one proves nothing, and neither does
  /// one requested before the app moved to this computer. Parking offline
  /// requests a new one, which then decides.
  String? get goneTargetId {
    final status = _connectionService.currentStatus;
    if (status is! ConnectionBridgeOffline) return null;
    final target = status.targetBridgeId;
    if (target == null || target == _activeBridgeLocality.localBridgeId) return null;
    final load = _registeredBridgesService.load.value;
    if (load is! RegisteredBridgesLoaded || load.targetBridgeId != target) return null;
    return _registeredBridgesService.bridges.value.any((bridge) => bridge.id == target) ? null : target;
  }

  /// Leaves the [goneTargetId] for the computer the app moves to
  /// after a removal, or for none when the account has no other. The user made
  /// no switch, so none is reported; [leftGone] says which computer it was.
  Future<void> leaveGone() async {
    final gone = goneTargetId;
    if (gone == null) return;
    forgetPick();
    _leftGone.add(_names[gone]);
    await _connectionService.retarget(bridgeId: _nextOf(computers: _registeredBridgesService.bridges.value)?.id);
  }

  void _reportSwitch({required ProductAnalyticsEvent event}) {
    unawaited(
      _productAnalyticsService.logEvent(event: event, occurredAtUtc: DateTime.now().toUtc()).then<void>((result) {
        if (result == AnalyticsDeliveryResult.failed && _productAnalyticsService.state.isActive) {
          logw("Failed to deliver computer switch analytics event");
        }
      }),
    );
  }

  /// The most recently seen of [computers], an online one first.
  static BridgeSummary? _nextOf({required Iterable<BridgeSummary> computers}) =>
      computers.where((bridge) => bridge.status == BridgeRegistrationStatus.active).firstOrNull ??
      computers.firstOrNull;

  @disposeMethod
  Future<void> dispose() async {
    await _bridgesSubscription.cancel();
    await _leftGone.close();
  }
}
