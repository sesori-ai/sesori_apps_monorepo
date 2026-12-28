import "dart:async";
import "dart:convert";
import "dart:io";
import "dart:math";

import "package:http/http.dart" as http;
import "package:rxdart/rxdart.dart";
import "package:sesori_bridge/src/api/database/database.dart";
import "package:sesori_bridge/src/auth/access_token_provider.dart";
import "package:sesori_bridge/src/auth/token_refresh_exception.dart";
import "package:sesori_bridge/src/auth/token_refresher.dart";
import "package:sesori_bridge/src/foundation/process_runner.dart";
import "package:sesori_bridge/src/foundation/relay_client.dart";
import "package:sesori_bridge/src/models/bridge_config.dart";
import "package:sesori_bridge/src/orchestrator.dart";
import "package:sesori_bridge/src/repositories/sesori_mcp_grant_repository.dart";
import "package:sesori_bridge/src/services/bridge_startup_retry_service.dart";
import "package:sesori_bridge/src/services/permission_approval_retry_service.dart";
import "package:sesori_bridge/src/services/plugin_lifecycle_service.dart";
import "package:sesori_plugin_interface/sesori_plugin_interface.dart" show ServerClock;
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
  group("OrchestratorSession token re-auth", () {
    test("a token update whose identity cannot be parsed re-authenticates the relay", () async {
      final authority = _ScriptedTokenAuthority("token-1");
      final harness = await _ReauthHarness.start(authority: authority);
      addTearDown(harness.close);

      final firstSocket = await harness.relayServer.nextClient();
      final firstAuth = await _firstTextMessage(firstSocket);
      expect(firstAuth["token"], equals("token-1"));

      // A changed token that is not a parseable JWT (opaque test tokens here)
      // cannot prove the rotation kept the same identity, so the orchestrator
      // must conservatively drop and reconnect on the new token.
      authority.emit("token-2");

      final secondSocket = await harness.relayServer.nextClient();
      final secondAuth = await _firstTextMessage(secondSocket);
      expect(secondAuth["token"], equals("token-2"), reason: "relay re-authenticated on the new token");
    });

    test("a same-user token rotation does not drop the relay connection", () async {
      final initialToken = _jwt(userId: "user-1", seq: 1);
      final authority = _ScriptedTokenAuthority(initialToken);
      final harness = await _ReauthHarness.start(authority: authority);
      addTearDown(harness.close);

      final firstSocket = await harness.relayServer.nextClient();
      final firstAuth = await _firstTextMessage(firstSocket);
      expect(firstAuth["token"], equals(initialToken));

      // A routine refresh mints a DIFFERENT token for the SAME user (rotated
      // exp/signature) — e.g. TokenService refreshing near expiry during session
      // metadata generation. The relay validates the JWT once at connect and
      // never re-checks it, so the live socket must stay up.
      authority.emit(_jwt(userId: "user-1", seq: 2));

      // With the fast injected backoff the loop would have reconnected within
      // ~50ms if a rotation wrongly dropped the socket; 250ms is several
      // iterations of headroom.
      await Future<void>.delayed(const Duration(milliseconds: 250));
      expect(
        harness.relayServer.acceptedClientCount,
        equals(1),
        reason: "same-identity rotation must not re-auth",
      );
    });

    test("a token for a different user re-authenticates the relay", () async {
      final authority = _ScriptedTokenAuthority(_jwt(userId: "user-1", seq: 1));
      final harness = await _ReauthHarness.start(authority: authority);
      addTearDown(harness.close);

      final firstSocket = await harness.relayServer.nextClient();
      await _firstTextMessage(firstSocket);

      // Account switch: the pushed token belongs to a different user, so the
      // socket's authenticated identity is stale — drop and reconnect.
      final switchedToken = _jwt(userId: "user-2", seq: 2);
      authority.emit(switchedToken);

      final secondSocket = await harness.relayServer.nextClient();
      final secondAuth = await _firstTextMessage(secondSocket);
      expect(secondAuth["token"], equals(switchedToken), reason: "relay re-authenticated as the new user");
    });

    test("a routine pull re-emitting the same token does not drop the connection", () async {
      final authority = _ScriptedTokenAuthority("token-1");
      final harness = await _ReauthHarness.start(authority: authority);
      addTearDown(harness.close);

      final firstSocket = await harness.relayServer.nextClient();
      await _firstTextMessage(firstSocket);

      // A routine pull (e.g. metadata generation) re-emits the SAME token value
      // the socket already authenticated with. This must NOT re-auth/flap the
      // live connection.
      authority.emit("token-1");
      await Future<void>.delayed(const Duration(milliseconds: 250));
      expect(harness.relayServer.acceptedClientCount, equals(1), reason: "unchanged token must not re-auth");
    });

    test("a relay drop while signed out does not reconnect with a stale token", () async {
      final authority = _ScriptedTokenAuthority("token-1");
      final harness = await _ReauthHarness.start(authority: authority);
      addTearDown(harness.close);

      final firstSocket = await harness.relayServer.nextClient();
      await _firstTextMessage(firstSocket);

      // Sign out: the next force-refresh (the reconnect pre-pull) fails, so the
      // reconnect must be deferred — the relay must NOT re-auth from the stale
      // cached token.
      authority.failRefresh = true;
      await firstSocket.close();

      // Give the reconnect loop several fast backoff iterations; none should
      // connect. A broken implementation would attempt within ~50ms.
      await Future<void>.delayed(const Duration(milliseconds: 300));
      expect(harness.relayServer.acceptedClientCount, equals(1), reason: "no reconnect while signed out");

      // Signing back in lets the deferred reconnect proceed.
      authority
        ..failRefresh = false
        ..current = "token-restored";
      final secondSocket = await harness.relayServer.nextClient(timeout: const Duration(seconds: 10));
      final secondAuth = await _firstTextMessage(secondSocket);
      expect(secondAuth["token"], equals("token-restored"));
    });

    test("a transient refresh failure still reconnects with the cached token", () async {
      final authority = _ScriptedTokenAuthority("token-1");
      final harness = await _ReauthHarness.start(authority: authority);
      addTearDown(harness.close);

      final firstSocket = await harness.relayServer.nextClient();
      await _firstTextMessage(firstSocket);

      // The refresher fails transiently (not a typed unavailable / sign-out), as
      // a standalone TokenService would when its auth-refresh endpoint is down
      // but the cached JWT is still valid. The reconnect must still proceed using
      // the cached token rather than deferring.
      authority.transientFailRefresh = true;
      await firstSocket.close();

      final secondSocket = await harness.relayServer.nextClient(timeout: const Duration(seconds: 10));
      final secondAuth = await _firstTextMessage(secondSocket);
      expect(secondAuth["token"], equals("token-1"), reason: "reconnect uses the cached token");
    });

    test("a token update racing a bridgeRevoked close still re-registers fresh", () async {
      final authority = _ScriptedTokenAuthority("token-1");
      final harness = await _ReauthHarness.start(authority: authority);
      addTearDown(harness.close);

      final firstSocket = await harness.relayServer.nextClient();
      await _firstTextMessage(firstSocket);
      expect(harness.registrationRepository.registeredBridgeIds, equals(<String?>[null]));

      // The relay revokes this bridge, then a token update is pushed after the
      // socket has closed but (typically) before the read loop has observed the
      // termination — the window the live re-auth guard protects. The re-auth
      // must NOT discard the channel (which would erase the bridgeRevoked close
      // code and make the bridge retry with the revoked id); the reconnect must
      // observe the revoked code and re-register fresh.
      harness.registrationRepository.nextBridgeId = "br_revoked-fresh";
      await firstSocket.close(RelayCloseCodes.bridgeRevoked);
      // Let the client observe the close (closeCode latches) before the push, so
      // the guard sees a non-null close code.
      await Future<void>.delayed(const Duration(milliseconds: 200));
      authority.emit("token-2");

      final secondSocket = await harness.relayServer.nextClient(timeout: const Duration(seconds: 10));
      final secondAuth = await _firstTextMessage(secondSocket);

      // A second registration ran (the revoked path), both posting bridgeId=null
      // (never the revoked id), and the new socket authenticates with the fresh id.
      expect(harness.registrationRepository.registeredBridgeIds.length, greaterThanOrEqualTo(2));
      expect(harness.registrationRepository.registeredBridgeIds, everyElement(isNull));
      expect(secondAuth["bridgeId"], equals("br_revoked-fresh"));
    });

    test("a rejected refresh token stops the session instead of reconnecting", () async {
      final authority = _ScriptedTokenAuthority("token-1");
      final harness = await _ReauthHarness.start(authority: authority);
      addTearDown(harness.close);

      final firstSocket = await harness.relayServer.nextClient();
      await _firstTextMessage(firstSocket);

      // The auth server answers 401 for an expired or revoked refresh token.
      // Reconnecting with the cached token would only get the relay's
      // auth-failure close and retry the refresh every backoff, so the session
      // must end with the rejection after a single refresh attempt.
      authority.rejectRefresh = true;
      await firstSocket.close();

      await expectLater(
        harness.runFuture.timeout(const Duration(seconds: 10)),
        throwsA(isA<TokenRefreshException>().having((e) => e.statusCode, "statusCode", 401)),
      );
      expect(authority.forcedRefreshCount, equals(1), reason: "a rejected refresh is never retried");
      expect(harness.relayServer.acceptedClientCount, equals(1), reason: "no reconnect after the rejection");
    });

    test("a refresh failure with no cached token does not reconnect", () async {
      final authority = _ScriptedTokenAuthority("token-1");
      final harness = await _ReauthHarness.start(authority: authority);
      addTearDown(harness.close);

      final firstSocket = await harness.relayServer.nextClient();
      await _firstTextMessage(firstSocket);

      // The refresh fails for a non-unavailable reason, but there is also no
      // usable cached token (e.g. the token store was deleted on logout). There
      // is nothing safe to reconnect with, so the reconnect must be deferred.
      authority
        ..transientFailRefresh = true
        ..cachedTokenAvailable = false;
      await firstSocket.close();

      await Future<void>.delayed(const Duration(milliseconds: 300));
      expect(harness.relayServer.acceptedClientCount, equals(1), reason: "no reconnect without a safe token");

      // Once a token is available again the deferred reconnect proceeds.
      authority
        ..transientFailRefresh = false
        ..cachedTokenAvailable = true
        ..current = "token-recovered";
      final secondSocket = await harness.relayServer.nextClient(timeout: const Duration(seconds: 10));
      final secondAuth = await _firstTextMessage(secondSocket);
      expect(secondAuth["token"], equals("token-recovered"));
    });
  });
}

