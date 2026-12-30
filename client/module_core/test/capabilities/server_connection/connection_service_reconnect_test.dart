import "dart:async";
import "dart:convert";

import "package:cryptography/cryptography.dart";
import "package:mocktail/mocktail.dart";
import "package:rxdart/rxdart.dart";
import "package:sesori_auth/sesori_auth.dart";
import "package:sesori_dart_core/src/capabilities/relay/bridge_key_lookup.dart";
import "package:sesori_dart_core/src/capabilities/relay/relay_client.dart";
import "package:sesori_dart_core/src/capabilities/relay/relay_config.dart";
import "package:sesori_dart_core/src/capabilities/relay/relay_device_signer.dart";
import "package:sesori_dart_core/src/capabilities/relay/room_key_record_storage.dart";
import "package:sesori_dart_core/src/capabilities/server_connection/connection_service.dart";
import "package:sesori_dart_core/src/capabilities/server_connection/models/connection_status.dart";
import "package:sesori_dart_core/src/capabilities/server_connection/server_connection_config.dart";
import "package:sesori_dart_core/src/platform/lifecycle_source.dart";
import "package:sesori_shared/sesori_shared.dart";
import "package:test/test.dart";

import "../../helpers/fake_relay_bridge.dart";
import "../../helpers/test_helpers.dart";

class MockRelayCryptoService() extends Mock implements RelayCryptoService;

class MockAuthTokenProvider() extends Mock implements AuthTokenProvider;

class MockLifecycleSource() extends Mock implements LifecycleSource;

class MockRelayClient() extends Mock implements RelayClient;

class _MockDeviceSigner() extends Mock implements RelayDeviceSigner;

class _TestRelayClientFactory(
  final RelayClient Function({
    required String relayUrl,
    required RelayCryptoService cryptoService,
    required RoomKeyRecordStorage roomKeyStorage,
    required String? authToken,
  })
  _factory,
) extends RelayClientFactory {
  int callCount = 0;

  @override
  RelayClient call({
    required String relayUrl,
    required RelayCryptoService cryptoService,
    required RoomKeyRecordStorage roomKeyStorage,
    required RelayDeviceSigner deviceSigner,
    required BridgeKeyLookup bridgeKeyLookup,
    required String? authToken,
    required String? bridgeId,
  }) {
    callCount++;
    return _factory(
      relayUrl: relayUrl,
      cryptoService: cryptoService,
      roomKeyStorage: roomKeyStorage,
      authToken: authToken,
    );
  }
}

class _TestClockProvider(final DateTime Function() _now) extends ClockProvider {
  @override
  DateTime call() => _now();
}

