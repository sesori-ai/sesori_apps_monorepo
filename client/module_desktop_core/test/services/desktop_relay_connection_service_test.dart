import "package:mocktail/mocktail.dart";
import "package:sesori_dart_core/sesori_dart_core.dart";
import "package:sesori_desktop_core/sesori_desktop_core.dart";
import "package:sesori_shared/sesori_shared.dart";
import "package:test/test.dart";

import "../support/bridge_id_storage.dart";

class _MockAuthSession() extends Mock implements AuthSession;

class _MockConnectionService() extends Mock implements ConnectionService;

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
        name: "a computer the relay had yet to name (${reason.name})",
        status: _lost(bridgeId: null, reason: reason),
        reconnects: true,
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