Future<Map<String, dynamic>> _firstTextMessage(WebSocket socket) async {
  final message = await socket.firstWhere((dynamic data) => data is String).timeout(const Duration(seconds: 5));
  return jsonDecodeMap(message as String);
}

/// Crafts an unsigned JWT carrying a `userId` claim. [seq] varies the payload
/// and signature placeholder so two tokens for the same user still compare
/// unequal as strings — mirroring a real rotation where exp and signature
/// change while the identity stays put. The identity gate only decodes the
/// payload segment, so the fake header/signature are irrelevant.
String _jwt({required String userId, required int seq}) {
  final payload = base64Url.encode(utf8.encode(jsonEncode({"userId": userId, "seq": seq}))).replaceAll("=", "");
  return "header.$payload.sig-$seq";
}

/// A controllable stand-in for [ControlChannelTokenService]: it is both the
/// access-token provider (sync getter + replayed stream) and the refresher used
/// by the reconnect pre-pull. Tests drive successful token pulls via [emit] and simulate a
/// signed-out GUI via [failRefresh].
class _ScriptedTokenAuthority(var String current) implements AccessTokenProvider, TokenRefresher {
  final BehaviorSubject<String> _subject = BehaviorSubject<String>.seeded(current);
  bool failRefresh = false;
  bool transientFailRefresh = false;
  bool rejectRefresh = false;
  int forcedRefreshCount = 0;
  // When false, the synchronous getter throws — mirroring a service whose cache
  // is empty or sign-out-invalidated (no safe token to reconnect with).
  bool cachedTokenAvailable = true;

