import "dart:async";
import "dart:typed_data";

import "package:mocktail/mocktail.dart";
import "package:rxdart/rxdart.dart";
import "package:sesori_dart_core/sesori_dart_core.dart";
import "package:sesori_persistence/sesori_persistence.dart";
import "package:sesori_shared/sesori_shared.dart";
import "package:test/test.dart";

import "../../helpers/test_helpers.dart";

const _sessionId = "session-1";
const _connected = ConnectionStatus.connected(
  config: ServerConnectionConfig(relayUrl: "relay.example.com", authToken: "token", bridgeId: null),
  health: HealthResponse(healthy: true, version: "2.0.0", filesystemAccessDegraded: false),
);
const _offline = ConnectionStatus.connectionLost(
  config: ServerConnectionConfig(relayUrl: "relay.example.com", authToken: "token", bridgeId: null),
);

void main() {
  late _Persister persister;
  late _Clock clock;

  setUpAll(() {
    registerAllFallbackValues();
    registerFallbackValue(NotificationCategory.aiInteraction);
  });

  setUp(() {
    persister = _Persister();
    clock = _Clock();
  });

  /// Opens the chat in a fresh app start over what earlier ones stored. The
  /// earlier app is gone: its cubit gets no event any more.
  Future<_App> open({
    required bool online,
    List<MessageWithParts> messages = const [],
    List<QueuedSessionPrompt>? bridgeQueue = const [],
    int? olderCursor,
    Map<int, SessionMessagePage> olderPages = const {},
  }) async {
    final app = _App(online: online, messages: messages, bridgeQueue: bridgeQueue)
      ..olderCursor = olderCursor
      ..olderPages = olderPages;
    final drafts = composerDraftRepositoryOver(persister: persister);
    await drafts.load();
    app.open(drafts: drafts, clock: clock);
    addTearDown(app.close);
    await pumpEventQueue();
    return app;
  }

  /// Sends each of [texts] while offline, then closes the app. Returns their
  /// prompt ids.
  Future<List<String>> sendOfflineAndClose({required List<String> texts}) async {
    final app = await open(online: true);
    app.status.add(_offline);
    await pumpEventQueue();
    for (final text in texts) {
      await app.send(text: text);
    }
    await pumpEventQueue();
    expect(app.sent, isEmpty);
    return [for (final item in app.loaded.queuedMessages) item.promptId];
  }

  /// Closes the app while [text] is on its way. Returns its prompt id.
  Future<String> closeWhileSending({required String text}) async {
    final app = await open(online: true);
    app.answer = () => Completer<ApiResponse<void>>().future;
    unawaited(app.send(text: text));
    await pumpEventQueue();
    return app.sent.single.promptId;
  }

  test("messages that never left the app show as waiting, then go out once, in order", () async {
    final promptIds = await sendOfflineAndClose(texts: ["one", "two"]);

    final app = await open(online: false);
    expect(app.waitingTexts, ["one", "two"]);

    app.goOnline();
    await pumpEventQueue();
    expect([for (final sent in app.sent) sent.text], ["one", "two"]);
    expect([for (final sent in app.sent) sent.promptId], promptIds);

    final reopened = await open(online: true);
    expect(reopened.sent, isEmpty);
    expect(reopened.waitingTexts, isEmpty);
    expect(persister.strings, isEmpty);
  });

  test("a command keeps its name, and a message its own picks", () async {
    final app = await open(online: true);
    app.status.add(_offline);
    await pumpEventQueue();
    await app.cubit.sendMessage(
      text: "main",
      command: testCommandInfo(name: "review"),
      inputMode: ComposerInputMode.typed,
      attachments: const [],
    );
    final before = app.loaded.queuedMessages.single;
    await pumpEventQueue();

    final after = (await open(online: false)).waiting.single;
    expect(after.displayText, "/review main");
    expect(after.commandSource, before.commandSource);
    expect((after.agent, after.agentModel, after.fastMode), (before.agent, before.agentModel, before.fastMode));
  });

  group("a message on its way when the app closed", () {
    test("is dropped when the bridge queue has it", () async {
      final promptId = await closeWhileSending(text: "hello");
      final app = await open(online: true, bridgeQueue: [_queued(promptId: promptId)]);

      expect(app.loaded.localSend, const LocalSendPhase.idle());
      expect(app.waitingTexts, isEmpty);
      expect(app.sent, isEmpty);
      expect(persister.strings, isEmpty);
    });

    test("is dropped when the chat has it", () async {
      final promptId = await closeWhileSending(text: "hello");
      final app = await open(online: true, messages: [_delivered(promptId: promptId)]);

      expect(app.loaded.localSend, const LocalSendPhase.idle());
      expect(app.sent, isEmpty);
      expect(persister.strings, isEmpty);
    });

    test("shows Couldn't send when neither has it, and Retry sends the same prompt id", () async {
      final promptId = await closeWhileSending(text: "hello");
      final app = await open(online: true);

      expect(app.failure, const PromptSendFailure.notFound(canRetry: true));
      expect(app.failure?.provesNotRun, isTrue);
      expect(app.sent, isEmpty);

      app.cubit.retryFailedSend();
      await pumpEventQueue();
      expect(app.sent.single.promptId, promptId);
      expect(persister.strings, isEmpty);
    });

    group("and the chat has more than the newest page since", () {
      /// The newest page: replies written after the message was sent.
      List<MessageWithParts> newest() => [_reply(at: clock.now.add(const Duration(hours: 1)))];

      SessionMessagePage page({required List<MessageWithParts> messages, required int? older}) =>
          (messages: messages, olderMessagesCursor: older, userMessagesBefore: null);

      test("is dropped when an older page has it", () async {
        final promptId = await closeWhileSending(text: "hello");
        final app = await open(
          online: true,
          messages: newest(),
          olderCursor: 90,
          olderPages: {
            90: page(messages: [_reply(at: clock.now.add(const Duration(minutes: 5)))], older: 40),
            40: page(messages: [_delivered(promptId: promptId)], older: 10),
          },
        );

        expect(app.failure, isNull);
        expect(app.waitingTexts, isEmpty);
        expect(app.sent, isEmpty);
        expect(persister.strings, isEmpty);
      });

      test("shows Couldn't send once the pages reach back before it was sent", () async {
        await closeWhileSending(text: "hello");
        final app = await open(
          online: true,
          messages: newest(),
          olderCursor: 90,
          olderPages: {
            90: page(messages: [_reply(at: clock.now.subtract(const Duration(hours: 1)))], older: 40),
          },
        );

        expect(app.failure, const PromptSendFailure.notFound(canRetry: true));
      });

      test("stays waiting when an older page can't be loaded, also through Stop", () async {
        await closeWhileSending(text: "hello");
        final app = await open(online: true, messages: newest(), olderCursor: 90);
        await app.send(text: "next");
        expect(app.failure, isNull);
        expect(app.waitingTexts, ["hello", "next"]);

        await app.cubit.abort(subAgents: SessionAbortSubAgentPolicy.stop);
        await pumpEventQueue();
        expect(app.waitingTexts, ["hello"]);
        expect(app.cubit.composerDraft.text, "next");
        expect(app.sent, isEmpty);
      });
    });

    test("shows as waiting while the computer is offline", () async {
      await closeWhileSending(text: "hello");
      final app = await open(online: false);
      expect(app.waitingTexts, ["hello"]);

      app.goOnline();
      await pumpEventQueue();
      expect(app.sent, isEmpty);
      expect(app.failure, isA<NotFoundPromptSend>());
    });

    test("stays waiting while the bridge queue could not be read", () async {
      await closeWhileSending(text: "hello");
      final app = await open(online: true, bridgeQueue: null);

      expect(app.waitingTexts, ["hello"]);
      expect(app.failure, isNull);
      expect(app.sent, isEmpty);
    });

    test("holds back the ones after it until it is removed", () async {
      final app = await open(online: true);
      app.answer = () => Completer<ApiResponse<void>>().future;
      unawaited(app.send(text: "one"));
      await pumpEventQueue();
      await app.send(text: "two");
      await pumpEventQueue();

      final reopened = await open(online: true);
      expect(reopened.failure, isA<NotFoundPromptSend>());
      expect(reopened.waitingTexts, ["two"]);
      expect(reopened.sent, isEmpty);

      reopened.cubit.removeFailedSend();
      await pumpEventQueue();
      expect(reopened.sent.single.text, "two");
      expect(persister.strings, isEmpty);
    });
  });

  test("a failed message is asked about again, never sent by itself", () async {
    final app = await open(online: true);
    app.answer = () async => ApiResponse.error(ApiError.generic());
    await app.send(text: "hello");
    await pumpEventQueue();
    expect(app.loaded.localSend, isA<LocalSendFailed>());

    final reopened = await open(online: true);
    expect(reopened.failure, const PromptSendFailure.notFound(canRetry: true));
    expect(reopened.sent, isEmpty);
  });

  test("messages older than a day are asked about one after the other", () async {
    await sendOfflineAndClose(texts: ["one", "two"]);
    clock.now = clock.now.add(const Duration(days: 1, minutes: 1));

    final app = await open(online: true);
    expect(app.sent, isEmpty);
    expect(app.failure, const PromptSendFailure.notFound(canRetry: true));
    expect(app.waitingTexts, ["two"]);

    app.cubit.retryFailedSend();
    await pumpEventQueue();
    expect([for (final sent in app.sent) sent.text], ["one"]);
    expect(app.failure, isA<NotFoundPromptSend>());
    expect(app.waitingTexts, isEmpty);
  });

  test("30 days after its first send a message offers no Retry", () async {
    await closeWhileSending(text: "hello");
    clock.now = clock.now.add(const Duration(days: 29, hours: 23));
    expect((await open(online: true)).failure, const PromptSendFailure.notFound(canRetry: true));

    clock.now = clock.now.add(const Duration(hours: 1));
    expect(
      (await open(online: true)).failure,
      const PromptSendFailure.notFound(canRetry: false),
    );
  });

  test("a message that had attachments never goes out without them", () async {
    final app = await open(online: true);
    app.answer = () => Completer<ApiResponse<void>>().future;
    unawaited(app.send(text: "one"));
    await pumpEventQueue();
    await app.send(
      text: "look",
      attachments: [
        ComposerImageAttachment(mime: "image/png", bytes: Uint8List.fromList([1]), filename: null),
      ],
    );
    await pumpEventQueue();

    final reopened = await open(online: true, bridgeQueue: [_queued(promptId: app.sent.single.promptId)]);
    expect(reopened.sent, isEmpty);
    expect(reopened.failure, const PromptSendFailure.notFound(canRetry: false));

    final offline = (await open(online: false)).waiting.last;
    expect(offline.missingAttachmentCount, 1);
  });

  test("a waiting message taken back into the composer is forgotten", () async {
    await sendOfflineAndClose(texts: ["hello"]);
    final app = await open(online: false);
    app.cubit.cancelQueuedMessage(0);
    await pumpEventQueue();

    expect(persister.strings, isEmpty);
    expect((await open(online: true)).sent, isEmpty);
  });

  test("Stop forgets a failed message and the ones waiting behind it", () async {
    await sendOfflineAndClose(texts: ["one", "two"]);
    clock.now = clock.now.add(const Duration(days: 2));
    final app = await open(online: true);
    expect(app.failure, isA<NotFoundPromptSend>());
    expect(app.waitingTexts, ["two"]);

    await app.cubit.abort(subAgents: SessionAbortSubAgentPolicy.stop);
    await pumpEventQueue();
    expect(app.sent, isEmpty);
    // The words are the composer's unsent text now.
    expect(persister.strings.keys, ["composer_drafts_v1"]);
  });

  for (final text in ["look", ""]) {
    test("Stop keeps a message whose files are gone, ${text.isEmpty ? "without" : "with"} text", () async {
      final before = await open(online: true);
      before.answer = () async => ApiResponse.error(ApiError.generic());
      await before.send(
        text: text,
        attachments: [
          ComposerImageAttachment(mime: "image/png", bytes: Uint8List.fromList([1]), filename: null),
        ],
      );
      await pumpEventQueue();

      final app = await open(online: true);
      await app.cubit.abort(subAgents: SessionAbortSubAgentPolicy.stop);
      await pumpEventQueue();
      expect(app.failure, const PromptSendFailure.notFound(canRetry: false));
      expect(app.cubit.composerDraft.text, isEmpty);

      app.cubit.removeFailedSend();
      await pumpEventQueue();
      expect(persister.strings, isEmpty);
    });
  }

  test("a send accepted after the chat was left is not asked about again", () async {
    final app = await open(online: true);
    final response = Completer<ApiResponse<void>>();
    app.answer = () => response.future;
    unawaited(app.send(text: "hello"));
    await pumpEventQueue();
    await app.cubit.close();
    response.complete(ApiResponse.success(null));
    await pumpEventQueue();

    expect(persister.strings, isEmpty);
  });

  group("a chat left mid-send and reopened at once", () {
    late _App left;
    late List<Completer<ApiResponse<void>>> answers;

    setUp(() async {
      answers = [];
      left = await open(online: true);
      left.answer = () {
        answers.add(Completer());
        return answers.last.future;
      };
      unawaited(left.send(text: "one"));
      await pumpEventQueue();
      await left.send(text: "two");
      await left.cubit.close();
    });

    /// Reopens the chat in the same run of the app.
    Future<_App> reopen() async {
      final app = _App(online: true, messages: const [], bridgeQueue: const []);
      app.open(drafts: left.drafts, clock: clock);
      addTearDown(app.close);
      await pumpEventQueue();
      expect(app.failure, isNull);
      expect(app.waitingTexts, ["one", "two"]);
      return app;
    }

    test("shows both as waiting and sends neither again once they are accepted", () async {
      final app = await reopen();
      answers.first.complete(ApiResponse.success(null));
      await pumpEventQueue();
      expect(app.failure, isNull);
      answers.last.complete(ApiResponse.success(null));
      await pumpEventQueue();

      expect([for (final sent in left.sent) sent.text], ["one", "two"]);
      expect(app.sent, isEmpty);
      expect(app.failure, isNull);
      expect(app.waitingTexts, isEmpty);
      expect(persister.strings, isEmpty);
    });

    test("says Couldn't send only after the send was refused and looked up", () async {
      final app = await reopen();
      answers.first.complete(ApiResponse.error(ApiError.generic()));
      await pumpEventQueue();

      expect(app.failure, const PromptSendFailure.notFound(canRetry: true));
      expect(app.waitingTexts, ["two"]);
      expect(app.sent, isEmpty);
    });

    test("a send that failed while the chat was closed is there with Retry and Remove", () async {
      final promptId = left.sent.first.promptId;
      answers.first.complete(ApiResponse.error(ApiError.generic()));
      await pumpEventQueue();

      final app = _App(online: true, messages: const [], bridgeQueue: const []);
      app.open(drafts: left.drafts, clock: clock);
      addTearDown(app.close);
      await pumpEventQueue();
      expect(app.failure, const PromptSendFailure.notFound(canRetry: true));
      expect(app.sent, isEmpty);
      expect([for (final sent in left.sent) sent.text], ["one"]);

      app.cubit.retryFailedSend();
      await pumpEventQueue();
      expect(app.sent.first.promptId, promptId);
    });

    for (final (name, act) in [
      ("Remove", (_App app) async => app.cubit.cancelQueuedMessage(1)),
      ("Stop", (_App app) => app.cubit.abort(subAgents: SessionAbortSubAgentPolicy.stop)),
    ]) {
      test("$name also keeps the closed screen from sending the message behind it", () async {
        final app = await reopen();
        await act(app);
        answers.first.complete(ApiResponse.success(null));
        await pumpEventQueue();

        expect([for (final sent in left.sent) sent.text], ["one"]);
        expect(app.sent, isEmpty);
      });
    }

    test("a load that began before the send ended can't call it unsent", () async {
      final app = _App(online: true, messages: const [], bridgeQueue: const []);
      final firstLoad = app.loadGate = Completer<void>();
      app.open(drafts: left.drafts, clock: clock);
      addTearDown(app.close);
      await pumpEventQueue();
      answers.first.complete(ApiResponse.error(ApiError.generic()));
      await pumpEventQueue();

      final secondLoad = app.loadGate = Completer<void>();
      firstLoad.complete();
      await pumpEventQueue();
      expect(app.failure, isNull);
      expect(app.waitingTexts, ["one", "two"]);

      secondLoad.complete();
      await pumpEventQueue();
      expect(app.failure, isA<NotFoundPromptSend>());
    });
  });

  group("the device is told before the request leaves", () {
    test("so a slow write holds the request back", () async {
      final app = await open(online: true);
      final gate = persister.gate = Completer<void>();
      unawaited(app.send(text: "hello"));
      await pumpEventQueue();
      expect(app.sent, isEmpty);

      gate.complete();
      await pumpEventQueue();
      expect(app.sent.single.text, "hello");
    });

    for (final (name, stopEndsFirst) in [("before", true), ("after", false)]) {
      test("and a stop that ends $name the write keeps it from leaving", () async {
        final app = await open(online: true);
        final write = persister.gate = Completer<void>();
        unawaited(app.send(text: "hello"));
        await pumpEventQueue();
        final stop = app.stopGate = Completer<void>();
        final stopped = app.cubit.abort(subAgents: SessionAbortSubAgentPolicy.stop);

        for (final gate in stopEndsFirst ? [stop, write] : [write, stop]) {
          gate.complete();
          await pumpEventQueue();
        }
        await stopped;
        expect(app.sent, isEmpty);
        expect(app.waitingTexts, isEmpty);
        expect(app.loaded.localSend, const LocalSendPhase.idle());
        expect(app.cubit.composerDraft.text, "hello");
        expect(persister.strings.keys, ["composer_drafts_v1"]);
      });
    }

    test("and when that write fails it still sends, but never comes back as waiting", () async {
      await sendOfflineAndClose(texts: ["hello"]);
      final app = await open(online: false);
      app.answer = () => Completer<ApiResponse<void>>().future;
      persister.failingWrites = 1;
      app.goOnline();
      await pumpEventQueue();
      expect(app.sent.single.text, "hello");

      final reopened = await open(online: true);
      expect(reopened.sent, isEmpty);
      expect(reopened.waitingTexts, isEmpty);
    });
  });
}

