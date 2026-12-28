import "dart:async";
import "dart:convert";
import "dart:io";
import "dart:math";
import "dart:typed_data";

import "package:cryptography/cryptography.dart";
import "package:http/http.dart" as http;
import "package:sesori_bridge/src/api/database/database.dart";
import "package:sesori_bridge/src/foundation/process_runner.dart";
import "package:sesori_bridge/src/foundation/relay_client.dart";
import "package:sesori_bridge/src/models/bridge_config.dart";
import "package:sesori_bridge/src/orchestrator.dart";
import "package:sesori_bridge/src/repositories/sesori_mcp_grant_repository.dart";
import "package:sesori_bridge/src/runtime/bridge_runtime.dart";
import "package:sesori_bridge/src/services/bridge_startup_retry_service.dart";
import "package:sesori_bridge/src/services/permission_approval_retry_service.dart";
import "package:sesori_bridge/src/services/plugin_lifecycle_service.dart";
import "package:sesori_plugin_interface/sesori_plugin_interface.dart";
import "package:sesori_shared/sesori_shared.dart" hide PermissionReply;
import "package:test/test.dart";

import "../helpers/added_mcp_test_support.dart";
import "../helpers/fake_host_update_check_service.dart";
import "../helpers/fake_left_behind_processes.dart";
import "../helpers/plugin_lifecycle_test_support.dart";
import "../helpers/secret_test_support.dart";
import "../helpers/sesori_roster_test_support.dart";
import "../helpers/skill_bundle_test_support.dart";
import "../helpers/sleep_prevention_test_support.dart";
import "../helpers/test_chat_history.dart";
import "../helpers/test_database.dart";
import "../helpers/test_helpers.dart";
import "routing/routing_test_helpers.dart";

