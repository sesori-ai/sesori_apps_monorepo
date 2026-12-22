import "dart:async";
import "dart:convert";

import "package:mocktail/mocktail.dart";
import "package:rxdart/rxdart.dart";
import "package:sesori_auth/sesori_auth.dart";
import "package:sesori_dart_core/src/api/connection_notification_observation_api.dart";
import "package:sesori_dart_core/src/api/storage/notification_preferences_device_id_storage.dart";
import "package:sesori_dart_core/src/capabilities/relay/bridge_key_lookup.dart";
import "package:sesori_dart_core/src/capabilities/relay/relay_client.dart";
import "package:sesori_dart_core/src/capabilities/relay/relay_device_signer.dart";
import "package:sesori_dart_core/src/capabilities/relay/room_key_record_storage.dart";
import "package:sesori_dart_core/src/capabilities/server_connection/connection_service.dart";
import "package:sesori_dart_core/src/capabilities/server_connection/models/connection_status.dart";
import "package:sesori_dart_core/src/capabilities/server_connection/server_connection_config.dart";
import "package:sesori_dart_core/src/logging/logging.dart";
import "package:sesori_dart_core/src/platform/lifecycle_source.dart";
import "package:sesori_dart_core/src/repositories/connection_notification_observation_repository.dart";
import "package:sesori_dart_core/src/testing/test_helpers.dart";
import "package:sesori_shared/sesori_shared.dart";
import "package:test/test.dart";

class _MockRelayCryptoService() extends Mock implements RelayCryptoService;

class MockRoomKeyRecordStorage() extends Mock implements RoomKeyRecordStorage;

class _MockAuthTokenProvider() extends Mock implements AuthTokenProvider;

class _MockAuthSession() extends Mock implements AuthSession;

class _MockLifecycleSource() extends Mock implements LifecycleSource;

class _MockFailureReporter() extends Mock implements FailureReporter;

class _MockRelayClient() extends Mock implements RelayClient;

class _MockObservationDeviceIdStorage() extends Mock implements NotificationPreferencesDeviceIdStorage;

class _TestRelayClientFactory({required final RelayClient _client}) extends RelayClientFactory {
  @override
  RelayClient call({
    required String relayUrl,
    required RelayCryptoService cryptoService,
    required RoomKeyRecordStorage roomKeyStorage,
    required RelayDeviceSigner deviceSigner,
    required BridgeKeyLookup bridgeKeyLookup,
    required String? authToken,
    required String? bridgeId,
  }) => _client;
}

