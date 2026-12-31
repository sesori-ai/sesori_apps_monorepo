import "dart:async";

import "package:sesori_dart_core/sesori_dart_core.dart";
import "package:sesori_shared/sesori_shared.dart";
import "package:test/test.dart";

import "../../helpers/test_helpers.dart";

class _LeavingSelectedComputerService() extends FakeSelectedComputerService {
  final StreamController<String?> names = StreamController<String?>.broadcast();

  @override
  Stream<String?> get leftGone => names.stream;
}

class const _Locality({@override required final String? localBridgeId}) implements ActiveBridgeLocality {
  @override
  Stream<String?> get localBridgeIdStream => const Stream.empty();

  @override
  bool isLocalBridge({required String bridgeId}) => bridgeId == localBridgeId;
}

void main() {
  late MockRegisteredBridgesService registeredBridges;
  late _LeavingSelectedComputerService selectedComputer;

  setUp(() {
    registeredBridges = MockRegisteredBridgesService();
    selectedComputer = _LeavingSelectedComputerService();
    addTearDown(selectedComputer.names.close);
  });

  Future<List<LinkedComputerAlert?>> alertsAfter({
    required List<List<BridgeSummary>> lists,
    required String? localBridgeId,
  }) async {
    final cubit = ComputerAlertCubit(
      registeredBridgesService: registeredBridges,
      activeBridgeLocality: _Locality(localBridgeId: localBridgeId),
      selectedComputerService: selectedComputer,
      bridgeSettingsService: stubbedBridgeSettingsService(),
    );
    final alerts = <LinkedComputerAlert?>[];
    final subscription = cubit.stream.listen((alert) {
      switch (alert) {
        case final LinkedComputerAlert? linked:
          alerts.add(linked);
        case RemovedComputerAlert():
          fail("no computer was left");
        case DroppedCheckInsAlert():
          fail("no check-in change was dropped");
      }
    });
    for (final bridges in lists) {
      registeredBridges.emitBridges(bridges: bridges);
      await Future<void>.delayed(Duration.zero);
    }
    await subscription.cancel();
    await cubit.close();
    return alerts;
  }

  final laptop = testBridgeSummary(id: "br_laptop", name: "dev-laptop");
  final workstation = testBridgeSummary(id: "br_workstation", name: "workstation");

  test("announces a computer the list gains", () async {
    final alerts = await alertsAfter(
      lists: [
        [laptop],
        [workstation, laptop],
      ],
      localBridgeId: null,
    );

    expect(alerts.map((alert) => (alert?.bridgeId, alert?.name)), [("br_workstation", "workstation")]);
  });

  test("announces the most recently seen of several computers gained at once", () async {
    final gpuBox = testBridgeSummary(id: "br_gpu", name: "gpu-box");
    final alerts = await alertsAfter(
      lists: [
        // The service publishes the list most recently seen first.
        [laptop],
        [gpuBox, workstation, laptop],
      ],
      localBridgeId: null,
    );

    expect(alerts.map((alert) => alert?.bridgeId), ["br_gpu"]);
  });

  test("withdraws a shown announcement at sign-out", () async {
    final alerts = await alertsAfter(
      lists: [
        [laptop],
        [workstation, laptop],
        [],
      ],
      localBridgeId: null,
    );

    expect(alerts.map((alert) => alert?.bridgeId), ["br_workstation", null]);
  });

  test("announces nothing for the first list, which holds the account's computers", () async {
    final alerts = await alertsAfter(
      lists: [
        [laptop],
      ],
      localBridgeId: null,
    );

    expect(alerts, isEmpty);
  });

  test("announces nothing for the first list after sign-out", () async {
    final alerts = await alertsAfter(
      lists: [
        [laptop],
        [],
        [workstation],
      ],
      localBridgeId: null,
    );

    expect(alerts, isEmpty);
  });

  test("never announces this surface's own computer", () async {
    final alerts = await alertsAfter(
      lists: [
        [laptop],
        [workstation, laptop],
      ],
      localBridgeId: "br_workstation",
    );

    expect(alerts, isEmpty);
  });

  test("announces nothing when only a known computer's status changes", () async {
    final alerts = await alertsAfter(
      lists: [
        [laptop],
        [laptop.copyWith(status: BridgeRegistrationStatus.inactive)],
      ],
      localBridgeId: null,
    );

    expect(alerts, isEmpty);
  });

  test("announces the computer the app left, which an emptied list does not withdraw", () async {
    final cubit = ComputerAlertCubit(
      registeredBridgesService: registeredBridges,
      activeBridgeLocality: const _Locality(localBridgeId: null),
      selectedComputerService: selectedComputer,
      bridgeSettingsService: stubbedBridgeSettingsService(),
    );
    addTearDown(cubit.close);
    selectedComputer.names.add("Studio Mac");
    await pumpEventQueue();
    registeredBridges.emitBridges(bridges: const []);
    await pumpEventQueue();

    expect(cubit.state, isA<RemovedComputerAlert>().having((alert) => alert.name, "name", "Studio Mac"));
  });
}