void main() {
  group("OrchestratorSession concurrent relay requests", () {
    test("a stalled request does not block same-client health or another client's control flow", () async {
      final harness = await _ConcurrencyHarness.start();
      addTearDown(harness.close);
      await harness.insertSession(sessionId: "stalled-session");
      final firstPhone = await harness.activatePhone(connId: 11);
      final routeStarted = Completer<void>();
      final routeGate = Completer<void>();
      harness.plugin
        ..messagesStarted = routeStarted
        ..messagesDelay = routeGate.future;

      await harness.sendEncrypted(
        connId: 11,
        encryptor: firstPhone,
        message: RelayMessage.request(
          id: "stalled-request",
          method: "POST",
          path: "/session/messages",
          headers: const {},
          body: jsonEncode(const SessionIdRequest(sessionId: "stalled-session").toJson()),
        ),
      );
      await routeStarted.future.timeout(const Duration(seconds: 2));

      try {
        final secondPhone = await harness.activatePhone(connId: 22);
        harness.disconnectPhone(connId: 22);
        await harness.resumePhone(connId: 22, encryptor: secondPhone);

        await harness.sendEncrypted(
          connId: 11,
          encryptor: firstPhone,
          message: const RelayMessage.request(
            id: "health-request",
            method: "GET",
            path: "/global/health",
            headers: {},
            body: null,
          ),
        );
        final health = await harness.nextResponse(
          connId: 11,
          encryptor: firstPhone,
          requestId: "health-request",
        );

        expect(health.status, 200);
        expect(routeGate.isCompleted, isFalse);

        routeGate.complete();
        final stalled = await harness.nextResponse(
          connId: 11,
          encryptor: firstPhone,
          requestId: "stalled-request",
        );
        expect(stalled.status, 200);
      } finally {
        if (!routeGate.isCompleted) routeGate.complete();
      }
    });

    test("phone disconnect and rekey fence a stale response from a reused connId", () async {
      final harness = await _ConcurrencyHarness.start();
      addTearDown(harness.close);
      await harness.insertSession(sessionId: "rekey-session");
      final originalPhone = await harness.activatePhone(connId: 31);
      final routeGate = await harness.stallMessagesRequest(
        connId: 31,
        encryptor: originalPhone,
        sessionId: "rekey-session",
      );

      try {
        harness.disconnectPhone(connId: 31);
        final currentPhone = await harness.activatePhone(connId: 31);
        final attemptsBeforeCompletion = harness.relayClient.sendAttempts.length;

        routeGate.complete();
        await harness.expectOnlyFreshHealthResponse(
          connId: 31,
          encryptor: currentPhone,
          attemptsBefore: attemptsBeforeCompletion,
        );
      } finally {
        if (!routeGate.isCompleted) routeGate.complete();
      }
    });

    test("relay reconnect fences an old response from a successor reusing the connId", () async {
      final harness = await _ConcurrencyHarness.start();
      addTearDown(harness.close);
      await harness.insertSession(sessionId: "reconnect-session");
      final originalPhone = await harness.activatePhone(connId: 41);
      final routeGate = await harness.stallMessagesRequest(
        connId: 41,
        encryptor: originalPhone,
        sessionId: "reconnect-session",
      );

      try {
        await harness.reconnectRelay();
        final currentPhone = await harness.activatePhone(connId: 41);
        final attemptsBeforeCompletion = harness.relayClient.sendAttempts.length;

        routeGate.complete();
        await harness.expectOnlyFreshHealthResponse(
          connId: 41,
          encryptor: currentPhone,
          attemptsBefore: attemptsBeforeCompletion,
        );
      } finally {
        if (!routeGate.isCompleted) routeGate.complete();
      }
    });

    test("shutdown drains accepted work and prevents its late response send", () async {
      final harness = await _ConcurrencyHarness.start();
      addTearDown(harness.close);
      await harness.insertSession(sessionId: "shutdown-session");
      final phone = await harness.activatePhone(connId: 61);
      final routeStarted = Completer<void>();
      final routeGate = Completer<void>();
      harness.plugin
        ..messagesStarted = routeStarted
        ..messagesDelay = routeGate.future;

      await harness.sendEncrypted(
        connId: 61,
        encryptor: phone,
        message: RelayMessage.request(
          id: "shutdown-request",
          method: "POST",
          path: "/session/messages",
          headers: const {},
          body: jsonEncode(const SessionIdRequest(sessionId: "shutdown-session").toJson()),
        ),
      );
      await routeStarted.future.timeout(const Duration(seconds: 2));
      final sendsAtShutdown = harness.relayClient.sendCount;
      final attemptsAtShutdown = harness.relayClient.sendAttempts.length;
      var stopped = false;
      harness.runFuture.then((_) => stopped = true).ignore();

      try {
        await harness.composition.session.cancel();
        await Future<void>.delayed(const Duration(milliseconds: 50));
        expect(stopped, isFalse);

        routeGate.complete();
        await harness.runFuture.timeout(const Duration(seconds: 5));
        expect(harness.relayClient.sendCount, sendsAtShutdown);
        expect(harness.relayClient.sendAttempts.length, attemptsAtShutdown);
      } finally {
        if (!routeGate.isCompleted) routeGate.complete();
      }
    });
  });

  group("OrchestratorSession response compression", () {
    test("deflates a response only when its request asks", () async {
      final harness = await _ConcurrencyHarness.start();
      addTearDown(harness.close);
      final phone = await harness.activatePhone(connId: 71);

      for (final asks in [true, false]) {
        await harness.sendEncrypted(
          connId: 71,
          encryptor: phone,
          message: RelayMessage.request(
            id: "health-$asks",
            method: "GET",
            path: "/global/health",
            headers: const {},
            body: null,
            acceptsDeflatedResponse: asks,
          ),
        );
        final plaintext = await harness.nextPlaintext(connId: 71, encryptor: phone);

        expect(plaintext.first, asks ? RelayProtocol.deflatedPlaintextMarker : RelayProtocol.jsonStartByte);
        final json = asks ? ZLibDecoder(raw: true).convert(plaintext.sublist(1)) : plaintext;
        final response = RelayMessage.fromJson(jsonDecodeMap(utf8.decode(json))) as RelayResponse;
        expect(response.id, "health-$asks");
        expect(response.status, 200);
      }
    });
  });
}

