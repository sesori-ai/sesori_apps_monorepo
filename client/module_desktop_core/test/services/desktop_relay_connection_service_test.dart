import "package:mocktail/mocktail.dart";
import "package:rxdart/rxdart.dart";
import "package:sesori_dart_core/sesori_dart_core.dart";
import "package:sesori_desktop_core/sesori_desktop_core.dart";
import "package:sesori_shared/sesori_shared.dart";
import "package:test/test.dart";

import "../support/bridge_id_storage.dart";

class _MockAuthSession() extends Mock implements AuthSession;

class _MockConnectionService() extends Mock implements ConnectionService;

class _MockActiveBridgeLocality() extends Mock implements ActiveBridgeLocality;

class _MockRegisteredBridgesService() extends Mock implements RegisteredBridgesService;

class _MockRouteDispatcher() extends Mock implements RouteDispatcher;

class _MockProductAnalyticsService() extends Mock implements ProductAnalyticsService;

const AuthUser _user = AuthUser(
  id: "user-1",
  provider: AuthProvider.github,
  providerUserId: "gh-1",
  providerUsername: "alex",
  email: null,
);
const ServerConnectionConfig _config = ServerConnectionConfig(
  relayUrl: "relay.example.com",
  authToken: "test-token",
  bridgeId: null,
);

const String _thisComputer = "bridge-this";
const String _anotherComputer = "bridge-another";

ConnectionStatus _lost({required String? bridgeId, required ConnectionLostReason reason}) =>
    ConnectionStatus.connectionLost(
      config: _config.copyWith(bridgeId: bridgeId),
      reason: reason,
    );