  /// Emits a new token, mirroring the service caching a successful pull.
  void emit(String token) {
    current = token;
    _subject.add(token);
  }

  @override
  String get accessToken {
    if (!cachedTokenAvailable) {
      throw StateError("no cached token");
    }
    return current;
  }

  @override
  ValueStream<String> get tokenStream => _subject.stream;

  @override
  Future<String> getAccessToken({bool forceRefresh = false}) async {
    if (forceRefresh) forcedRefreshCount++;
    if (rejectRefresh) {
      // Mirror a standalone TokenService whose refresh token the auth server
      // rejected (expired or revoked).
      throw const TokenRefreshException(reason: "Token refresh failed with status 401", statusCode: 401);
    }
    if (failRefresh) {
      // Mirror the supervised service: a signed-out / mid-login GUI surfaces a
      // typed unavailable failure (the orchestrator defers reconnect on this).
      throw const ControlTokenUnavailableException(reason: "signed out");
    }
    if (transientFailRefresh) {
      // Mirror a standalone TokenService whose auth-refresh endpoint is
      // transiently down while a valid cached token is still on hand. The
      // orchestrator must reconnect with the cached token rather than defer.
      throw const _TransientRefreshException();
    }
    return current;
  }

  Future<void> dispose() => _subject.close();
}

