import "package:mocktail/mocktail.dart";
import "package:rxdart/rxdart.dart";
import "package:sesori_dart_core/sesori_dart_core.dart";
import "package:sesori_shared/sesori_shared.dart";
import "package:test/test.dart";

import "../helpers/test_helpers.dart";

class _Locality({required final String? _localBridgeId}) implements ActiveBridgeLocality {
  @override
  String? get localBridgeId => _localBridgeId;

  @override
  Stream<String?> get localBridgeIdStream => const Stream.empty();

  @override
  bool isLocalBridge({required String bridgeId}) => bridgeId == _localBridgeId;
}

void main() {
  late MockConnectionService connection;
  late MockRegisteredBridgesService registeredBridges;
  late MockProductAnalyticsService analytics;

  setUpAll(registerAllFallbackValues);

  setUp(() {
    connection = MockConnectionService();
    registeredBridges = MockRegisteredBridgesService();
    analytics = stubbedProductAnalyticsService();
    final load = BehaviorSubject<RegisteredBridgesLoad>.seeded(const RegisteredBridgesLoaded(targetBridgeId: "gone"));
    addTearDown(load.close);
    when(() => registeredBridges.load).thenAnswer((_) => load.stream);
    when(() => connection.retarget(bridgeId: any(named: "bridgeId"))).thenAnswer((_) async {});
  });

  SelectedComputerService build({required String? stored, required String? local}) {
    when(connection.readTargetBridgeId).thenAnswer((_) async => stored);
    final service = SelectedComputerService(
      connectionService: connection,
      activeBridgeLocality: _Locality(localBridgeId: local),
      registeredBridgesService: registeredBridges,
      productAnalyticsService: analytics,
    );
    addTearDown(service.dispose);
    return service;
  }

  ProductAnalyticsEvent reportedEvent() =>
      verify(
            () => analytics.logEvent(
              event: captureAny(named: "event"),
              occurredAtUtc: any(named: "occurredAtUtc"),
            ),
          ).captured.single
          as ProductAnalyticsEvent;

  test("select reports the switch with its source and the target's state, then retargets", () async {
    registeredBridges.emitBridges(
      bridges: [
        testBridgeSummary(id: "online"),
        testBridgeSummary(id: "offline", status: BridgeRegistrationStatus.inactive),
      ],
    );
    final service = build(stored: null, local: null);

    await service.select(bridgeId: "offline", source: ComputerSwitchSource.menu);

    final event = reportedEvent();
    expect(event.wireName, "computer_switched");
    expect(event.parameters, {"source": "menu", "target_online": "false"});
    verify(() => connection.retarget(bridgeId: "offline")).called(1);

    await service.select(bridgeId: "online", source: ComputerSwitchSource.menu);
    expect(reportedEvent().parameters, {"source": "menu", "target_online": "true"});
  });

  test("select reports a computer missing from the list as offline", () async {
    await build(stored: null, local: null).select(bridgeId: "unknown", source: ComputerSwitchSource.notification);

    expect(reportedEvent().parameters, {"source": "notification", "target_online": "false"});
    verify(() => connection.retarget(bridgeId: "unknown")).called(1);
  });

  group("leaveRemoved", () {
    Future<String?> replacement({
      required List<BridgeSummary> bridges,
      required String removed,
      required String? stored,
      required bool wasCurrent,
    }) {
      registeredBridges.emitBridges(bridges: bridges);
      when(() => connection.currentStatus).thenReturn(const ConnectionStatus.disconnected());
      return build(stored: stored, local: null).leaveRemoved(bridgeId: removed, wasCurrent: wasCurrent);
    }

    final two = [testBridgeSummary(id: "removed"), testBridgeSummary(id: "other")];

    test("moves away from the stored target", () async {
      expect(await replacement(bridges: two, removed: "removed", stored: "removed", wasCurrent: false), "other");
    });

    test("moves away from a current computer without a stored target", () async {
      expect(await replacement(bridges: two, removed: "removed", stored: null, wasCurrent: true), "other");
    });

    test("keeps a switch elsewhere made while the removal ran", () async {
      expect(await replacement(bridges: two, removed: "removed", stored: "other", wasCurrent: true), isNull);
    });

    test("moves nowhere when the removed computer was not current", () async {
      expect(await replacement(bridges: two, removed: "removed", stored: null, wasCurrent: false), isNull);
    });

    test("prefers the first other online computer", () async {
      expect(
        await replacement(
          bridges: [
            testBridgeSummary(id: "removed"),
            testBridgeSummary(id: "offline", status: BridgeRegistrationStatus.inactive),
            testBridgeSummary(id: "online"),
            testBridgeSummary(id: "online-older"),
          ],
          removed: "removed",
          stored: null,
          wasCurrent: true,
        ),
        "online",
      );
    });

    test("falls back to the first other computer when none is online", () async {
      expect(
        await replacement(
          bridges: [
            testBridgeSummary(id: "offline", status: BridgeRegistrationStatus.inactive),
            testBridgeSummary(id: "removed"),
            testBridgeSummary(id: "offline-older", status: BridgeRegistrationStatus.inactive),
          ],
          removed: "removed",
          stored: null,
          wasCurrent: true,
        ),
        "offline",
      );
    });

    test("forgets the target when no other computer remains", () async {
      expect(
        await replacement(
          bridges: [testBridgeSummary(id: "removed")],
          removed: "removed",
          stored: null,
          wasCurrent: true,
        ),
        isNull,
      );
      verify(() => connection.retarget(bridgeId: null)).called(1);
      expect(await replacement(bridges: const [], removed: "removed", stored: "removed", wasCurrent: true), isNull);
      verify(() => connection.retarget(bridgeId: null)).called(1);
    });

    test("with no computer left, keeps only this computer's own bridge as the target", () async {
      when(() => connection.currentStatus).thenReturn(const ConnectionStatus.disconnected());
      await build(stored: "gone", local: "local").leaveRemoved(bridgeId: "removed", wasCurrent: false);
      verify(() => connection.retarget(bridgeId: null)).called(1);

      await build(stored: "local", local: "local").leaveRemoved(bridgeId: "removed", wasCurrent: false);
      verifyNever(() => connection.retarget(bridgeId: any(named: "bridgeId")));
    });
  });

  test("a stored target wins over the local computer", () async {
    await build(stored: "remote", local: null).ensureInitialTarget(localBridgeId: "local");

    verifyNever(() => connection.retarget(bridgeId: any(named: "bridgeId")));
  });

  test("without a stored target the local computer is pinned", () async {
    await build(stored: null, local: null).ensureInitialTarget(localBridgeId: "local");

    verify(() => connection.retarget(bridgeId: "local")).called(1);
  });

  test("without a stored target or a local computer nothing is pinned", () async {
    await build(stored: null, local: null).ensureInitialTarget(localBridgeId: null);

    verifyNever(() => connection.retarget(bridgeId: any(named: "bridgeId")));
  });

  test("a new local computer id becomes the target", () async {
    await build(stored: "relay-default", local: null).followLocalComputer(bridgeId: "local");

    verify(() => connection.retarget(bridgeId: "local")).called(1);
  });

  test("following leaves a computer only when the app works on another one and none was picked", () async {
    void workOn(String? id) => when(() => connection.currentStatus).thenReturn(
      ConnectionStatus.reconnecting(
        config: ServerConnectionConfig(relayUrl: "relay", authToken: "t", bridgeId: id),
      ),
    );
    final service = build(stored: null, local: "local");
    workOn(null);
    expect(service.followingLeavesComputer(bridgeId: "local-new"), isFalse);
    workOn("local-new");
    expect(service.followingLeavesComputer(bridgeId: "local-new"), isFalse);
    workOn("local");
    expect(service.followingLeavesComputer(bridgeId: "local-new"), isTrue);

    await service.select(bridgeId: "remote", source: ComputerSwitchSource.menu);
    workOn("remote");
    expect(service.followingLeavesComputer(bridgeId: "local-new"), isFalse);
  });

  test("another computer picked in this sign-in is never replaced by the local one", () async {
    final service = build(stored: null, local: "local");
    await service.select(bridgeId: "remote", source: ComputerSwitchSource.menu);

    await service.followLocalComputer(bridgeId: "local-new");

    verifyNever(() => connection.retarget(bridgeId: "local-new"));
  });

  test("picking this computer keeps following it", () async {
    final service = build(stored: null, local: "local");
    await service.select(bridgeId: "remote", source: ComputerSwitchSource.menu);
    await service.select(bridgeId: "local", source: ComputerSwitchSource.menu);

    await service.followLocalComputer(bridgeId: "local-new");

    verify(() => connection.retarget(bridgeId: "local-new")).called(1);
  });

  test("a sign-out forgets the pick, so the next sign-in follows this computer", () async {
    final service = build(stored: null, local: "local");
    await service.select(bridgeId: "remote", source: ComputerSwitchSource.menu);

    service.forgetPick();
    await service.followLocalComputer(bridgeId: "local-new");

    verify(() => connection.retarget(bridgeId: "local-new")).called(1);
  });

  test("the target is the live connection's, else the stored one", () async {
    when(() => connection.currentStatus).thenReturn(const ConnectionStatus.disconnected());
    final service = build(stored: "stored", local: null);
    expect(await service.targetBridgeId(), "stored");

    when(() => connection.currentStatus).thenReturn(
      const ConnectionStatus.reconnecting(
        config: ServerConnectionConfig(relayUrl: "relay", authToken: "t", bridgeId: "live"),
      ),
    );
    expect(await service.targetBridgeId(), "live");
  });

  group("a target gone from the account's list", () {
    const config = ServerConnectionConfig(relayUrl: "relay.example.com", authToken: "test-token", bridgeId: "gone");
    const offline = ConnectionStatus.bridgeOffline(config: config);

    bool isGone({required ConnectionStatus status, required List<String> listed, required String? local}) {
      when(() => connection.currentStatus).thenReturn(status);
      registeredBridges.emitBridges(bridges: [for (final id in listed) testBridgeSummary(id: id)]);
      return build(stored: "gone", local: local).goneTargetId == "gone";
    }

    test("is gone when the app waits on it", () {
      expect(isGone(status: offline, listed: ["other"], local: "other"), isTrue);
      expect(isGone(status: offline, listed: [], local: null), isTrue);
    });

    test("is not gone while the list has it", () {
      expect(isGone(status: offline, listed: ["other", "gone"], local: null), isFalse);
    });

    test("is not gone when it is this computer's own bridge", () {
      expect(isGone(status: offline, listed: ["other"], local: "gone"), isFalse);
    });

    test("is not gone unless the connection is parked offline on it", () {
      for (final status in const [
        ConnectionStatus.connected(
          config: config,
          health: HealthResponse(healthy: true, version: "0.1.200", filesystemAccessDegraded: false),
        ),
        ConnectionStatus.reconnecting(config: config),
        ConnectionStatus.connectionLost(config: config),
        ConnectionStatus.disconnected(),
        ConnectionStatus.bridgeOffline(
          config: ServerConnectionConfig(relayUrl: "relay.example.com", authToken: "test-token", bridgeId: null),
        ),
      ]) {
        expect(
          isGone(status: status, listed: ["other"], local: null),
          isFalse,
          reason: "$status",
        );
      }
    });

    test("is left for the most recent online computer, without reporting a switch", () async {
      registeredBridges.emitBridges(
        bridges: [
          testBridgeSummary(id: "offline", status: BridgeRegistrationStatus.inactive),
          testBridgeSummary(id: "online"),
        ],
      );
      when(() => connection.currentStatus).thenReturn(offline);
      await build(stored: "gone", local: null).leaveGone();

      verify(() => connection.retarget(bridgeId: "online")).called(1);
      verifyNever(
        () => analytics.logEvent(
          event: any(named: "event"),
          occurredAtUtc: any(named: "occurredAtUtc"),
        ),
      );
    });

    test("is named once by the lists before the one that lacks it", () async {
      when(() => connection.currentStatus).thenReturn(offline);
      final service = build(stored: "gone", local: null);
      final left = <String?>[];
      service.leftGone.listen(left.add);
      registeredBridges.emitBridges(
        bridges: [testBridgeSummary(id: "gone", name: "Studio Mac")],
      );
      await pumpEventQueue();
      await service.leaveGone();
      await pumpEventQueue();
      expect(left, isEmpty, reason: "still listed");

      registeredBridges.emitBridges(bridges: const []);
      await service.leaveGone();
      await pumpEventQueue();
      expect(left, ["Studio Mac"]);
    });

    test("is left without a name when no list named it", () async {
      when(() => connection.currentStatus).thenReturn(offline);
      final service = build(stored: "gone", local: null);
      final left = <String?>[];
      service.leftGone.listen(left.add);

      await service.leaveGone();
      await pumpEventQueue();

      expect(left, [null]);
    });

    test("is forgotten when the account has no other computer", () async {
      when(() => connection.currentStatus).thenReturn(offline);
      await build(stored: "gone", local: null).leaveGone();

      verify(() => connection.retarget(bridgeId: null)).called(1);
    });
  });
}