void main() {
  setUpAll(() {
    registerFallbackValue(Duration.zero);
  });

  late _MockAuthSession authSession;
  late _MockConnectionService connectionService;
  late DesktopRelayConnectionService service;
  late BridgeStatusTracker statusTracker;

  setUp(() {
    authSession = _MockAuthSession();
    connectionService = _MockConnectionService();
    statusTracker = BridgeStatusTracker(bridgeIdStorage: MemoryBridgeIdStorage())
      ..handleRegistered(bridgeId: _thisComputer, accountId: "user-1");
    service = DesktopRelayConnectionService(
      authSession: authSession,
      connectionService: connectionService,
      statusTracker: statusTracker,
    );
    when(() => connectionService.connectWithFreshAuthToken()).thenAnswer((_) async => true);
  });

  test("connects for a fully authenticated destination", () async {
    when(() => authSession.currentState).thenReturn(const AuthState.authenticated(user: _user));

    await service.connectForAuthenticatedDestination();

    verify(() => connectionService.connectWithFreshAuthToken()).called(1);
    verifyNever(() => authSession.hasLocallyValidSession());
  });

  test("recovery starts a fresh connection when fully disconnected", () async {
    when(() => authSession.currentState).thenReturn(const AuthState.authenticated(user: _user));
    when(() => connectionService.currentStatus).thenReturn(const ConnectionStatus.disconnected());

    await service.recoverForAuthenticatedDestination();

    verify(() => connectionService.connectWithFreshAuthToken()).called(1);
    verifyNever(() => connectionService.reconnectAndAwaitOutcome(timeout: any(named: "timeout")));
  });

  test("recovery reconnects an existing relay configuration", () async {
    when(() => authSession.currentState).thenReturn(const AuthState.authenticated(user: _user));
    when(
      () => connectionService.currentStatus,
    ).thenReturn(const ConnectionStatus.bridgeOffline(config: _config));
    when(
      () => connectionService.reconnectAndAwaitOutcome(timeout: any(named: "timeout")),
    ).thenAnswer((_) async => true);

    await service.recoverForAuthenticatedDestination();

    verify(
      () => connectionService.reconnectAndAwaitOutcome(timeout: const Duration(seconds: 15)),
    ).called(1);
    verifyNever(() => connectionService.connectWithFreshAuthToken());
  });

  for (final (:name, :status, :reconnects) in [
    for (final reason in [ConnectionLostReason.secureConnectionRefused, ConnectionLostReason.computerNeedsUpdate]) ...[
      (
        name: "this computer (${reason.name})",
        status: _lost(bridgeId: _thisComputer, reason: reason),
        reconnects: true,
      ),
      (
        // The relay picked the computer, which can be another one.
        name: "a computer that isn't known (${reason.name})",
        status: _lost(bridgeId: null, reason: reason),
        reconnects: false,
      ),
      (
        name: "another computer (${reason.name})",
        status: _lost(bridgeId: _anotherComputer, reason: reason),
        reconnects: false,
      ),
    ],
    (
      name: "nothing, after a dropped connection",
      status: _lost(bridgeId: _thisComputer, reason: ConnectionLostReason.dropped),
      reconnects: false,
    ),
    (
      name: "nothing, while connected",
      status: ConnectionStatus.connected(
        config: _config.copyWith(bridgeId: _thisComputer),
        health: const HealthResponse(healthy: true, version: "1.0.0", filesystemAccessDegraded: false),
      ),
      reconnects: false,
    ),
  ]) {
    test("recovery ${reconnects ? "reconnects" : "does nothing"} after a refusal by $name", () async {
      var reconnectCalls = 0;
      when(() => authSession.currentState).thenReturn(const AuthState.authenticated(user: _user));
      when(() => connectionService.currentStatus).thenReturn(status);
      when(
        () => connectionService.reconnectAndAwaitOutcome(timeout: any(named: "timeout")),
      ).thenAnswer((_) async {
        reconnectCalls++;
      });

      await service.recoverFromRefusal();

      expect(reconnectCalls, reconnects ? 1 : 0);
    });
  }

  test("recovery from a refusal does nothing when the target changes during the sign-in check", () async {
    var status = _lost(bridgeId: _thisComputer, reason: ConnectionLostReason.secureConnectionRefused);
    when(() => authSession.currentState).thenReturn(const AuthState.initial());
    when(() => connectionService.currentStatus).thenAnswer((_) => status);
    when(() => authSession.hasLocallyValidSession()).thenAnswer((_) async {
      status = _lost(bridgeId: _anotherComputer, reason: ConnectionLostReason.secureConnectionRefused);
      return true;
    });
    when(
      () => connectionService.reconnectAndAwaitOutcome(timeout: any(named: "timeout")),
    ).thenAnswer((_) async {});

    await service.recoverFromRefusal();

    verify(() => authSession.hasLocallyValidSession()).called(1);
    verifyNever(() => connectionService.reconnectAndAwaitOutcome(timeout: any(named: "timeout")));
  });

  group("with the computer the app works on by default", () {
    late ConnectionStatus status;
    late List<String> followed;

    /// Starts the real owners of the default computer. The app has no stored
    /// target, and this computer knows [localBridgeId] from an earlier run.
    Future<void> startTargeting({required String? localBridgeId}) async {
      String? storedTarget;
      followed = [];
      status = const ConnectionStatus.disconnected();
      statusTracker = BridgeStatusTracker(bridgeIdStorage: MemoryBridgeIdStorage()..bridgeId = localBridgeId);
      await statusTracker.initialize();
      service = DesktopRelayConnectionService(
        authSession: authSession,
        connectionService: connectionService,
        statusTracker: statusTracker,
      );
      when(() => authSession.currentState).thenReturn(const AuthState.authenticated(user: _user));
      when(() => authSession.authStateStream).thenAnswer(
        (_) => BehaviorSubject.seeded(const AuthState.authenticated(user: _user)),
      );
      when(() => connectionService.currentStatus).thenAnswer((_) => status);
      when(() => connectionService.readTargetBridgeId()).thenAnswer((_) async => storedTarget);
      when(() => connectionService.retarget(bridgeId: any(named: "bridgeId"))).thenAnswer((call) async {
        switch (call.namedArguments[#bridgeId]) {
          case final String bridgeId:
            storedTarget = bridgeId;
            followed.add(bridgeId);
          case final other:
            fail("The app was moved to $other");
        }
      });
      when(
        () => connectionService.reconnectAndAwaitOutcome(timeout: any(named: "timeout")),
      ).thenAnswer((_) async {});
      final registeredBridges = _MockRegisteredBridgesService();
      when(() => registeredBridges.bridges).thenAnswer((_) => BehaviorSubject.seeded(const <BridgeSummary>[]));
      final selection = SelectedComputerService(
        connectionService: connectionService,
        activeBridgeLocality: _MockActiveBridgeLocality(),
        registeredBridgesService: registeredBridges,
        productAnalyticsService: _MockProductAnalyticsService(),
      );
      final orchestrator = DesktopComputerTargetOrchestrator(
        statusTracker: statusTracker,
        selectedComputerService: selection,
        computerSwitchDispatcher: ComputerSwitchDispatcher(
          selectedComputerService: selection,
          routeDispatcher: _MockRouteDispatcher(),
        ),
        authSession: authSession,
      );
      addTearDown(orchestrator.dispose);
      await orchestrator.start();
      // What the first connection takes as its target, before a computer refuses it.
      status = _lost(bridgeId: storedTarget, reason: ConnectionLostReason.computerNeedsUpdate);
    }

    test("a new computer without an id leaves an unknown computer's refusal alone, then follows its own id", () async {
      await startTargeting(localBridgeId: null);

      // Its bridge found no other one, but registering it failed.
      await service.recoverFromRefusal();
      verifyNever(() => connectionService.reconnectAndAwaitOutcome(timeout: any(named: "timeout")));
      expect(followed, isEmpty);

      statusTracker.handleRegistered(bridgeId: _thisComputer, accountId: "user-1");
      await pumpEventQueue();
      expect(followed, [_thisComputer]);
    });

    test("a computer that knows its id is the target before anything can refuse, so it reconnects", () async {
      await startTargeting(localBridgeId: _thisComputer);
      expect(followed, [_thisComputer]);
      expect(status.targetBridgeId, _thisComputer);

      // The bridge comes back with the same id, which nothing follows again.
      statusTracker.handleRegistered(bridgeId: _thisComputer, accountId: "user-1");
      await pumpEventQueue();
      expect(followed, [_thisComputer]);

      await service.recoverFromRefusal();
      verify(() => connectionService.reconnectAndAwaitOutcome(timeout: any(named: "timeout"))).called(1);
    });
  });

  test("connects for a token-only destination with locally valid tokens", () async {
    when(() => authSession.currentState).thenReturn(const AuthState.initial());
    when(() => authSession.hasLocallyValidSession()).thenAnswer((_) async => true);

    await service.connectForAuthenticatedDestination();

    verify(() => authSession.hasLocallyValidSession()).called(1);
    verify(() => connectionService.connectWithFreshAuthToken()).called(1);
  });

  test("does not connect for an initial state without locally valid tokens", () async {
    when(() => authSession.currentState).thenReturn(const AuthState.initial());
    when(() => authSession.hasLocallyValidSession()).thenAnswer((_) async => false);

    await service.connectForAuthenticatedDestination();

    verifyNever(() => connectionService.connectWithFreshAuthToken());
  });

  test("a failed provisional-session check stays disconnected", () async {
    when(() => authSession.currentState).thenReturn(const AuthState.initial());
    when(() => authSession.hasLocallyValidSession()).thenThrow(StateError("storage unavailable"));

    await service.connectForAuthenticatedDestination();

    verifyNever(() => connectionService.connectWithFreshAuthToken());
  });

  test("does not connect after the auth session becomes unauthenticated", () async {
    when(() => authSession.hasLocallyValidSession()).thenAnswer((_) async => true);
    var stateReads = 0;
    when(() => authSession.currentState).thenAnswer((_) {
      stateReads++;
      return stateReads == 1 ? const AuthState.initial() : const AuthState.unauthenticated();
    });

    await service.connectForAuthenticatedDestination();

    verifyNever(() => connectionService.connectWithFreshAuthToken());
  });
}