class const _TransientRefreshException() implements Exception;

/// A fast ordinary reconnect backoff so re-auth scenarios run in tens of
/// milliseconds instead of waiting out the production 1s initial backoff.
const ReconnectBackoffPolicy _fastOrdinaryBackoff = ReconnectBackoffPolicy(
  ordinaryInitial: Duration(milliseconds: 50),
  ordinaryMax: Duration(seconds: 1),
  takeoverInitial: Duration(minutes: 2),
  takeoverMax: Duration(minutes: 5),
);

class _ReauthHarness._({
  required final OrchestratorSession session,
  required final Future<void> runFuture,
  required final _CountingRelayServer relayServer,
  required final AppDatabase database,
  required final _ScriptedTokenAuthority authority,
  required final FakeBridgeRegistrationRepository registrationRepository,
  required final PluginLifecycleService lifecycleService,
  required final http.Client httpClient,
}) {
  static Future<_ReauthHarness> start({
    required _ScriptedTokenAuthority authority,
    ReconnectBackoffPolicy backoffPolicy = _fastOrdinaryBackoff,
  }) async {
    final relayServer = await _CountingRelayServer.start();
    final database = createTestDatabase();
    final plugin = FakeBridgePlugin();
    final registrationRepository = FakeBridgeRegistrationRepository()..nextBridgeId = "br_initial";
    final lifecycleService = await createSinglePluginLifecycleService(plugin: plugin);
    final httpClient = http.Client();
    // One registration service feeds both the orchestrator and the relay client's
    // bridge-id provider, mirroring production — so the auth message reflects the
    // id the revoked path re-registers.
    final registrationService = createFakeBridgeRegistrationService(repository: registrationRepository);

    final testChatHistory = createTestChatHistory();
    final orchestrator = Orchestrator(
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
      client: RelayClient(
        relayURL: "ws://127.0.0.1:${relayServer.port}",
        accessTokenProvider: authority,
        bridgeIdProvider: registrationService,
      ),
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
      accessTokenProvider: authority,
      tokenRefresher: authority,
      bridgeRegistrationService: registrationService,
      identityKeyPair: await RelayCryptoService().generateIdentityKeyPair(),
      deviceKeyDirectory: FakeDeviceKeyDirectoryRepository(),
      failureReporter: FakeFailureReporter(),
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
      reconnectBackoff: backoffPolicy,
      permissionRetryDelays: PermissionApprovalRetryService.defaultRetryDelays,
    );

    final session = orchestrator.create().session;
    final running = await startTestOrchestratorSession(session: session);
    final runFuture = running.stopped;

    return _ReauthHarness._(
      session: session,
      runFuture: runFuture,
      relayServer: relayServer,
      database: database,
      authority: authority,
      registrationRepository: registrationRepository,
      lifecycleService: lifecycleService,
      httpClient: httpClient,
    );
  }

  Future<void> close() async {
    await session.cancel();
    try {
      await runFuture.timeout(const Duration(seconds: 10));
    } on Object {
      // The lifecycle may have already completed.
    }
    await lifecycleService.dispose();
    httpClient.close();
    await authority.dispose();
    await database.close();
    await relayServer.close();
  }
}

/// Thin pass-through over [TestRelayServer]. Reconnect assertions read
/// [acceptedClientCount], which the server increments when it ACCEPTS a socket
/// (not when a test consumes one), so a spurious reconnect that sits buffered is
/// still observed by a "no reconnect" assertion.
class _CountingRelayServer._(final TestRelayServer _inner) {
  static Future<_CountingRelayServer> start() async {
    return _CountingRelayServer._(await TestRelayServer.start());
  }

  int get port => _inner.port;

  int get acceptedClientCount => _inner.acceptedClientCount;

  Future<WebSocket> nextClient({Duration timeout = const Duration(seconds: 5)}) async {
    return await _inner.nextClient().timeout(timeout);
  }

  Future<void> close() => _inner.close();
}