class _ConcurrencyHarness._({
  required final _BlockingMessagesPlugin plugin,
  required final OrchestratorComposition composition,
  required final Future<void> runFuture,
  required final TestRelayServer relayServer,
  required final AppDatabase database,
  required final PluginLifecycleService lifecycleService,
  required final http.Client httpClient,
  required final BridgeRuntime runtime,
  required final _RecordingRelayClient relayClient,
  required var WebSocket _socket,
  required var StreamIterator<dynamic> _messages,
}) {
  static Future<_ConcurrencyHarness> start() async {
    final relayServer = await TestRelayServer.start();
    final database = createTestDatabase();
    final plugin = _BlockingMessagesPlugin();
    final lifecycleService = await createSinglePluginLifecycleService(plugin: plugin);
    final httpClient = http.Client();
    final registrationService = createFakeBridgeRegistrationService();
    final relayClient = _RecordingRelayClient(
      relayURL: "ws://127.0.0.1:${relayServer.port}",
      accessTokenProvider: FakeAccessTokenProvider(),
      bridgeIdProvider: registrationService,
    );
    final failureReporter = FakeFailureReporter();
    final testChatHistory = createTestChatHistory();
    final composition = Orchestrator(
      leftBehindProcesses: FakeLeftBehindProcesses(),
      sleepPreventionService: createTestSleepPreventionService(
        bridgeSettingsRepository: null,
        wakeLockRepository: null,
      ),
      connectionNotificationPolicies: const Stream.empty(),
      config: BridgeConfig(
        relayURL: "ws://127.0.0.1:${relayServer.port}",
        authBackendURL: "http://127.0.0.1:8080",
        sseReplayWindow: const Duration(minutes: 1),
        yolo: false,
        updatesItself: false,
        isOfficialInstall: false,
      ),
      client: relayClient,
      pluginLifecycleRepository: lifecycleRepositoryForLifecycleService(service: lifecycleService),
      pluginLifecycleService: lifecycleService,
      pluginRuntime: runtimeForLifecycleService(service: lifecycleService),
      bridgeSettingsRepository: settingsRepositoryForLifecycleService(service: lifecycleService),
      clock: const ServerClock(),
      database: database,
      chatHistoryDatabase: testChatHistory.database,
      attachmentSpillStorage: testChatHistory.spillStorage,
      archivedSessionStorage: testChatHistory.archivedStorage,
      httpClient: httpClient,
      processRunner: ProcessRunner(),
      prMonitorProcessRunner: ProcessRunner(),
      accessTokenProvider: FakeAccessTokenProvider(),
      tokenRefresher: FakeTokenRefresher(),
      bridgeRegistrationService: registrationService,
      identityKeyPair: await RelayCryptoService().generateIdentityKeyPair(),
      deviceKeyDirectory: FakeDeviceKeyDirectoryRepository(),
      failureReporter: failureReporter,
      filesystemAccessOk: true,
      bridgeKind: BridgeKind.cli,
      statusNotifier: null,
      desktopUpdateRestartService: null,
      hostUpdateService: idleHostUpdateService(),
      startupRetryService: BridgeStartupRetryService(),
      sesoriMcpRequests: const Stream.empty(),
      sesoriMcpGrants: SesoriMcpGrantRepository(random: Random()),
      skillBundles: temporarySkillBundles(),
      sesoriProfiles: await loadTestSesoriProfiles(database: database),
      sesoriAgents: await loadTestSesoriAgents(database: database),
      persistentSecrets: await loadTestPersistentSecrets(database: database),
      addedMcpServers: await loadTestAddedMcpServers(database: database),
      reconnectBackoff: ReconnectBackoffPolicy.standard,
      permissionRetryDelays: PermissionApprovalRetryService.defaultRetryDelays,
    ).create();
    final runtime = BridgeRuntime(
      database: database,
      chatHistoryDatabase: testChatHistory.database,
      failureReporter: failureReporter,
      composition: composition,
    );
    final running = await startTestOrchestratorSession(session: composition.session);
    final socket = await relayServer.nextClient();
    final messages = StreamIterator<dynamic>(socket);
    expect(await messages.moveNext(), isTrue);
    expect(jsonDecodeMap(messages.current as String)["type"], "auth");

    return _ConcurrencyHarness._(
      plugin: plugin,
      composition: composition,
      runFuture: running.stopped,
      relayServer: relayServer,
      database: database,
      lifecycleService: lifecycleService,
      httpClient: httpClient,
      runtime: runtime,
      relayClient: relayClient,
      socket: socket,
      messages: messages,
    );
  }

  Future<void> insertSession({required String sessionId}) {
    return insertTestSession(
      db: database,
      sessionId: sessionId,
      backendSessionId: "backend-$sessionId",
      pluginId: plugin.id,
      projectId: "/repo",
      isDedicated: false,
      createdAt: 1,
      worktreePath: null,
      baseBranch: null,
      baseCommit: null,
      agent: null,
      agentModel: null,
    );
  }

  /// Sends a messages request whose plugin read blocks until the returned gate completes.
  Future<Completer<void>> stallMessagesRequest({
    required int connId,
    required SessionEncryptor encryptor,
    required String sessionId,
  }) async {
    final routeStarted = Completer<void>();
    final routeGate = Completer<void>();
    plugin
      ..messagesStarted = routeStarted
      ..messagesDelay = routeGate.future;
    await sendEncrypted(
      connId: connId,
      encryptor: encryptor,
      message: RelayMessage.request(
        id: "stale-request",
        method: "POST",
        path: "/session/messages",
        headers: const {},
        body: jsonEncode(SessionIdRequest(sessionId: sessionId).toJson()),
      ),
    );
    await routeStarted.future.timeout(const Duration(seconds: 2));
    return routeGate;
  }

  /// Round-trips a health request and proves it was the only send since [attemptsBefore].
  Future<void> expectOnlyFreshHealthResponse({
    required int connId,
    required SessionEncryptor encryptor,
    required int attemptsBefore,
  }) async {
    await sendEncrypted(
      connId: connId,
      encryptor: encryptor,
      message: const RelayMessage.request(
        id: "fresh-health",
        method: "GET",
        path: "/global/health",
        headers: {},
        body: null,
      ),
    );
    final health = await nextResponse(connId: connId, encryptor: encryptor, requestId: "fresh-health");

    expect(health.status, 200);
    expect(relayClient.sendAttempts.length, attemptsBefore + 1, reason: "the stale route response must not be sent");
  }

  Future<SessionEncryptor> activatePhone({required int connId}) async {
    final crypto = RelayCryptoService();
    final phoneKeyPair = await crypto.generateKeyPair();
    final phonePublicKey = await phoneKeyPair.extractPublicKey();
    _sendPayload(
      connId: connId,
      payload: utf8.encode(
        jsonEncode(
          RelayMessage.keyExchange(
            publicKey: base64Url.encode(phonePublicKey.bytes).replaceAll("=", ""),
            deviceKey: null,
            signature: null,
          ).toJson(),
        ),
      ),
    );

    final response = await _nextPayload(connId: connId);
    final bridgePublicKey = SimplePublicKey(response.sublist(0, 32), type: KeyPairType.x25519);
    final secret = await crypto.deriveSharedSecret(phoneKeyPair, peerPublicKey: bridgePublicKey);
    final keyExchangeEncryptor = crypto.createSessionEncryptor(await crypto.deriveEncryptionKey(secret));
    final readyBytes = await unframe(response.sublist(32), encryptor: keyExchangeEncryptor);
    final ready = RelayMessage.fromJson(jsonDecodeMap(utf8.decode(readyBytes))) as RelayReady;
    final roomKey = SecretKey(base64Url.decode(base64Url.normalize(ready.roomKey)));
    return crypto.createSessionEncryptor(roomKey);
  }

  void disconnectPhone({required int connId}) {
    _socket.add(jsonEncode({"type": "phone_disconnected", "connId": connId}));
  }

  Future<void> resumePhone({required int connId, required SessionEncryptor encryptor}) async {
    await sendEncrypted(
      connId: connId,
      encryptor: encryptor,
      message: const RelayMessage.resume(),
    );
    final response = await _nextPayload(connId: connId);
    final decrypted = await unframe(response, encryptor: encryptor);
    expect(
      RelayMessage.fromJson(jsonDecodeMap(utf8.decode(decrypted))),
      isA<RelayResumeAck>(),
    );
  }

  Future<void> sendEncrypted({
    required int connId,
    required SessionEncryptor encryptor,
    required RelayMessage message,
  }) async {
    final payload = await frame(
      utf8.encode(jsonEncode(message.toJson())),
      encryptor: encryptor,
    );
    _sendPayload(connId: connId, payload: payload);
  }

  Future<List<int>> nextPlaintext({required int connId, required SessionEncryptor encryptor}) async {
    return await unframe(await _nextPayload(connId: connId), encryptor: encryptor);
  }

  Future<RelayResponse> nextResponse({
    required int connId,
    required SessionEncryptor encryptor,
    required String requestId,
  }) async {
    while (true) {
      final payload = await _nextPayload(connId: connId);
      final decrypted = await unframe(payload, encryptor: encryptor);
      final message = RelayMessage.fromJson(jsonDecodeMap(utf8.decode(decrypted)));
      if (message case final RelayResponse response when response.id == requestId) {
        return response;
      }
    }
  }

  Future<void> reconnectRelay() async {
    await _socket.close();
    await _messages.cancel();
    _socket = await relayServer.nextClient().timeout(const Duration(seconds: 5));
    _messages = StreamIterator<dynamic>(_socket);
    expect(await _messages.moveNext(), isTrue);
    expect(jsonDecodeMap(_messages.current as String)["type"], "auth");
  }

  void _sendPayload({required int connId, required List<int> payload}) {
    _socket.add(<int>[connId >> 8, connId & 0xFF, ...payload]);
  }

  Future<List<int>> _nextPayload({required int connId}) async {
    while (await _messages.moveNext().timeout(const Duration(seconds: 5))) {
      final message = _messages.current;
      if (message is! List<int> || message.length < 2) continue;
      final messageConnId = message[0] << 8 | message[1];
      if (messageConnId == connId) return message.sublist(2);
    }
    throw StateError("relay closed before a payload for connId $connId");
  }

  Future<void> close() async {
    await composition.session.cancel();
    await runFuture.timeout(const Duration(seconds: 10));
    await _messages.cancel();
    await runtime.close();
    await lifecycleService.dispose();
    httpClient.close();
    await plugin.closeEvents();
    await relayServer.close();
  }
}

class _BlockingMessagesPlugin() extends FakeBridgePlugin {
  Completer<void>? messagesStarted;
  Future<void>? messagesDelay;

  @override
  Future<List<PluginMessageWithParts>> getSessionMessages(String sessionId) async {
    final started = messagesStarted;
    if (started != null && !started.isCompleted) started.complete();
    final delay = messagesDelay;
    if (delay != null) await delay;
    return await super.getSessionMessages(sessionId);
  }
}

class _RecordingRelayClient({
  required super.relayURL,
  required super.accessTokenProvider,
  required super.bridgeIdProvider,
}) extends RelayClient {
  final List<({RelayConnection connection, int connId})> sendAttempts = [];
  int sendCount = 0;

  @override
  RelaySendOutcome sendIfCurrent({
    required RelayConnection connection,
    required int connID,
    required Uint8List payload,
  }) {
    sendAttempts.add((connection: connection, connId: connID));
    final outcome = super.sendIfCurrent(
      connection: connection,
      connID: connID,
      payload: payload,
    );
    if (outcome == RelaySendOutcome.sent) sendCount++;
    return outcome;
  }
}