/// One run of the app with the chat open.
class _App({
  required bool online,
  required final List<MessageWithParts> messages,
  required final List<QueuedSessionPrompt>? bridgeQueue,
}) {
  final MockSessionRepository _repository = MockSessionRepository();
  final BehaviorSubject<ConnectionStatus> status = BehaviorSubject.seeded(online ? _connected : _offline);
  final List<({String promptId, String text})> sent = [];
  Future<ApiResponse<void>> Function() answer = () async => ApiResponse.success(null);
  bool isOnline = online;

  /// The start of the newest page, and the pages before it by the cursor they
  /// are asked for with. One that is missing can't be loaded.
  int? olderCursor;
  Map<int, SessionMessagePage> olderPages = const {};

  /// Holds each stop that starts while it is set.
  Completer<void>? stopGate;

  /// Holds each load that starts while it is set.
  Completer<void>? loadGate;
  late final SessionDetailCubit cubit;
  late final ComposerDraftRepository drafts;

  void goOnline() {
    isOnline = true;
    status.add(_connected);
  }

  SessionDetailLoaded get loaded => switch (cubit.state) {
    final SessionDetailLoaded loaded => loaded,
    final other => fail("expected a loaded chat, got $other"),
  };

  List<QueuedSessionSubmission> get waiting => switch (cubit.state) {
    SessionDetailLoaded(:final queuedMessages) ||
    SessionDetailLoading(:final queuedMessages) ||
    SessionDetailFailed(:final queuedMessages) ||
    SessionDetailHarnessUnavailable(:final queuedMessages) => queuedMessages,
  };

  List<String> get waitingTexts => [for (final submission in waiting) submission.text];

  PromptSendFailure? get failure => switch (loaded.localSend) {
    LocalSendFailed(:final failure) => failure,
    LocalSendIdle() || LocalSendSending() => null,
  };

  Future<void> send({required String text, List<ComposerAttachment> attachments = const []}) => cubit.sendMessage(
    text: text,
    command: null,
    inputMode: ComposerInputMode.typed,
    attachments: attachments,
  );

  Future<void> close() async {
    await cubit.close();
    await status.close();
  }

  void open({required ComposerDraftRepository drafts, required ClockProvider clock}) {
    this.drafts = drafts;
    when(
      () => _repository.sendMessage(
        sessionId: any(named: "sessionId"),
        promptId: any(named: "promptId"),
        text: any(named: "text"),
        attachments: any(named: "attachments"),
        agent: any(named: "agent"),
        model: any(named: "model"),
        variant: any(named: "variant"),
        fastMode: any(named: "fastMode"),
        command: any(named: "command"),
        commandSource: any(named: "commandSource"),
        computer: any(named: "computer"),
      ),
    ).thenAnswer((invocation) {
      sent.add((
        promptId: invocation.namedArguments[#promptId] as String,
        text: invocation.namedArguments[#text] as String,
      ));
      return answer();
    });
    when(
      () => _repository.abortSession(
        sessionId: any(named: "sessionId"),
        subAgents: any(named: "subAgents"),
      ),
    ).thenAnswer((_) async {
      await stopGate?.future;
      return ApiResponse.success(true);
    });
    final connection = MockConnectionService();
    when(() => connection.sessionEvents(_sessionId)).thenAnswer((_) => const Stream.empty());
    when(() => connection.events).thenAnswer((_) => const Stream.empty());
    when(() => connection.status).thenAnswer((_) => status);
    when(() => connection.currentStatus).thenAnswer((_) => status.value);
    final loadService = MockSessionDetailLoadService();
    when(
      () => loadService.loadMetadata(sessionId: any(named: "sessionId")),
    ).thenAnswer(
      (_) async => isOnline
          ? SessionDetailMetadataLoadResult.found(session: testSession(id: _sessionId))
          : const SessionDetailMetadataLoadResult.waitingForConnection(),
    );
    Future<SessionDetailLoadResult> load(Invocation _) async {
      await loadGate?.future;
      return isOnline
          ? SessionDetailLoadResult.loaded(
              snapshot: _snapshot(messages: messages, bridgeQueue: bridgeQueue, olderCursor: olderCursor),
            )
          : const SessionDetailLoadResult.waitingForConnection();
    }

    when(
      () => loadService.load(
        session: any(named: "session"),
        projectId: any(named: "projectId"),
      ),
    ).thenAnswer(load);
    when(
      () => loadService.reload(
        session: any(named: "session"),
        projectId: any(named: "projectId"),
      ),
    ).thenAnswer(load);
    when(
      () => loadService.loadOlderMessages(
        sessionId: any(named: "sessionId"),
        before: any(named: "before"),
        storedOnly: any(named: "storedOnly"),
      ),
    ).thenAnswer((invocation) async => olderPages[invocation.namedArguments[#before]]);
    when(
      () => loadService.loadPromptIndex(sessionId: any(named: "sessionId")),
    ).thenAnswer((_) async => const SessionPromptIndexUnsupported());
    cubit = SessionDetailCubit(
      connection,
      pluginManagementService: stubbedPluginManagementService(),
      interactionCalculator: const SessionInteractionCalculator(),
      loadService: loadService,
      sessionAbortService: SessionAbortService(repository: _repository),
      autoContinuationService: SessionAutoContinuationService(repository: _repository),
      approvalService: SessionApprovalService(repository: _repository),
      promptDispatcher: _repository,
      permissionRepository: MockPermissionRepository(),
      sessionViewingService: stubbedSessionViewingService(),
      lifecycleSource: FakeLifecycleSource(),
      composerDraftRepository: drafts,
      productAnalyticsService: stubbedProductAnalyticsService(),
      feedbackPromptService: FakeFeedbackPromptService(),
      sessionId: _sessionId,
      projectId: "project-1",
      notificationCanceller: MockNotificationCanceller(),
      failureReporter: MockFailureReporter(),
      bridgeSettingsService: stubbedBridgeSettingsService(),
      sseEventTracker: MockSseEventTracker(),
      fileReferenceOpenService: MockFileReferenceOpenService(),
      composerRestore: MockMessageComposerRestoreService(),
      agentsService: stubbedSesoriAgentsService(),
      sessionLaunchService: inMemorySessionLaunchService(launchRepository: inMemorySessionLaunchRepository()),
      clock: clock,
    );
  }
}

SessionDetailSnapshot _snapshot({
  required List<MessageWithParts> messages,
  required List<QueuedSessionPrompt>? bridgeQueue,
  required int? olderCursor,
}) => SessionDetailSnapshot(
  areOptionsStale: false,
  pluginId: "claude",
  supportsPromptAttachments: true,
  supportsFileUploads: false,
  offersSessionMcp: true,
  sideQuestions: SideQuestionAvailability.unresolved,
  messages: messages,
  olderMessagesCursor: olderCursor,
  userMessagesBefore: null,
  awaitingHarnessSync: false,
  pendingQuestions: const [],
  pendingPermissions: const [],
  editsAutoAccepted: false,
  bridgeQueuedPrompts: bridgeQueue,
  childSessions: const [],
  statuses: const {},
  agents: const [
    AgentInfo(
      name: "Agent",
      description: "Agent",
      model: AgentModel(providerID: "anthropic", modelID: "opus", variant: "high"),
      mode: AgentMode.primary,
    ),
  ],
  providerData: null,
  commands: const [],
  canonicalSessionTitle: null,
  promptDefaults: null,
  isRootSession: true,
  isArchived: false,
  cannotContinueMessage: null,
  namesCommandInvocations: false,
  supportsRewind: false,
);

QueuedSessionPrompt _queued({required String promptId}) => QueuedSessionPrompt(
  commandSource: null,
  handoff: null,
  id: promptId,
  text: "hello",
  command: null,
  attachmentCount: 0,
  createdAt: 100,
);

MessageWithParts _delivered({required String promptId}) => MessageWithParts(
  info: Message.user(
    invocation: null,
    handoff: null,
    id: "message-1",
    sessionID: _sessionId,
    agent: null,
    time: const MessageTime(created: 200, completed: null),
    promptId: promptId,
  ),
  parts: const [
    MessagePart.text(id: "part-1", sessionID: _sessionId, messageID: "message-1", text: "hello"),
  ],
);

MessageWithParts _reply({required DateTime at}) => MessageWithParts(
  info: Message.assistant(
    id: "reply-${at.millisecondsSinceEpoch}",
    sessionID: _sessionId,
    agent: null,
    modelID: null,
    providerID: null,
    time: MessageTime(created: at.millisecondsSinceEpoch, completed: null),
    notice: null,
  ),
  parts: const [],
);

class _Clock() extends ClockProvider {
  DateTime now = DateTime(2026, 12, 28);

  @override
  DateTime call() => now;
}

/// Holds writes behind [gate] and fails the next [failingWrites] of them.
class _Persister() extends InMemoryStringPersister {
  Completer<void>? gate;
  int failingWrites = 0;

  @override
  Future<void> writeString({required StringPersistenceKey key, required String value}) async {
    await gate?.future;
    if (failingWrites > 0) {
      failingWrites--;
      throw StateError("SqliteException(13): database or disk is full");
    }
    await super.writeString(key: key, value: value);
  }
}