void main() {
  setUpAll(() {
    registerFallbackValue(Duration.zero);
    registerFallbackValue(StackTrace.empty);
    registerFallbackValue(
      const RelayRequest(
        id: "fallback",
        method: "GET",
        path: "/health",
        headers: {},
        body: null,
      ),
    );
  });

  group("ConnectionService SSE parsing", () {
    late BehaviorSubject<LifecycleState> lifecycleController;
    late BehaviorSubject<AuthState> authStateController;
    late StreamController<RelaySseEvent> sseController;
    late _MockFailureReporter failureReporter;
    late _MockRelayClient relayClient;
    late ConnectionService service;

    const config = ServerConnectionConfig(
      relayUrl: "relay.example.com",
      authToken: "token",
      bridgeId: null,
    );
    const health = HealthResponse(healthy: true, version: "1.0.0", filesystemAccessDegraded: false);

    setUp(() {
      lifecycleController = BehaviorSubject<LifecycleState>.seeded(LifecycleState.resumed);
      authStateController = BehaviorSubject<AuthState>.seeded(const AuthState.initial());
      sseController = StreamController<RelaySseEvent>.broadcast();

      final lifecycleSource = _MockLifecycleSource();
      final authSession = _MockAuthSession();
      failureReporter = _MockFailureReporter();
      relayClient = _MockRelayClient();

      when(() => lifecycleSource.lifecycleStateStream).thenAnswer((_) => lifecycleController.stream);
      when(() => authSession.authStateStream).thenAnswer((_) => authStateController.stream);
      when(() => authSession.currentState).thenReturn(const AuthState.initial());
      final authTokenProvider = _MockAuthTokenProvider();
      when(
        () => authTokenProvider.getFreshAccessToken(minTtl: any(named: "minTtl")),
      ).thenAnswer((_) async => "token");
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
        (_) async => RelayResponse(
          id: "health",
          status: 200,
          body: jsonEncode(health.toJson()),
          headers: const {},
        ),
      );
      when(() => relayClient.subscribeSse(any())).thenAnswer((_) => sseController.stream);
      when(() => relayClient.bridgeStatus).thenAnswer((_) => const Stream<BridgeStatus>.empty());
      when(() => relayClient.bridgePresence).thenAnswer((_) => const Stream<BridgePresenceMessage>.empty());
      when(relayClient.disconnect).thenAnswer((_) async {});

      service = ConnectionService(
        _MockRelayCryptoService(),
        MockRoomKeyRecordStorage(),
        MockRelayDeviceSigner(),
        MockBridgeKeyLookup(),
        FakeTargetBridgeStorage(),
        authTokenProvider,
        authSession,
        lifecycleSource,
        failureReporter,
        relayClientFactory: _TestRelayClientFactory(client: relayClient),
      );
    });

    tearDown(() async {
      service.dispose();
      await Future<void>.delayed(Duration.zero);
      await sseController.close();
      await lifecycleController.close();
      await authStateController.close();
    });

    test("observation tokens deduplicate the ready connection, not a later reconnect", () async {
      await service.connectWithFreshAuthToken();
      final api = ConnectionNotificationObservationApi(connectionService: service);
      final storage = _MockObservationDeviceIdStorage();
      final deviceId = Completer<String>();
      when(storage.getOrCreate).thenAnswer((_) => deviceId.future);
      final repository = ConnectionNotificationObservationRepository(api: api, deviceIdStorage: storage);
      final firstToken = api.captureCurrentConnection() ?? fail("no ready connection to capture");
      expect(api.captureCurrentConnection(), firstToken);

      final firstReport = repository.reportCurrentConnectionObserved();
      await repository.reportCurrentConnectionObserved();
      deviceId.complete("123e4567-e89b-42d3-a456-426614174000");
      await firstReport;
      verify(storage.getOrCreate).called(1);
      verify(() => relayClient.sendBridgeConnectionObserved(deviceId: "123e4567-e89b-42d3-a456-426614174000"))
          .called(1);

      service.emitStatusForTesting(const ConnectionStatus.bridgeOffline(config: config));
      expect(api.captureCurrentConnection(), isNull);
      service.emitStatusForTesting(const ConnectionStatus.connected(config: config, health: health));
      expect(api.captureCurrentConnection(), isNot(firstToken));
      expect(api.reportObserved(connection: firstToken, deviceId: "123e4567-e89b-42d3-a456-426614174000"), isFalse);
      await repository.reportCurrentConnectionObserved();
      verify(storage.getOrCreate).called(1);
      verify(() => relayClient.sendBridgeConnectionObserved(deviceId: "123e4567-e89b-42d3-a456-426614174000"))
          .called(1);
    });

    for (final unknown in [
      (type: "plugin.future.changed", properties: {"snapshotToken": "future-token"}),
      // Bridges up to v1.9.1 still emit this retired event.
      (type: "sessions.updated", properties: {"projectID": "project-1"}),
    ]) {
      test("ignores the unknown event type ${unknown.type} without reporting and continues", () async {
        final previousLogLevel = logLevel;
        setLogLevel(LogLevel.warning);
        addTearDown(() => setLogLevel(previousLogLevel));

        final logs = <String>[];
        final unknownEventLogged = Completer<void>();

        await runZoned(
          () async {
            expect(await service.connectWithFreshAuthToken(), isTrue);

            final nextKnownEvent = service.events.first;
            sseController.add(
              RelaySseEvent(
                data: jsonEncode({
                  "payload": {"type": unknown.type, "properties": unknown.properties},
                }),
              ),
            );
            await unknownEventLogged.future.timeout(const Duration(seconds: 1));

            verifyNever(
              () => failureReporter.recordFailure(
                error: any(named: "error"),
                stackTrace: any(named: "stackTrace"),
                uniqueIdentifier: any(named: "uniqueIdentifier"),
                fatal: any(named: "fatal"),
                reason: any(named: "reason"),
                information: any(named: "information"),
              ),
            );

            sseController.add(
              RelaySseEvent(
                data: jsonEncode({
                  "payload": {"type": "server.heartbeat", "properties": <String, Object?>{}},
                }),
              ),
            );

            final event = await nextKnownEvent.timeout(const Duration(seconds: 1));
            expect(event.data, isA<SesoriServerHeartbeat>());
          },
          zoneSpecification: ZoneSpecification(
            print: (self, parent, zone, line) {
              logs.add(line);
              if (line.contains("Ignoring unknown SSE event type: ${unknown.type}") &&
                  !unknownEventLogged.isCompleted) {
                unknownEventLogged.complete();
              }
            },
          ),
        );

        expect(logs, contains(contains("Ignoring unknown SSE event type: ${unknown.type}")));
      });
    }

    test("reports a malformed payload for a known event type without its values", () async {
      final previousLogLevel = logLevel;
      setLogLevel(LogLevel.none);
      addTearDown(() => setLogLevel(previousLogLevel));

      final failureReported = Completer<void>();
      when(
        () => failureReporter.recordFailure(
          error: any(named: "error"),
          stackTrace: any(named: "stackTrace"),
          uniqueIdentifier: any(named: "uniqueIdentifier"),
          fatal: any(named: "fatal"),
          reason: any(named: "reason"),
          information: any(named: "information"),
        ),
      ).thenAnswer((_) {
        failureReported.complete();
        return Future<void>.value();
      });

      expect(await service.connectWithFreshAuthToken(), isTrue);

      sseController.add(
        RelaySseEvent(
          data: jsonEncode({
            "payload": {
              "type": "plugin.management.changed",
              "properties": {"note": "what the user wrote"},
            },
          }),
        ),
      );
      await failureReported.future.timeout(const Duration(seconds: 1));

      verify(
        () => failureReporter.recordFailure(
          error: any(named: "error"),
          stackTrace: any(named: "stackTrace"),
          uniqueIdentifier: "sse_parse_failure:plugin.management.changed",
          fatal: false,
          reason: "Unknown or malformed SSE event type: plugin.management.changed",
          information: ["note"],
        ),
      ).called(1);
    });
  });
}