void main() {
  setUpAll(() {
    registerFallbackValue(const Duration(minutes: 1));
    registerFallbackValue(SimplePublicKey(const [], type: KeyPairType.x25519));
    registerFallbackValue(
      const RelayRequest(
        id: "fallback-request-id",
        method: "GET",
        path: "/health",
        headers: {},
        body: null,
      ),
    );
  });

  group("ConnectionService reconnect guards", () {
    late MockRelayCryptoService cryptoService;
    late MockRoomKeyRecordStorage roomKeyStorage;
    late MockAuthTokenProvider authTokenProvider;
    late MockAuthSession authSession;
    late MockLifecycleSource lifecycleSource;
    late MockFailureReporter failureReporter;
    late BehaviorSubject<LifecycleState> lifecycleController;
    late BehaviorSubject<AuthState> authStateController;

    // The config connectWithFreshAuthToken builds from the stubbed token.
    const config = ServerConnectionConfig(
      relayUrl: relayUrl,
      authToken: "fresh-token",
      bridgeId: null,
    );

    const health = HealthResponse(healthy: true, version: "0.1.200", filesystemAccessDegraded: false);

    setUp(() {
      cryptoService = MockRelayCryptoService();
      roomKeyStorage = MockRoomKeyRecordStorage();
      authTokenProvider = MockAuthTokenProvider();
      authSession = MockAuthSession();
      lifecycleSource = MockLifecycleSource();
      failureReporter = MockFailureReporter();

      lifecycleController = BehaviorSubject<LifecycleState>.seeded(LifecycleState.resumed);
      authStateController = BehaviorSubject<AuthState>.seeded(const AuthState.initial());

      when(() => lifecycleSource.lifecycleStateStream).thenAnswer((_) => lifecycleController.stream);
      when(() => authSession.authStateStream).thenAnswer((_) => authStateController.stream);
      when(() => authSession.currentState).thenReturn(const AuthState.initial());
      when(
        () => authTokenProvider.getFreshAccessToken(minTtl: any(named: "minTtl")),
      ).thenAnswer((_) async => "fresh-token");
      when(roomKeyStorage.clear).thenAnswer((_) async {});
    });

    tearDown(() async {
      await lifecycleController.close();
      await authStateController.close();
    });

    test("reconnectAndAwaitOutcome returns immediately when connected", () async {
      final service = ConnectionService(
        cryptoService,
        roomKeyStorage,
        MockRelayDeviceSigner(),
        MockBridgeKeyLookup(),
        FakeTargetBridgeStorage(),
        authTokenProvider,
        authSession,
        lifecycleSource,
        failureReporter,
      );
      addTearDown(service.dispose);
      service.emitStatusForTesting(
        const ConnectionStatus.connected(
          config: config,
          health: health,
        ),
      );

      await service.reconnectAndAwaitOutcome(timeout: const Duration(milliseconds: 10));

      expect(service.currentStatus, isA<ConnectionConnected>());
    });

    test("reconnectAndAwaitOutcome waits for first resolved status", () async {
      final service = ConnectionService(
        cryptoService,
        roomKeyStorage,
        MockRelayDeviceSigner(),
        MockBridgeKeyLookup(),
        FakeTargetBridgeStorage(),
        authTokenProvider,
        authSession,
        lifecycleSource,
        failureReporter,
      );
      addTearDown(service.dispose);
      service.emitStatusForTesting(const ConnectionStatus.reconnecting(config: config));

      final waiting = service.reconnectAndAwaitOutcome(timeout: const Duration(seconds: 1));
      await Future<void>.delayed(Duration.zero);
      service.emitStatusForTesting(const ConnectionStatus.connectionLost(config: config));

      await waiting;
    });

    test("reconnectAndAwaitOutcome absorbs timeout", () async {
      final service = ConnectionService(
        cryptoService,
        roomKeyStorage,
        MockRelayDeviceSigner(),
        MockBridgeKeyLookup(),
        FakeTargetBridgeStorage(),
        authTokenProvider,
        authSession,
        lifecycleSource,
        failureReporter,
      );
      addTearDown(service.dispose);
      service.emitStatusForTesting(const ConnectionStatus.reconnecting(config: config));

      await service.reconnectAndAwaitOutcome(timeout: const Duration(milliseconds: 1));

      expect(service.currentStatus, isA<ConnectionReconnecting>());
    });

    test("disconnect during token refresh prevents reconnect", () async {
      final tokenCompleter = Completer<String?>();
      when(
        () => authTokenProvider.getFreshAccessToken(minTtl: any(named: "minTtl")),
      ).thenAnswer((_) => tokenCompleter.future);

      final relayClient = MockRelayClient();
      final factory = _TestRelayClientFactory(
        ({
          required String relayUrl,
          required RelayCryptoService cryptoService,
          required RoomKeyRecordStorage roomKeyStorage,
          required String? authToken,
        }) => relayClient,
      );
      final service = ConnectionService(
        cryptoService,
        roomKeyStorage,
        MockRelayDeviceSigner(),
        MockBridgeKeyLookup(),
        FakeTargetBridgeStorage(),
        authTokenProvider,
        authSession,
        lifecycleSource,
        failureReporter,
        relayClientFactory: factory,
      );
      addTearDown(service.dispose);

      service.emitStatusForTesting(const ConnectionStatus.connectionLost(config: config));
      service.reconnect();

      await pumpEventQueue();
      verify(() => authTokenProvider.getFreshAccessToken(minTtl: any(named: "minTtl"))).called(1);
      service.disconnect();
      tokenCompleter.complete("fresh-token");
      await pumpEventQueue();

      expect(factory.callCount, 0);
      expect(service.currentStatus, isA<ConnectionDisconnected>());
    });

    test("backgrounding during token refresh prevents reconnect", () async {
      final tokenCompleter = Completer<String?>();
      when(
        () => authTokenProvider.getFreshAccessToken(minTtl: any(named: "minTtl")),
      ).thenAnswer((_) => tokenCompleter.future);

      final relayClient = MockRelayClient();
      final factory = _TestRelayClientFactory(
        ({
          required String relayUrl,
          required RelayCryptoService cryptoService,
          required RoomKeyRecordStorage roomKeyStorage,
          required String? authToken,
        }) => relayClient,
      );
      final service = ConnectionService(
        cryptoService,
        roomKeyStorage,
        MockRelayDeviceSigner(),
        MockBridgeKeyLookup(),
        FakeTargetBridgeStorage(),
        authTokenProvider,
        authSession,
        lifecycleSource,
        failureReporter,
        relayClientFactory: factory,
      );
      addTearDown(service.dispose);

      service.emitStatusForTesting(const ConnectionStatus.connectionLost(config: config));
      service.reconnect();

      await pumpEventQueue();
      verify(() => authTokenProvider.getFreshAccessToken(minTtl: any(named: "minTtl"))).called(1);

      lifecycleController.add(LifecycleState.paused);
      await Future<void>.delayed(Duration.zero);
      tokenCompleter.complete("fresh-token");

      await pumpEventQueue();

      expect(service.currentStatus, const ConnectionStatus.connectionLost(config: config));
      expect(factory.callCount, 0);
    });

    test("SSE setup failure disconnects relay and reports the connect as failed", () async {
      final relayClient = MockRelayClient();

      when(relayClient.connect).thenAnswer((_) async {});
      when(() => relayClient.didResume).thenReturn(false);
      when(
        () => relayClient.sendRequest(
          request: any(named: "request"),
          timeout: any(named: "timeout"),
        ),
      ).thenAnswer(
        (_) async => RelayResponse(
          id: "1",
          status: 200,
          body: jsonEncode(health.toJson()),
          headers: const {},
        ),
      );
      when(() => relayClient.subscribeSse(any())).thenThrow(StateError("SSE subscribe failed"));
      when(() => relayClient.isConnected).thenReturn(true);
      when(() => relayClient.connectionState).thenReturn(RelayClientConnectionState.connected);
      when(relayClient.disconnect).thenAnswer((_) async {});
      when(() => relayClient.bridgeStatus).thenAnswer((_) => const Stream<BridgeStatus>.empty());
      when(() => relayClient.bridgePresence).thenAnswer((_) => const Stream<BridgePresenceMessage>.empty());

      final factory = _TestRelayClientFactory(
        ({
          required String relayUrl,
          required RelayCryptoService cryptoService,
          required RoomKeyRecordStorage roomKeyStorage,
          required String? authToken,
        }) => relayClient,
      );
      final service = ConnectionService(
        cryptoService,
        roomKeyStorage,
        MockRelayDeviceSigner(),
        MockBridgeKeyLookup(),
        FakeTargetBridgeStorage(),
        authTokenProvider,
        authSession,
        lifecycleSource,
        failureReporter,
        relayClientFactory: factory,
      );
      addTearDown(service.dispose);

      expect(await service.connectWithFreshAuthToken(), isFalse);
      expect(service.relayClient, isNull);
      expect(service.currentStatus, isNot(isA<ConnectionConnected>()));
      verify(relayClient.disconnect).called(greaterThanOrEqualTo(1));
    });

    test("a resume right after a cold launch fetches the health it has not seen yet", () async {
      final sseController = StreamController<RelaySseEvent>.broadcast();
      addTearDown(sseController.close);

      final relayClient = MockRelayClient();
      when(relayClient.connect).thenAnswer((_) async {});
      when(() => relayClient.isConnected).thenReturn(true);
      when(() => relayClient.connectionState).thenReturn(RelayClientConnectionState.connected);
      when(() => relayClient.didResume).thenReturn(true);
      when(() => relayClient.subscribeSse(any())).thenAnswer((_) => sseController.stream);
      when(() => relayClient.bridgeStatus).thenAnswer((_) => const Stream<BridgeStatus>.empty());
      when(() => relayClient.bridgePresence).thenAnswer((_) => const Stream<BridgePresenceMessage>.empty());
      when(relayClient.disconnect).thenAnswer((_) async {});
      const desktopHealth = HealthResponse(
        healthy: true,
        version: "1.9.1",
        filesystemAccessDegraded: false,
        bridgeKind: BridgeKind.desktop,
      );
      when(
        () => relayClient.sendRequest(
          request: any(named: "request"),
          timeout: any(named: "timeout"),
        ),
      ).thenAnswer(
        (_) async => RelayResponse(id: "h", status: 200, body: jsonEncode(desktopHealth.toJson()), headers: const {}),
      );

      final factory = _TestRelayClientFactory(
        ({
          required String relayUrl,
          required RelayCryptoService cryptoService,
          required RoomKeyRecordStorage roomKeyStorage,
          required String? authToken,
        }) => relayClient,
      );
      final service = ConnectionService(
        cryptoService,
        roomKeyStorage,
        MockRelayDeviceSigner(),
        MockBridgeKeyLookup(),
        FakeTargetBridgeStorage(),
        authTokenProvider,
        authSession,
        lifecycleSource,
        failureReporter,
        relayClientFactory: factory,
      );
      addTearDown(service.dispose);

      await service.connectWithFreshAuthToken();

      verify(
        () => relayClient.sendRequest(
          request: any(named: "request"),
          timeout: any(named: "timeout"),
        ),
      ).called(1);
      final status = service.currentStatus;
      expect(status, isA<ConnectionConnected>());
      expect((status as ConnectionConnected).health.bridgeKind, BridgeKind.desktop);
    });

    test("resumed reconnect preserves degraded filesystem-access health from the prior fresh connect", () async {
      final sseController = StreamController<RelaySseEvent>.broadcast();
      addTearDown(sseController.close);

      const degradedHealth = HealthResponse(healthy: true, version: "1.0.0", filesystemAccessDegraded: true);

      final initialClient = MockRelayClient();
      final resumedClient = MockRelayClient();
      final clients = <MockRelayClient>[initialClient, resumedClient];
      for (final client in clients) {
        when(() => client.isConnected).thenReturn(true);
        when(() => client.connectionState).thenReturn(RelayClientConnectionState.connected);
        when(() => client.subscribeSse(any())).thenAnswer((_) => sseController.stream);
        when(() => client.bridgeStatus).thenAnswer((_) => const Stream<BridgeStatus>.empty());
        when(() => client.bridgePresence).thenAnswer((_) => const Stream<BridgePresenceMessage>.empty());
        when(client.connect).thenAnswer((_) async {});
        when(client.disconnect).thenAnswer((_) async {});
      }
      // Fresh connect reports degraded access; resumed reconnect skips /health.
      when(() => initialClient.didResume).thenReturn(false);
      when(
        () => initialClient.sendRequest(
          request: any(named: "request"),
          timeout: any(named: "timeout"),
        ),
      ).thenAnswer(
        (_) async => RelayResponse(id: "h", status: 200, body: jsonEncode(degradedHealth.toJson()), headers: const {}),
      );
      when(() => resumedClient.didResume).thenReturn(true);

      var nextClient = 0;
      final factory = _TestRelayClientFactory(
        ({
          required String relayUrl,
          required RelayCryptoService cryptoService,
          required RoomKeyRecordStorage roomKeyStorage,
          required String? authToken,
        }) => clients[nextClient++],
      );
      var now = DateTime(2025, 1, 1, 12, 0, 0);
      final service = ConnectionService(
        cryptoService,
        roomKeyStorage,
        MockRelayDeviceSigner(),
        MockBridgeKeyLookup(),
        FakeTargetBridgeStorage(),
        authTokenProvider,
        authSession,
        lifecycleSource,
        failureReporter,
        clock: _TestClockProvider(() => now),
        relayClientFactory: factory,
      );
      addTearDown(service.dispose);

      await service.connectWithFreshAuthToken();
      final initialStatus = service.currentStatus;
      expect(initialStatus, isA<ConnectionConnected>());
      expect((initialStatus as ConnectionConnected).health.filesystemAccessDegraded, isTrue);

      // Drive a resumed reconnect via a foreground pause/resume.
      lifecycleController.add(LifecycleState.paused);
      await Future<void>.delayed(Duration.zero);
      now = now.add(const Duration(seconds: 30));
      lifecycleController.add(LifecycleState.resumed);
      await pumpEventQueue();

      // The resumed reconnect never re-fetches /health ...
      verifyNever(
        () => resumedClient.sendRequest(
          request: any(named: "request"),
          timeout: any(named: "timeout"),
        ),
      );
      final resumedStatus = service.currentStatus;
      expect(resumedStatus, isA<ConnectionConnected>());
      // ... yet the degraded-access warning is preserved.
      expect((resumedStatus as ConnectionConnected).health.filesystemAccessDegraded, isTrue);
    });

    test(
      "the last reported health survives an offline park and its resumed reconnect, and clears on disconnect",
      () async {
        final sseController = StreamController<RelaySseEvent>.broadcast();
        addTearDown(sseController.close);
        final bridgeStatuses = StreamController<BridgeStatus>.broadcast();
        addTearDown(bridgeStatuses.close);

        const desktopHealth = HealthResponse(
          healthy: true,
          version: "1.9.1",
          filesystemAccessDegraded: false,
          bridgeKind: BridgeKind.desktop,
        );

        final initialClient = MockRelayClient();
        final resumedClient = MockRelayClient();
        final clients = <MockRelayClient>[initialClient, resumedClient];
        for (final client in clients) {
          when(() => client.isConnected).thenReturn(true);
          when(() => client.connectionState).thenReturn(RelayClientConnectionState.connected);
          when(() => client.subscribeSse(any())).thenAnswer((_) => sseController.stream);
          when(() => client.bridgeStatus).thenAnswer((_) => bridgeStatuses.stream);
          when(() => client.bridgePresence).thenAnswer((_) => const Stream<BridgePresenceMessage>.empty());
          when(client.connect).thenAnswer((_) async {});
          when(client.disconnect).thenAnswer((_) async {});
        }
        when(() => initialClient.didResume).thenReturn(false);
        when(
          () => initialClient.sendRequest(
            request: any(named: "request"),
            timeout: any(named: "timeout"),
          ),
        ).thenAnswer(
          (_) async => RelayResponse(id: "h", status: 200, body: jsonEncode(desktopHealth.toJson()), headers: const {}),
        );
        when(() => resumedClient.didResume).thenReturn(true);

        var nextClient = 0;
        final factory = _TestRelayClientFactory(
          ({
            required String relayUrl,
            required RelayCryptoService cryptoService,
            required RoomKeyRecordStorage roomKeyStorage,
            required String? authToken,
          }) => clients[nextClient++],
        );
        final service = ConnectionService(
          cryptoService,
          roomKeyStorage,
          MockRelayDeviceSigner(),
          MockBridgeKeyLookup(),
          FakeTargetBridgeStorage(),
          authTokenProvider,
          authSession,
          lifecycleSource,
          failureReporter,
          relayClientFactory: factory,
        );
        addTearDown(service.dispose);

        expect(service.lastHealth.value, isNull);
        await service.connectWithFreshAuthToken();
        expect(service.lastHealth.value?.bridgeKind, BridgeKind.desktop);

        bridgeStatuses.add(BridgeStatus.offline);
        await pumpEventQueue();
        expect(service.currentStatus, isA<ConnectionBridgeOffline>());
        expect(service.lastHealth.value?.bridgeKind, BridgeKind.desktop);

        bridgeStatuses.add(BridgeStatus.online);
        await pumpEventQueue();

        // The bridge coming back drove one resumed reconnect onto the second client.
        expect(nextClient, 2);
        expect(service.currentStatus, isA<ConnectionConnected>());
        expect(service.lastHealth.value?.bridgeKind, BridgeKind.desktop);

        service.disconnect();
        expect(service.lastHealth.value, isNull);
      },
    );

    test("fresh reconnect with an unparseable health body fails instead of using stale health", () async {
      final sseController = StreamController<RelaySseEvent>.broadcast();
      addTearDown(sseController.close);

      const degradedHealth = HealthResponse(healthy: true, version: "1.0.0", filesystemAccessDegraded: true);

      final degradedClient = MockRelayClient();
      final freshClient = MockRelayClient();
      final clients = <MockRelayClient>[degradedClient, freshClient];
      for (final client in clients) {
        when(() => client.isConnected).thenReturn(true);
        when(() => client.connectionState).thenReturn(RelayClientConnectionState.connected);
        when(() => client.subscribeSse(any())).thenAnswer((_) => sseController.stream);
        when(() => client.bridgeStatus).thenAnswer((_) => const Stream<BridgeStatus>.empty());
        when(() => client.bridgePresence).thenAnswer((_) => const Stream<BridgePresenceMessage>.empty());
        when(client.connect).thenAnswer((_) async {});
        when(client.disconnect).thenAnswer((_) async {});
        // Both are fresh-DH connects (no resume), so each re-probes /health.
        when(() => client.didResume).thenReturn(false);
      }
      // First bridge reports degraded access; the second returns a malformed
      // health body.
      when(
        () => degradedClient.sendRequest(
          request: any(named: "request"),
          timeout: any(named: "timeout"),
        ),
      ).thenAnswer(
        (_) async => RelayResponse(id: "h", status: 200, body: jsonEncode(degradedHealth.toJson()), headers: const {}),
      );
      when(
        () => freshClient.sendRequest(
          request: any(named: "request"),
          timeout: any(named: "timeout"),
        ),
      ).thenAnswer(
        (_) async => const RelayResponse(id: "h", status: 200, body: "{}", headers: {}),
      );

      var nextClient = 0;
      final factory = _TestRelayClientFactory(
        ({
          required String relayUrl,
          required RelayCryptoService cryptoService,
          required RoomKeyRecordStorage roomKeyStorage,
          required String? authToken,
        }) => clients[nextClient++],
      );
      var now = DateTime(2025, 1, 1, 12, 0, 0);
      final service = ConnectionService(
        cryptoService,
        roomKeyStorage,
        MockRelayDeviceSigner(),
        MockBridgeKeyLookup(),
        FakeTargetBridgeStorage(),
        authTokenProvider,
        authSession,
        lifecycleSource,
        failureReporter,
        clock: _TestClockProvider(() => now),
        relayClientFactory: factory,
      );
      addTearDown(service.dispose);

      await service.connectWithFreshAuthToken();
      expect((service.currentStatus as ConnectionConnected).health.filesystemAccessDegraded, isTrue);

      // A fresh reconnect to a different bridge re-probes /health and rejects
      // its malformed response instead of reusing cached health.
      lifecycleController.add(LifecycleState.paused);
      await Future<void>.delayed(Duration.zero);
      now = now.add(const Duration(seconds: 30));
      lifecycleController.add(LifecycleState.resumed);
      await pumpEventQueue();

      expect(service.currentStatus, isNot(isA<ConnectionConnected>()));
    });

    test("fresh-DH connect still sends GET /health", () async {
      final sseController = StreamController<RelaySseEvent>.broadcast();
      addTearDown(sseController.close);

      final relayClient = MockRelayClient();
      when(relayClient.connect).thenAnswer((_) async {});
      when(() => relayClient.isConnected).thenReturn(true);
      when(() => relayClient.connectionState).thenReturn(RelayClientConnectionState.connected);
      when(() => relayClient.didResume).thenReturn(false);
      when(
        () => relayClient.sendRequest(
          request: any(named: "request"),
          timeout: any(named: "timeout"),
        ),
      ).thenAnswer(
        (_) async => RelayResponse(id: "h", status: 200, body: jsonEncode(health.toJson()), headers: const {}),
      );
      when(() => relayClient.subscribeSse(any())).thenAnswer((_) => sseController.stream);
      when(() => relayClient.bridgeStatus).thenAnswer((_) => const Stream<BridgeStatus>.empty());
      when(() => relayClient.bridgePresence).thenAnswer((_) => const Stream<BridgePresenceMessage>.empty());
      when(relayClient.disconnect).thenAnswer((_) async {});

      final factory = _TestRelayClientFactory(
        ({
          required String relayUrl,
          required RelayCryptoService cryptoService,
          required RoomKeyRecordStorage roomKeyStorage,
          required String? authToken,
        }) => relayClient,
      );
      final service = ConnectionService(
        cryptoService,
        roomKeyStorage,
        MockRelayDeviceSigner(),
        MockBridgeKeyLookup(),
        FakeTargetBridgeStorage(),
        authTokenProvider,
        authSession,
        lifecycleSource,
        failureReporter,
        relayClientFactory: factory,
      );
      addTearDown(service.dispose);

      await service.connectWithFreshAuthToken();

      verify(
        () => relayClient.sendRequest(
          request: any(named: "request"),
          timeout: any(named: "timeout"),
        ),
      ).called(1);
      expect(service.currentStatus, isA<ConnectionConnected>());
    });

    test(
      "foreground resume attempts the first reconnect immediately, without the backoff delay",
      () async {
        // Keep the SSE stream open so the reconnected client stays Connected — an
        // already-closed stream would immediately re-trigger a drop.
        final sseController = StreamController<RelaySseEvent>.broadcast();
        addTearDown(sseController.close);

        final relayClient = MockRelayClient();
        when(relayClient.connect).thenAnswer((_) async {});
        when(() => relayClient.didResume).thenReturn(false);
        when(() => relayClient.isConnected).thenReturn(true);
        when(() => relayClient.connectionState).thenReturn(RelayClientConnectionState.connected);
        when(
          () => relayClient.sendRequest(
            request: any(named: "request"),
            timeout: any(named: "timeout"),
          ),
        ).thenAnswer(
          (_) async => RelayResponse(id: "h", status: 200, body: jsonEncode(health.toJson()), headers: const {}),
        );
        when(() => relayClient.subscribeSse(any())).thenAnswer((_) => sseController.stream);
        when(() => relayClient.bridgeStatus).thenAnswer((_) => const Stream<BridgeStatus>.empty());
        when(() => relayClient.bridgePresence).thenAnswer((_) => const Stream<BridgePresenceMessage>.empty());
        when(relayClient.disconnect).thenAnswer((_) async {});

        var now = DateTime(2025, 1, 1, 12, 0, 0);
        final factory = _TestRelayClientFactory(
          ({
            required String relayUrl,
            required RelayCryptoService cryptoService,
            required RoomKeyRecordStorage roomKeyStorage,
            required String? authToken,
          }) => relayClient,
        );
        final service = ConnectionService(
          cryptoService,
          roomKeyStorage,
          MockRelayDeviceSigner(),
          MockBridgeKeyLookup(),
          FakeTargetBridgeStorage(),
          authTokenProvider,
          authSession,
          lifecycleSource,
          failureReporter,
          clock: _TestClockProvider(() => now),
          relayClientFactory: factory,
        );
        addTearDown(service.dispose);

        // Establish the initial connection (1st factory call).
        await service.connectWithFreshAuthToken();
        expect(factory.callCount, 1);
        expect(service.currentStatus, isA<ConnectionConnected>());

        // Background, then resume past the relay-drop threshold so the still-
        // "connected" socket is treated as stale and a reconnect is triggered.
        lifecycleController.add(LifecycleState.paused);
        await Future<void>.delayed(Duration.zero);
        now = now.add(const Duration(seconds: 30));
        lifecycleController.add(LifecycleState.resumed);

        // pumpEventQueue fires no timers: if the first attempt were still gated
        // on the 1s backoff timer, the factory would not have been called yet.
        await pumpEventQueue();

        expect(factory.callCount, 2);
        expect(service.currentStatus, isA<ConnectionConnected>());
      },
    );

    test("transient failures retry automatically and manual reconnect bypasses accumulated backoff", () async {
      final sseController = StreamController<RelaySseEvent>.broadcast();
      addTearDown(sseController.close);

      final firstFailure = Completer<void>();
      final secondFailure = Completer<void>();
      final firstFailedClient = MockRelayClient();
      final secondFailedClient = MockRelayClient();
      final connectedClient = MockRelayClient();

      when(firstFailedClient.connect).thenAnswer((_) async => throw StateError("first transient failure"));
      when(() => firstFailedClient.lastCloseCode).thenReturn(null);
      when(firstFailedClient.disconnect).thenAnswer((_) async {
        if (!firstFailure.isCompleted) firstFailure.complete();
      });
      when(secondFailedClient.connect).thenAnswer((_) async => throw StateError("second transient failure"));
      when(() => secondFailedClient.lastCloseCode).thenReturn(null);
      when(secondFailedClient.disconnect).thenAnswer((_) async {
        if (!secondFailure.isCompleted) secondFailure.complete();
      });

      when(connectedClient.connect).thenAnswer((_) async {});
      when(() => connectedClient.didResume).thenReturn(false);
      when(() => connectedClient.isConnected).thenReturn(true);
      when(() => connectedClient.connectionState).thenReturn(RelayClientConnectionState.connected);
      when(
        () => connectedClient.sendRequest(
          request: any(named: "request"),
          timeout: any(named: "timeout"),
        ),
      ).thenAnswer(
        (_) async => RelayResponse(id: "h", status: 200, body: jsonEncode(health.toJson()), headers: const {}),
      );
      when(() => connectedClient.subscribeSse(any())).thenAnswer((_) => sseController.stream);
      when(() => connectedClient.bridgeStatus).thenAnswer((_) => const Stream<BridgeStatus>.empty());
      when(() => connectedClient.bridgePresence).thenAnswer((_) => const Stream<BridgePresenceMessage>.empty());
      when(connectedClient.disconnect).thenAnswer((_) async {});

      final clients = <MockRelayClient>[firstFailedClient, secondFailedClient, connectedClient];
      var nextClient = 0;
      final factory = _TestRelayClientFactory(
        ({
          required String relayUrl,
          required RelayCryptoService cryptoService,
          required RoomKeyRecordStorage roomKeyStorage,
          required String? authToken,
        }) => clients[nextClient++],
      );
      final service = ConnectionService(
        cryptoService,
        roomKeyStorage,
        MockRelayDeviceSigner(),
        MockBridgeKeyLookup(),
        FakeTargetBridgeStorage(),
        authTokenProvider,
        authSession,
        lifecycleSource,
        failureReporter,
        relayClientFactory: factory,
      );
      addTearDown(service.dispose);

      service.emitStatusForTesting(const ConnectionStatus.connectionLost(config: config));
      final connected = service.status.firstWhere((status) => status is ConnectionConnected);

      // A manual reconnect starts immediately. Its transient failure must retain
      // the reconnecting state and schedule another attempt without user input.
      service.reconnect();
      await firstFailure.future.timeout(const Duration(seconds: 1));
      await Future<void>.delayed(Duration.zero);

      expect(factory.callCount, 1);
      expect(service.currentStatus, isA<ConnectionReconnecting>());

      await secondFailure.future.timeout(const Duration(seconds: 4));
      await Future<void>.delayed(Duration.zero);

      expect(factory.callCount, 2);
      expect(service.currentStatus, isA<ConnectionReconnecting>());

      // The second failure has accumulated a multi-second automatic backoff.
      // Manual Retry must cancel it and open the next connection immediately.
      service.reconnect();
      await connected.timeout(const Duration(seconds: 1));

      expect(factory.callCount, 3);
      expect(service.currentStatus, isA<ConnectionConnected>());
    });

    test("terminal close code stops automatic reconnects", () async {
      final relayClient = MockRelayClient();
      when(relayClient.connect).thenAnswer((_) async => throw StateError("account full"));
      when(() => relayClient.lastCloseCode).thenReturn(RelayCloseCodes.accountFull);
      when(relayClient.disconnect).thenAnswer((_) async {});

      final factory = _TestRelayClientFactory(
        ({
          required String relayUrl,
          required RelayCryptoService cryptoService,
          required RoomKeyRecordStorage roomKeyStorage,
          required String? authToken,
        }) => relayClient,
      );
      final service = ConnectionService(
        cryptoService,
        roomKeyStorage,
        MockRelayDeviceSigner(),
        MockBridgeKeyLookup(),
        FakeTargetBridgeStorage(),
        authTokenProvider,
        authSession,
        lifecycleSource,
        failureReporter,
        relayClientFactory: factory,
      );
      addTearDown(service.dispose);

      service.emitStatusForTesting(const ConnectionStatus.connectionLost(config: config));
      final stopped = service.status.skip(1).firstWhere((status) => status is ConnectionLost);

      service.reconnect();
      await stopped.timeout(const Duration(seconds: 1));

      expect(factory.callCount, 1);
      expect(service.currentStatus, isA<ConnectionLost>());
    });

    test("a refused handshake stops with its reason, and returning to the app does not retry it", () async {
      final relayClient = MockRelayClient();
      when(relayClient.connect).thenAnswer(
        (_) async => throw const RelayHandshakeRefusedException(
          refusal: RelayHandshakeRefusal.computerNeedsUpdate,
          message: "unsigned ready",
          innerError: null,
        ),
      );
      when(() => relayClient.lastCloseCode).thenReturn(null);
      when(relayClient.disconnect).thenAnswer((_) async {});
      final factory = _TestRelayClientFactory(
        ({
          required String relayUrl,
          required RelayCryptoService cryptoService,
          required RoomKeyRecordStorage roomKeyStorage,
          required String? authToken,
        }) => relayClient,
      );
      final service = ConnectionService(
        cryptoService,
        roomKeyStorage,
        MockRelayDeviceSigner(),
        MockBridgeKeyLookup(),
        FakeTargetBridgeStorage(),
        authTokenProvider,
        authSession,
        lifecycleSource,
        failureReporter,
        relayClientFactory: factory,
      );
      addTearDown(service.dispose);

      expect(await service.connectWithFreshAuthToken(), isFalse);
      expect(
        service.currentStatus,
        const ConnectionStatus.connectionLost(config: config, reason: ConnectionLostReason.computerNeedsUpdate),
      );

      lifecycleController.add(LifecycleState.paused);
      lifecycleController.add(LifecycleState.resumed);
      await Future<void>.delayed(const Duration(milliseconds: 50));

      expect(factory.callCount, 1);
      expect(
        service.currentStatus,
        const ConnectionStatus.connectionLost(config: config, reason: ConnectionLostReason.computerNeedsUpdate),
      );
    });

    ({MockRelayClient relayClient, Completer<void> gate, _TestRelayClientFactory factory, ConnectionService service})
    gatedRefusal() {
      final relayClient = MockRelayClient();
      final gate = Completer<void>();
      when(relayClient.connect).thenAnswer((_) async {
        await gate.future;
        throw const RelayHandshakeRefusedException(
          refusal: RelayHandshakeRefusal.computerNeedsUpdate,
          message: "unsigned ready",
          innerError: null,
        );
      });
      when(() => relayClient.lastCloseCode).thenReturn(null);
      when(relayClient.disconnect).thenAnswer((_) async {});
      final factory = _TestRelayClientFactory(
        ({
          required String relayUrl,
          required RelayCryptoService cryptoService,
          required RoomKeyRecordStorage roomKeyStorage,
          required String? authToken,
        }) => relayClient,
      );
      final service = ConnectionService(
        cryptoService,
        roomKeyStorage,
        MockRelayDeviceSigner(),
        MockBridgeKeyLookup(),
        FakeTargetBridgeStorage(),
        authTokenProvider,
        authSession,
        lifecycleSource,
        failureReporter,
        relayClientFactory: factory,
      );
      addTearDown(service.dispose);
      return (relayClient: relayClient, gate: gate, factory: factory, service: service);
    }

    test("a first-connect refusal that finishes after sign-out keeps the signed-out state", () async {
      final (:relayClient, :gate, :factory, :service) = gatedRefusal();

      final connecting = service.connectWithFreshAuthToken();
      await Future<void>.delayed(const Duration(milliseconds: 10));
      expect(factory.callCount, 1);
      when(() => authSession.currentState).thenReturn(const AuthState.unauthenticated());
      authStateController.add(const AuthState.unauthenticated());
      await Future<void>.delayed(Duration.zero);
      gate.complete();

      expect(await connecting, isFalse);
      expect(service.currentStatus, isA<ConnectionDisconnected>());
      expect(service.activeConfig, isNull);
    });

    test("a first-connect refusal whose socket teardown spans a sign-out keeps the signed-out state", () async {
      final (:relayClient, :gate, :factory, :service) = gatedRefusal();
      final teardown = Completer<void>();
      when(relayClient.disconnect).thenAnswer((_) => teardown.future);
      gate.complete();

      final connecting = service.connectWithFreshAuthToken();
      await untilCalled(relayClient.disconnect);
      when(() => authSession.currentState).thenReturn(const AuthState.unauthenticated());
      authStateController.add(const AuthState.unauthenticated());
      await Future<void>.delayed(Duration.zero);
      teardown.complete();

      expect(await connecting, isFalse);
      expect(service.currentStatus, isA<ConnectionDisconnected>());
      expect(service.activeConfig, isNull);
    });

    test("a refusal that finishes while the app is paused stays terminal when it resumes", () async {
      final (:relayClient, :gate, :factory, :service) = gatedRefusal();
      service.emitStatusForTesting(const ConnectionStatus.connectionLost(config: config));

      service.reconnect();
      await Future<void>.delayed(const Duration(milliseconds: 10));
      expect(factory.callCount, 1);
      lifecycleController.add(LifecycleState.paused);
      await Future<void>.delayed(Duration.zero);
      gate.complete();
      await Future<void>.delayed(const Duration(milliseconds: 20));
      lifecycleController.add(LifecycleState.resumed);
      await Future<void>.delayed(const Duration(milliseconds: 50));

      expect(factory.callCount, 1);
      expect(
        service.currentStatus,
        const ConnectionStatus.connectionLost(config: config, reason: ConnectionLostReason.computerNeedsUpdate),
      );
    });

    test("a superseded reconnect attempt aborts after its async gap and does not open a second socket", () async {
      final sseController = StreamController<RelaySseEvent>.broadcast();
      addTearDown(sseController.close);

      final relayClient = MockRelayClient();
      when(relayClient.connect).thenAnswer((_) async {});
      when(() => relayClient.didResume).thenReturn(false);
      when(() => relayClient.isConnected).thenReturn(true);
      when(() => relayClient.connectionState).thenReturn(RelayClientConnectionState.connected);
      when(
        () => relayClient.sendRequest(
          request: any(named: "request"),
          timeout: any(named: "timeout"),
        ),
      ).thenAnswer(
        (_) async => RelayResponse(id: "h", status: 200, body: jsonEncode(health.toJson()), headers: const {}),
      );
      when(() => relayClient.subscribeSse(any())).thenAnswer((_) => sseController.stream);
      when(() => relayClient.bridgeStatus).thenAnswer((_) => const Stream<BridgeStatus>.empty());
      when(() => relayClient.bridgePresence).thenAnswer((_) => const Stream<BridgePresenceMessage>.empty());
      when(relayClient.disconnect).thenAnswer((_) async {});

      // After the initial connect, Attempt 1's token refresh is held pending;
      // Attempt 2's resolves immediately, so Attempt 2 supersedes Attempt 1
      // while it is still parked.
      final firstToken = Completer<String?>();
      var tokenCalls = 0;
      when(() => authTokenProvider.getFreshAccessToken(minTtl: any(named: "minTtl"))).thenAnswer((_) {
        tokenCalls++;
        return tokenCalls == 2 ? firstToken.future : Future<String?>.value("token");
      });

      var now = DateTime(2025, 1, 1, 12, 0, 0);
      final factory = _TestRelayClientFactory(
        ({
          required String relayUrl,
          required RelayCryptoService cryptoService,
          required RoomKeyRecordStorage roomKeyStorage,
          required String? authToken,
        }) => relayClient,
      );
      final service = ConnectionService(
        cryptoService,
        roomKeyStorage,
        MockRelayDeviceSigner(),
        MockBridgeKeyLookup(),
        FakeTargetBridgeStorage(),
        authTokenProvider,
        authSession,
        lifecycleSource,
        failureReporter,
        clock: _TestClockProvider(() => now),
        relayClientFactory: factory,
      );
      addTearDown(service.dispose);

      await service.connectWithFreshAuthToken();
      expect(factory.callCount, 1);

      // Attempt 1: resume past the threshold → immediate reconnect, parks at token.
      lifecycleController.add(LifecycleState.paused);
      await Future<void>.delayed(Duration.zero);
      now = now.add(const Duration(seconds: 30));
      lifecycleController.add(LifecycleState.resumed);
      await Future<void>.delayed(Duration.zero);
      expect(factory.callCount, 1);

      // Attempt 2: background + resume again → supersedes Attempt 1 and connects.
      lifecycleController.add(LifecycleState.paused);
      await Future<void>.delayed(Duration.zero);
      now = now.add(const Duration(seconds: 30));
      lifecycleController.add(LifecycleState.resumed);
      await pumpEventQueue();
      expect(factory.callCount, 2);
      expect(service.currentStatus, isA<ConnectionConnected>());

      // Releasing Attempt 1's token must NOT open a third socket: it detects it
      // was superseded and bails after the await.
      firstToken.complete("token-stale");
      await pumpEventQueue();

      expect(factory.callCount, 2);
      expect(service.currentStatus, isA<ConnectionConnected>());
    });

    test("a superseded in-flight handshake is disconnected before the next reconnect opens", () async {
      final sseController = StreamController<RelaySseEvent>.broadcast();
      addTearDown(sseController.close);

      final initialClient = MockRelayClient();
      final firstReconnectClient = MockRelayClient();
      final secondReconnectClient = MockRelayClient();
      final firstConnect = Completer<void>();
      final clients = <MockRelayClient>[
        initialClient,
        firstReconnectClient,
        secondReconnectClient,
      ];

      for (final client in clients) {
        when(() => client.didResume).thenReturn(false);
        when(() => client.isConnected).thenReturn(true);
        when(() => client.connectionState).thenReturn(RelayClientConnectionState.connected);
        when(
          () => client.sendRequest(
            request: any(named: "request"),
            timeout: any(named: "timeout"),
          ),
        ).thenAnswer(
          (_) async => RelayResponse(id: "h", status: 200, body: jsonEncode(health.toJson()), headers: const {}),
        );
        when(() => client.subscribeSse(any())).thenAnswer((_) => sseController.stream);
        when(() => client.bridgeStatus).thenAnswer((_) => const Stream<BridgeStatus>.empty());
        when(() => client.bridgePresence).thenAnswer((_) => const Stream<BridgePresenceMessage>.empty());
        when(client.disconnect).thenAnswer((_) async {});
      }
      when(initialClient.connect).thenAnswer((_) async {});
      when(firstReconnectClient.connect).thenAnswer((_) => firstConnect.future);
      when(secondReconnectClient.connect).thenAnswer((_) async {});

      var nextClient = 0;
      final factory = _TestRelayClientFactory(
        ({
          required String relayUrl,
          required RelayCryptoService cryptoService,
          required RoomKeyRecordStorage roomKeyStorage,
          required String? authToken,
        }) => clients[nextClient++],
      );
      var now = DateTime(2025, 1, 1, 12, 0, 0);
      final service = ConnectionService(
        cryptoService,
        roomKeyStorage,
        MockRelayDeviceSigner(),
        MockBridgeKeyLookup(),
        FakeTargetBridgeStorage(),
        authTokenProvider,
        authSession,
        lifecycleSource,
        failureReporter,
        clock: _TestClockProvider(() => now),
        relayClientFactory: factory,
      );
      addTearDown(service.dispose);

      await service.connectWithFreshAuthToken();
      expect(service.relayClient, same(initialClient));

      lifecycleController.add(LifecycleState.paused);
      await Future<void>.delayed(Duration.zero);
      now = now.add(const Duration(seconds: 30));
      lifecycleController.add(LifecycleState.resumed);
      await pumpEventQueue();

      expect(factory.callCount, 2);
      expect(service.relayClient, isNull);

      lifecycleController.add(LifecycleState.paused);
      await Future<void>.delayed(Duration.zero);
      now = now.add(const Duration(seconds: 30));
      lifecycleController.add(LifecycleState.resumed);
      await pumpEventQueue();

      verify(firstReconnectClient.disconnect).called(greaterThanOrEqualTo(1));
      expect(factory.callCount, 3);
      expect(service.relayClient, same(secondReconnectClient));
      expect(service.currentStatus, isA<ConnectionConnected>());

      firstConnect.complete();
      await pumpEventQueue();

      verifyNever(
        () => firstReconnectClient.sendRequest(
          request: any(named: "request"),
          timeout: any(named: "timeout"),
        ),
      );
      expect(service.relayClient, same(secondReconnectClient));
      expect(service.currentStatus, isA<ConnectionConnected>());
    });

    test("backgrounding during an immediate reconnect handshake aborts without publishing connected", () async {
      final sseController = StreamController<RelaySseEvent>.broadcast();
      addTearDown(sseController.close);

      final initialClient = MockRelayClient();
      final reconnectClient = MockRelayClient();
      final reconnectConnect = Completer<void>();
      final clients = <MockRelayClient>[initialClient, reconnectClient];

      for (final client in clients) {
        when(() => client.didResume).thenReturn(false);
        when(() => client.isConnected).thenReturn(true);
        when(() => client.connectionState).thenReturn(RelayClientConnectionState.connected);
        when(
          () => client.sendRequest(
            request: any(named: "request"),
            timeout: any(named: "timeout"),
          ),
        ).thenAnswer(
          (_) async => RelayResponse(id: "h", status: 200, body: jsonEncode(health.toJson()), headers: const {}),
        );
        when(() => client.subscribeSse(any())).thenAnswer((_) => sseController.stream);
        when(() => client.bridgeStatus).thenAnswer((_) => const Stream<BridgeStatus>.empty());
        when(() => client.bridgePresence).thenAnswer((_) => const Stream<BridgePresenceMessage>.empty());
        when(client.disconnect).thenAnswer((_) async {});
      }
      when(initialClient.connect).thenAnswer((_) async {});
      when(reconnectClient.connect).thenAnswer((_) => reconnectConnect.future);

      var nextClient = 0;
      final factory = _TestRelayClientFactory(
        ({
          required String relayUrl,
          required RelayCryptoService cryptoService,
          required RoomKeyRecordStorage roomKeyStorage,
          required String? authToken,
        }) => clients[nextClient++],
      );
      var now = DateTime(2025, 1, 1, 12, 0, 0);
      final service = ConnectionService(
        cryptoService,
        roomKeyStorage,
        MockRelayDeviceSigner(),
        MockBridgeKeyLookup(),
        FakeTargetBridgeStorage(),
        authTokenProvider,
        authSession,
        lifecycleSource,
        failureReporter,
        clock: _TestClockProvider(() => now),
        relayClientFactory: factory,
      );
      addTearDown(service.dispose);

      await service.connectWithFreshAuthToken();
      expect(service.currentStatus, isA<ConnectionConnected>());

      lifecycleController.add(LifecycleState.paused);
      await Future<void>.delayed(Duration.zero);
      now = now.add(const Duration(seconds: 30));
      lifecycleController.add(LifecycleState.resumed);
      await pumpEventQueue();

      expect(factory.callCount, 2);

      lifecycleController.add(LifecycleState.paused);
      await Future<void>.delayed(Duration.zero);
      reconnectConnect.complete();
      await pumpEventQueue();

      expect(service.currentStatus, const ConnectionStatus.connectionLost(config: config));
      expect(service.relayClient, isNull);
      verify(reconnectClient.disconnect).called(greaterThanOrEqualTo(1));
      verifyNever(
        () => reconnectClient.sendRequest(
          request: any(named: "request"),
          timeout: any(named: "timeout"),
        ),
      );
    });

    test("connect with bridge absent parks in ConnectionBridgeOffline without health probe or SSE", () async {
      final relayClient = MockRelayClient();
      when(relayClient.connect).thenAnswer((_) async {});
      // Bridge absent: connect() returns with the transport state connected but
      // no session encryptor, so isConnected stays false.
      when(() => relayClient.isConnected).thenReturn(false);
      when(() => relayClient.connectionState).thenReturn(RelayClientConnectionState.connected);
      when(() => relayClient.bridgeStatus).thenAnswer((_) => const Stream<BridgeStatus>.empty());
      when(() => relayClient.bridgePresence).thenAnswer((_) => const Stream<BridgePresenceMessage>.empty());
      when(() => relayClient.onSocketClosed).thenAnswer((_) => const Stream<void>.empty());
      when(relayClient.disconnect).thenAnswer((_) async {});

      final factory = _TestRelayClientFactory(
        ({
          required String relayUrl,
          required RelayCryptoService cryptoService,
          required RoomKeyRecordStorage roomKeyStorage,
          required String? authToken,
        }) => relayClient,
      );
      final service = ConnectionService(
        cryptoService,
        roomKeyStorage,
        MockRelayDeviceSigner(),
        MockBridgeKeyLookup(),
        FakeTargetBridgeStorage(),
        authTokenProvider,
        authSession,
        lifecycleSource,
        failureReporter,
        relayClientFactory: factory,
      );
      addTearDown(service.dispose);

      expect(await service.connectWithFreshAuthToken(), isTrue);
      expect(service.currentStatus, isA<ConnectionBridgeOffline>());
      expect(service.relayClient, same(relayClient));
      // No E2E session yet, so neither the health probe nor SSE should run.
      verifyNever(
        () => relayClient.sendRequest(
          request: any(named: "request"),
          timeout: any(named: "timeout"),
        ),
      );
      verifyNever(() => relayClient.subscribeSse(any()));
    });

    test("bridge coming online while parked drives a reconnect to ConnectionConnected", () async {
      final bridgeStatusController = StreamController<BridgeStatus>.broadcast();
      addTearDown(bridgeStatusController.close);

      final parkedClient = MockRelayClient();
      when(parkedClient.connect).thenAnswer((_) async {});
      when(() => parkedClient.isConnected).thenReturn(false);
      when(() => parkedClient.connectionState).thenReturn(RelayClientConnectionState.connected);
      when(() => parkedClient.bridgeStatus).thenAnswer((_) => bridgeStatusController.stream);
      when(() => parkedClient.bridgePresence).thenAnswer((_) => const Stream<BridgePresenceMessage>.empty());
      when(() => parkedClient.onSocketClosed).thenAnswer((_) => const Stream<void>.empty());
      when(parkedClient.disconnect).thenAnswer((_) async {});

      final sseController = StreamController<RelaySseEvent>.broadcast();
      addTearDown(sseController.close);
      final connectedClient = MockRelayClient();
      when(connectedClient.connect).thenAnswer((_) async {});
      when(() => connectedClient.isConnected).thenReturn(true);
      when(() => connectedClient.connectionState).thenReturn(RelayClientConnectionState.connected);
      when(() => connectedClient.didResume).thenReturn(false);
      when(
        () => connectedClient.sendRequest(
          request: any(named: "request"),
          timeout: any(named: "timeout"),
        ),
      ).thenAnswer(
        (_) async => RelayResponse(id: "h", status: 200, body: jsonEncode(health.toJson()), headers: const {}),
      );
      when(() => connectedClient.subscribeSse(any())).thenAnswer((_) => sseController.stream);
      when(() => connectedClient.bridgeStatus).thenAnswer((_) => const Stream<BridgeStatus>.empty());
      when(() => connectedClient.bridgePresence).thenAnswer((_) => const Stream<BridgePresenceMessage>.empty());
      when(() => connectedClient.onSocketClosed).thenAnswer((_) => const Stream<void>.empty());
      when(connectedClient.disconnect).thenAnswer((_) async {});

      final clients = <MockRelayClient>[parkedClient, connectedClient];
      var nextClient = 0;
      final factory = _TestRelayClientFactory(
        ({
          required String relayUrl,
          required RelayCryptoService cryptoService,
          required RoomKeyRecordStorage roomKeyStorage,
          required String? authToken,
        }) => clients[nextClient++],
      );
      final service = ConnectionService(
        cryptoService,
        roomKeyStorage,
        MockRelayDeviceSigner(),
        MockBridgeKeyLookup(),
        FakeTargetBridgeStorage(),
        authTokenProvider,
        authSession,
        lifecycleSource,
        failureReporter,
        relayClientFactory: factory,
      );
      addTearDown(service.dispose);

      await service.connectWithFreshAuthToken();
      expect(service.currentStatus, isA<ConnectionBridgeOffline>());

      // The relay pushes bridge_connected over the still-open socket.
      bridgeStatusController.add(BridgeStatus.online);
      // The online handler runs _reconnectRelayWithRefresh(immediate: true), which
      // refreshes the token and reconnects with a fresh key exchange.
      await Future<void>.delayed(const Duration(milliseconds: 1400));

      expect(factory.callCount, 2);
      expect(service.relayClient, same(connectedClient));
      expect(service.currentStatus, isA<ConnectionConnected>());
    });

    test("a bridge that comes online while the phone is still settling as offline is connected at once", () async {
      final toPhone = StreamController<Object?>.broadcast();
      final fromPhone = StreamController<Object?>.broadcast();
      addTearDown(toPhone.close);
      addTearDown(fromPhone.close);
      // Both notices arrive while the phone still prepares its key exchange,
      // before anything listens for the bridge to come online.
      final deviceSigner = _MockDeviceSigner();
      final signedKey = await RelayCryptoService().generateIdentityKeyPair();
      when(
        () => deviceSigner.signKeyExchange(
          phoneEphemeralKey: any(named: "phoneEphemeralKey"),
          forceEnrollment: any(named: "forceEnrollment"),
        ),
      ).thenAnswer((_) async {
        toPhone.add(jsonEncode({"type": "bridge_disconnected"}));
        toPhone.add(jsonEncode({"type": "bridge_connected", "bridgeId": "br_test"}));
        await pumpEventQueue();
        return (deviceKey: await signedKey.extractPublicKey(), signature: "signature");
      });
      final parkedClient = RelayClient.withChannelConnector(
        relayUrl: relayUrl,
        cryptoService: RelayCryptoService(),
        roomKeyStorage: roomKeyStorage,
        deviceSigner: deviceSigner,
        bridgeKeyLookup: MockBridgeKeyLookup(),
        authToken: null,
        bridgeId: null,
        channelConnector: (_) => FakeRelayChannel(
          stream: toPhone.stream,
          sink: FakeRelaySink(controller: fromPhone),
        ),
        boundedJsonEncoder: null,
        maxPlaintextMessageBytes: RelayProtocol.maxPlaintextMessageBytes,
      );

      final sseController = StreamController<RelaySseEvent>.broadcast();
      addTearDown(sseController.close);
      final connectedClient = MockRelayClient();
      when(connectedClient.connect).thenAnswer((_) async {});
      when(() => connectedClient.isConnected).thenReturn(true);
      when(() => connectedClient.connectionState).thenReturn(RelayClientConnectionState.connected);
      when(() => connectedClient.didResume).thenReturn(false);
      when(
        () => connectedClient.sendRequest(
          request: any(named: "request"),
          timeout: any(named: "timeout"),
        ),
      ).thenAnswer(
        (_) async => RelayResponse(id: "h", status: 200, body: jsonEncode(health.toJson()), headers: const {}),
      );
      when(() => connectedClient.subscribeSse(any())).thenAnswer((_) => sseController.stream);
      when(() => connectedClient.bridgeStatus).thenAnswer((_) => const Stream<BridgeStatus>.empty());
      when(() => connectedClient.bridgePresence).thenAnswer((_) => const Stream<BridgePresenceMessage>.empty());
      when(() => connectedClient.onSocketClosed).thenAnswer((_) => const Stream<void>.empty());
      when(connectedClient.disconnect).thenAnswer((_) async {});

      final clients = <RelayClient>[parkedClient, connectedClient];
      var nextClient = 0;
      final factory = _TestRelayClientFactory(
        ({
          required String relayUrl,
          required RelayCryptoService cryptoService,
          required RoomKeyRecordStorage roomKeyStorage,
          required String? authToken,
        }) => clients[nextClient++],
      );
      final service = ConnectionService(
        cryptoService,
        roomKeyStorage,
        MockRelayDeviceSigner(),
        MockBridgeKeyLookup(),
        FakeTargetBridgeStorage(),
        authTokenProvider,
        authSession,
        lifecycleSource,
        failureReporter,
        relayClientFactory: factory,
      );
      addTearDown(service.dispose);

      await service.connectWithFreshAuthToken();
      await pumpEventQueue();

      expect(factory.callCount, 2);
      expect(service.relayClient, same(connectedClient));
      expect(service.currentStatus, isA<ConnectionConnected>());
    });

    test("replacement bridge detaches the connected client before refreshing auth", () async {
      final bridgeStatusController = StreamController<BridgeStatus>.broadcast();
      addTearDown(bridgeStatusController.close);
      final initialSseController = StreamController<RelaySseEvent>.broadcast();
      addTearDown(initialSseController.close);

      final initialClient = MockRelayClient();
      when(initialClient.connect).thenAnswer((_) async {});
      when(() => initialClient.isConnected).thenReturn(true);
      when(() => initialClient.connectionState).thenReturn(RelayClientConnectionState.connected);
      when(() => initialClient.didResume).thenReturn(false);
      when(
        () => initialClient.sendRequest(
          request: any(named: "request"),
          timeout: any(named: "timeout"),
        ),
      ).thenAnswer(
        (_) async => RelayResponse(id: "h", status: 200, body: jsonEncode(health.toJson()), headers: const {}),
      );
      when(() => initialClient.subscribeSse(any())).thenAnswer((_) => initialSseController.stream);
      when(() => initialClient.bridgeStatus).thenAnswer((_) => bridgeStatusController.stream);
      when(() => initialClient.bridgePresence).thenAnswer((_) => const Stream<BridgePresenceMessage>.empty());
      when(initialClient.disconnect).thenAnswer((_) async {});

      final replacementSseController = StreamController<RelaySseEvent>.broadcast();
      addTearDown(replacementSseController.close);
      final replacementClient = MockRelayClient();
      when(replacementClient.connect).thenAnswer((_) async {});
      when(() => replacementClient.isConnected).thenReturn(true);
      when(() => replacementClient.connectionState).thenReturn(RelayClientConnectionState.connected);
      when(() => replacementClient.didResume).thenReturn(true);
      when(() => replacementClient.subscribeSse(any())).thenAnswer((_) => replacementSseController.stream);
      when(() => replacementClient.bridgeStatus).thenAnswer((_) => const Stream<BridgeStatus>.empty());
      when(() => replacementClient.bridgePresence).thenAnswer((_) => const Stream<BridgePresenceMessage>.empty());
      when(replacementClient.disconnect).thenAnswer((_) async {});

      final clients = <MockRelayClient>[initialClient, replacementClient];
      var nextClient = 0;
      final factory = _TestRelayClientFactory(
        ({
          required String relayUrl,
          required RelayCryptoService cryptoService,
          required RoomKeyRecordStorage roomKeyStorage,
          required String? authToken,
        }) => clients[nextClient++],
      );
      final service = ConnectionService(
        cryptoService,
        roomKeyStorage,
        MockRelayDeviceSigner(),
        MockBridgeKeyLookup(),
        FakeTargetBridgeStorage(),
        authTokenProvider,
        authSession,
        lifecycleSource,
        failureReporter,
        relayClientFactory: factory,
      );
      addTearDown(service.dispose);

      await service.connectWithFreshAuthToken();
      expect(service.currentStatus, isA<ConnectionConnected>());

      final refreshedToken = Completer<String?>();
      when(
        () => authTokenProvider.getFreshAccessToken(minTtl: any(named: "minTtl")),
      ).thenAnswer((_) => refreshedToken.future);

      // The relay emits bridge_connected, but intentionally no disconnected
      // event, when one live bridge connection replaces another.
      bridgeStatusController.add(BridgeStatus.online);
      await Future<void>.delayed(Duration.zero);

      expect(service.currentStatus, isA<ConnectionReconnecting>());
      expect(service.relayClient, isNull);
      expect(factory.callCount, 1);
      await untilCalled(initialClient.disconnect);
      verify(initialClient.disconnect).called(1);

      refreshedToken.complete("fresh-token");
      await pumpEventQueue();

      expect(factory.callCount, 2);
      expect(service.relayClient, same(replacementClient));
      expect(service.currentStatus, isA<ConnectionConnected>());
    });

    test("socket closing while parked is recovered like an SSE drop", () async {
      final socketClosedController = StreamController<void>.broadcast();
      addTearDown(socketClosedController.close);

      final parkedClient = MockRelayClient();
      when(parkedClient.connect).thenAnswer((_) async {});
      when(() => parkedClient.isConnected).thenReturn(false);
      when(() => parkedClient.connectionState).thenReturn(RelayClientConnectionState.connected);
      when(() => parkedClient.bridgeStatus).thenAnswer((_) => const Stream<BridgeStatus>.empty());
      when(() => parkedClient.bridgePresence).thenAnswer((_) => const Stream<BridgePresenceMessage>.empty());
      when(() => parkedClient.onSocketClosed).thenAnswer((_) => socketClosedController.stream);
      when(() => parkedClient.lastCloseCode).thenReturn(null);
      when(parkedClient.disconnect).thenAnswer((_) async {});

      final reparkedClient = MockRelayClient();
      when(reparkedClient.connect).thenAnswer((_) async {});
      when(() => reparkedClient.isConnected).thenReturn(false);
      when(() => reparkedClient.connectionState).thenReturn(RelayClientConnectionState.connected);
      when(() => reparkedClient.bridgeStatus).thenAnswer((_) => const Stream<BridgeStatus>.empty());
      when(() => reparkedClient.bridgePresence).thenAnswer((_) => const Stream<BridgePresenceMessage>.empty());
      when(() => reparkedClient.onSocketClosed).thenAnswer((_) => const Stream<void>.empty());
      when(reparkedClient.disconnect).thenAnswer((_) async {});

      final clients = <MockRelayClient>[parkedClient, reparkedClient];
      var nextClient = 0;
      final factory = _TestRelayClientFactory(
        ({
          required String relayUrl,
          required RelayCryptoService cryptoService,
          required RoomKeyRecordStorage roomKeyStorage,
          required String? authToken,
        }) => clients[nextClient++],
      );
      final service = ConnectionService(
        cryptoService,
        roomKeyStorage,
        MockRelayDeviceSigner(),
        MockBridgeKeyLookup(),
        FakeTargetBridgeStorage(),
        authTokenProvider,
        authSession,
        lifecycleSource,
        failureReporter,
        relayClientFactory: factory,
      );
      addTearDown(service.dispose);

      await service.connectWithFreshAuthToken();
      expect(service.currentStatus, isA<ConnectionBridgeOffline>());

      // No SSE stream exists while parked, so the socket-closed signal is what
      // surfaces the drop. It should reconnect and (bridge still absent) re-park.
      socketClosedController.add(null);
      await Future<void>.delayed(const Duration(milliseconds: 1400));

      expect(factory.callCount, 2);
      expect(service.relayClient, same(reparkedClient));
      expect(service.currentStatus, isA<ConnectionBridgeOffline>());
    });
  });
}
