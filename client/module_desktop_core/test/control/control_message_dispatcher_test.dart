import "dart:async";
import "dart:convert";
import "dart:io";

import "package:mocktail/mocktail.dart";
import "package:sesori_dart_core/sesori_dart_core.dart";
import "package:sesori_desktop_core/sesori_desktop_core.dart";
import "package:sesori_shared/sesori_shared.dart";
import "package:test/test.dart";

import "../support/bridge_id_storage.dart";

class _MockAuthTokenProvider() extends Mock implements AuthTokenProvider;

class _MockAuthSession() extends Mock implements AuthSession;

class _MockDesktopUpdateService() extends Mock implements DesktopUpdateService;

class _MockHostedBridgeIdentityKeyService() extends Mock implements HostedBridgeIdentityKeyService;

const AuthUser _user = AuthUser(
  id: "account-a",
  provider: AuthProvider.github,
  providerUserId: "github-a",
  providerUsername: "account-a",
  email: null,
);

void main() {
  late ControlChannelServer server;
  late _MockAuthTokenProvider tokenProvider;
  late _MockAuthSession authSession;
  late MemoryBridgeIdStorage bridgeIdStorage;
  late BridgeStatusTracker statusTracker;
  late BridgePromptTracker promptTracker;
  late _MockDesktopUpdateService updateService;
  late _MockHostedBridgeIdentityKeyService identityKeyService;
  late DesktopRestartImpactService restartImpactService;
  late ControlMessageDispatcher dispatcher;

  setUp(() async {
    server = ControlChannelServer();
    await server.start();
    tokenProvider = _MockAuthTokenProvider();
    authSession = _MockAuthSession();
    when(() => authSession.currentState).thenReturn(const AuthState.authenticated(user: _user));
    bridgeIdStorage = MemoryBridgeIdStorage();
    statusTracker = BridgeStatusTracker(bridgeIdStorage: bridgeIdStorage);
    promptTracker = BridgePromptTracker();
    updateService = _MockDesktopUpdateService();
    identityKeyService = _MockHostedBridgeIdentityKeyService();
    when(
      () => identityKeyService.syncIdentityKey(
        bridgeId: any(named: "bridgeId"),
        identityKey: any(named: "identityKey"),
      ),
    ).thenAnswer((_) async {});
    restartImpactService = DesktopRestartImpactService(
      controlCommands: ControlCommandRepository(api: ControlChannelApi(server: server)),
      drafts: _MockComposerDraftRepository(),
    );
    dispatcher = ControlMessageDispatcher(
      server: server,
      tokenProvider: tokenProvider,
      authSession: authSession,
      statusTracker: statusTracker,
      promptTracker: promptTracker,
      updateService: updateService,
      controlCommands: ControlCommandRepository(api: ControlChannelApi(server: server)),
      identityKeyService: identityKeyService,
      restartImpactService: restartImpactService,
    );
    await dispatcher.start();
    addTearDown(() async {
      await dispatcher.dispose();
      await server.dispose();
      await statusTracker.dispose();
      promptTracker.dispose();
    });
  });

  Future<WebSocket> connectHelper() async {
    final WebSocket helper = await WebSocket.connect(
      server.url.toString(),
      headers: <String, dynamic>{"Authorization": "Bearer ${server.secret}"},
    );
    addTearDown(helper.close);
    await statusTracker.statusStream.firstWhere((status) => status.helperOnline);
    return helper;
  }

  void sendFromHelper(WebSocket helper, ControlMessage message) {
    helper.add(jsonEncode(message.toJson()));
  }

  test("answers token_request with an id-correlated token_response", () async {
    when(() => tokenProvider.getFreshAccessToken(forceRefresh: false)).thenAnswer((_) async => "jwt-1");
    final WebSocket helper = await connectHelper();
    final Future<Object?> reply = helper.first;

    sendFromHelper(helper, const ControlMessage.tokenRequest(id: "42"));

    final Map<String, dynamic> decoded = jsonDecodeMap(await reply as String? ?? "");
    final ControlMessage response = ControlMessage.fromJson(decoded);
    expect(response, const ControlMessage.tokenResponse(id: "42", accessToken: "jwt-1"));
  });

  test("forwards forceRefresh to the token seam", () async {
    when(() => tokenProvider.getFreshAccessToken(forceRefresh: true)).thenAnswer((_) async => "jwt-2");
    final WebSocket helper = await connectHelper();
    final Future<Object?> reply = helper.first;

    sendFromHelper(helper, const ControlMessage.tokenRequest(id: "43", forceRefresh: true));

    await reply;
    verify(() => tokenProvider.getFreshAccessToken(forceRefresh: true)).called(1);
  });

  test("a signed-out session answers with a null accessToken", () async {
    when(() => authSession.currentState).thenReturn(const AuthState.unauthenticated());
    when(() => tokenProvider.getFreshAccessToken(forceRefresh: false)).thenAnswer((_) async => null);
    final WebSocket helper = await connectHelper();
    final Future<Object?> reply = helper.first;

    sendFromHelper(helper, const ControlMessage.tokenRequest(id: "44"));

    final ControlMessage response = ControlMessage.fromJson(jsonDecodeMap(await reply as String? ?? ""));
    expect(response, const ControlMessage.tokenResponse(id: "44", accessToken: null));
  });

  test("a throwing token seam retains the authenticated session and asks the helper to retry", () async {
    when(() => tokenProvider.getFreshAccessToken(forceRefresh: false)).thenThrow(StateError("refresh broke"));
    final WebSocket helper = await connectHelper();
    final Future<Object?> reply = helper.first;

    sendFromHelper(helper, const ControlMessage.tokenRequest(id: "45"));

    final ControlMessage response = ControlMessage.fromJson(jsonDecodeMap(await reply as String? ?? ""));
    expect(response, const ControlMessage.tokenRetryLater(id: "45"));
  });

  test("a null refresh while still signed in asks the helper to retry", () async {
    when(() => tokenProvider.getFreshAccessToken(forceRefresh: false)).thenAnswer((_) async => null);
    final WebSocket helper = await connectHelper();
    final Future<Object?> reply = helper.first;
    sendFromHelper(helper, const ControlMessage.tokenRequest(id: "offline"));
    final ControlMessage response = ControlMessage.fromJson(jsonDecodeMap(await reply as String? ?? ""));
    expect(response, const ControlMessage.tokenRetryLater(id: "offline"));
  });

  test("status frames land in the status tracker", () async {
    final WebSocket helper = await connectHelper();

    sendFromHelper(
      helper,
      const ControlMessage.status(
        startup: ControlStartupState.ready,
        relay: ControlRelayConnectionState.connected,
        unhealthyPlugins: [],
        activeSessionCount: 2,
      ),
    );
    await statusTracker.statusStream.firstWhere(
      (status) => status.relay == ControlRelayConnectionState.connected,
    );

    expect(statusTracker.status.unhealthyPlugins, isEmpty);
    expect(statusTracker.status.activeSessionCount, 2);
  });

  test("registered frames record the bridge id", () async {
    final WebSocket helper = await connectHelper();

    sendFromHelper(helper, const ControlMessage.registered(bridgeId: "bridge-9", identityKey: "key-9"));
    await statusTracker.statusStream.firstWhere((status) => status.bridgeId != null);
    await pumpEventQueue();

    expect(statusTracker.status.bridgeId, "bridge-9");
    expect(bridgeIdStorage.registration?.bridgeId, "bridge-9");
    expect(bridgeIdStorage.registration?.accountId, "account-a");
    expect(statusTracker.registeredBridge?.accountId, "account-a");
  });

  test("a registered identity key goes to the key directory", () async {
    final WebSocket helper = await connectHelper();

    sendFromHelper(helper, const ControlMessage.registered(bridgeId: "bridge-9", identityKey: "key-9"));
    await statusTracker.statusStream.firstWhere((status) => status.bridgeId != null);
    await pumpEventQueue();

    verify(() => identityKeyService.syncIdentityKey(bridgeId: "bridge-9", identityKey: "key-9")).called(1);
  });

  test("does not persist a registration when no account is authenticated", () async {
    when(() => authSession.currentState).thenReturn(const AuthState.unauthenticated());
    final WebSocket helper = await connectHelper();

    sendFromHelper(helper, const ControlMessage.registered(bridgeId: "unowned-bridge", identityKey: "key-x"));
    await pumpEventQueue(times: 2);

    expect(statusTracker.status.bridgeId, isNull);
    expect(bridgeIdStorage.registration, isNull);
    verifyNever(
      () => identityKeyService.syncIdentityKey(
        bridgeId: any(named: "bridgeId"),
        identityKey: any(named: "identityKey"),
      ),
    );
  });

  test("prompt requests land in the prompt tracker", () async {
    final WebSocket helper = await connectHelper();
    const ControlMessage prompt = ControlMessage.promptRequest(id: "p1", message: "Replace?");

    sendFromHelper(helper, prompt);
    await promptTracker.promptsStream.firstWhere((prompts) => prompts.isNotEmpty);

    expect(promptTracker.prompts.single.id, "p1");
  });

  test("what a restart stops is asked over the channel, and a gone helper can't say", () async {
    expect(await restartImpactService.read(), isNull);

    final WebSocket helper = await connectHelper();
    helper.listen((frame) {
      if (frame is! String) return;
      if (ControlMessage.fromJson(jsonDecodeMap(frame)) case ControlRestartImpactRequest(:final id)) {
        sendFromHelper(helper, const ControlMessage.restartImpactResponse(id: "stale", wait: null));
        sendFromHelper(helper, ControlMessage.restartImpactResponse(id: id, wait: _wait));
      }
    });
    expect(await restartImpactService.read(), _wait);
  });

  test("restart_to_update asks the update service for a remote restart", () async {
    final WebSocket helper = await connectHelper();

    sendFromHelper(helper, const ControlMessage.restartToUpdate());
    sendFromHelper(helper, const ControlMessage.registered(bridgeId: "after-restart", identityKey: "key-x"));
    await statusTracker.statusStream.firstWhere((status) => status.bridgeId != null);

    verify(() => updateService.requestRemoteRestart()).called(1);
  });

  test("check_for_updates sends a ready update's availability before the answer", () async {
    when(() => updateService.checkForRemote()).thenAnswer((_) async => DesktopUpdateCheckResult.ready);
    when(
      () => updateService.currentState,
    ).thenReturn(const DesktopUpdateReady(version: "2.1.0", internalBuildNumber: null));
    final WebSocket helper = await connectHelper();
    final Future<List<Object?>> replies = helper.take(2).toList();

    sendFromHelper(helper, const ControlMessage.checkForUpdates());

    final List<ControlMessage> messages = [
      for (final Object? frame in await replies) ControlMessage.fromJson(jsonDecodeMap(frame as String? ?? "")),
    ];
    expect(messages, const [
      ControlMessage.updateAvailability(
        ready: DesktopUpdateVersion(version: "2.1.0", internalBuildNumber: null),
      ),
      ControlMessage.updateCheckFinished(result: DesktopUpdateCheckResult.ready),
    ]);
  });

  test("check_for_updates answers a non-ready result alone", () async {
    when(
      () => updateService.checkForRemote(),
    ).thenAnswer((_) async => DesktopUpdateCheckResult.needsAuthorization);
    when(() => updateService.currentState).thenReturn(const DesktopUpdateIdle());
    final WebSocket helper = await connectHelper();
    final Future<Object?> reply = helper.first;

    sendFromHelper(helper, const ControlMessage.checkForUpdates());

    expect(
      ControlMessage.fromJson(jsonDecodeMap(await reply as String? ?? "")),
      const ControlMessage.updateCheckFinished(result: DesktopUpdateCheckResult.needsAuthorization),
    );
  });

  test("an undecodable frame is skipped and the pipeline keeps working", () async {
    final WebSocket helper = await connectHelper();

    helper.add("not json at all");
    sendFromHelper(helper, const ControlMessage.registered(bridgeId: "after-garbage", identityKey: "key-x"));
    await statusTracker.statusStream.firstWhere((status) => status.bridgeId != null);

    expect(statusTracker.status.bridgeId, "after-garbage");
  });

  test("GUI-direction variants are ignored without crashing", () async {
    final WebSocket helper = await connectHelper();

    sendFromHelper(helper, const ControlMessage.tokenResponse(id: "unexpected", accessToken: "x"));
    sendFromHelper(helper, const ControlMessage.promptResponse(id: "unexpected", accepted: true));
    sendFromHelper(helper, const ControlMessage.shutdown());
    sendFromHelper(helper, const ControlMessage.unregisterAndExit());
    sendFromHelper(helper, const ControlMessage.updateAvailability(ready: null));
    sendFromHelper(helper, const ControlMessage.updateCheckFinished(result: DesktopUpdateCheckResult.upToDate));
    sendFromHelper(helper, const ControlMessage.registered(bridgeId: "still-alive", identityKey: "key-x"));
    await statusTracker.statusStream.firstWhere((status) => status.bridgeId != null);

    expect(statusTracker.status.bridgeId, "still-alive");
  });

  test("a token reply is dropped when its requesting connection is gone", () async {
    final Completer<String?> slowRefresh = Completer<String?>();
    when(() => tokenProvider.getFreshAccessToken(forceRefresh: false)).thenAnswer((_) => slowRefresh.future);
    final WebSocket first = await connectHelper();
    sendFromHelper(first, const ControlMessage.tokenRequest(id: "stale-1"));
    // Give the dispatcher time to start the (blocked) refresh.
    await pumpEventQueue();

    await first.close();
    await statusTracker.statusStream.firstWhere((status) => !status.helperOnline);
    final WebSocket second = await connectHelper();
    final List<Object?> received = <Object?>[];
    final StreamSubscription<Object?> subscription = second.listen(received.add);
    addTearDown(subscription.cancel);

    // The refresh started for the FIRST connection completes only now.
    slowRefresh.complete("stale-bearer");
    await Future<void>.delayed(const Duration(milliseconds: 200));

    // The stale bearer must never cross onto the new connection.
    expect(received, isEmpty);
  });

  test("helper connect/disconnect drive the trackers and clear prompts", () async {
    final WebSocket helper = await connectHelper();
    sendFromHelper(helper, const ControlMessage.promptRequest(id: "p2", message: null));
    await promptTracker.promptsStream.firstWhere((prompts) => prompts.isNotEmpty);
    expect(statusTracker.status.helperOnline, isTrue);

    await helper.close();
    await statusTracker.statusStream.firstWhere((status) => !status.helperOnline);

    expect(promptTracker.prompts, isEmpty);
  });
}

const _wait = RestartWait(impact: _impact, sessionCount: 1, quietPluginIds: [], activityUnavailable: false);

const _impact = RestartImpact(
  commandCount: 1,
  commandNames: ["npm run dev"],
  subAgentCount: 0,
  subAgentsResumable: true,
  requestCount: 0,
  secretCount: 0,
  scheduledJobCount: 0,
  scheduledJobNames: [],
  unseenPluginIds: [],
  agentTurnRunning: false,
);

class _MockComposerDraftRepository() extends Mock implements ComposerDraftRepository;
