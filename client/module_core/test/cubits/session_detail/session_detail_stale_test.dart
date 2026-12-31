import "dart:async";

import "package:fake_async/fake_async.dart";
import "package:mocktail/mocktail.dart";
import "package:rxdart/rxdart.dart";
import "package:sesori_auth/sesori_auth.dart";
import "package:sesori_dart_core/src/capabilities/server_connection/models/connection_status.dart";
import "package:sesori_dart_core/src/capabilities/server_connection/models/sse_event.dart";
import "package:sesori_dart_core/src/capabilities/server_connection/request_computer.dart";
import "package:sesori_dart_core/src/capabilities/server_connection/server_connection_config.dart";
import "package:sesori_dart_core/src/cubits/session_detail/session_detail_cubit.dart";
import "package:sesori_dart_core/src/cubits/session_detail/session_detail_state.dart";
import "package:sesori_dart_core/src/foundation/models/composer/composer_draft.dart";
import "package:sesori_dart_core/src/logging/logging.dart";
import "package:sesori_dart_core/src/platform/lifecycle_source.dart";
import "package:sesori_dart_core/src/repositories/session_repository.dart";
import "package:sesori_dart_core/src/services/queued_prompt_take_back_service.dart";
import "package:sesori_dart_core/src/services/session_abort_service.dart";
import "package:sesori_dart_core/src/services/session_approval_service.dart";
import "package:sesori_dart_core/src/services/session_auto_continuation_service.dart";
import "package:sesori_dart_core/src/services/session_detail_load_service.dart";
import "package:sesori_dart_core/src/services/session_interaction_calculator.dart";
import "package:sesori_shared/sesori_shared.dart";
import "package:test/test.dart";

import "../../helpers/test_helpers.dart";

const _cooldown = Duration(milliseconds: 100);

void main() {
  const sessionId = "session-1";
  const connectedStatus = ConnectionStatus.connected(
    config: ServerConnectionConfig(relayUrl: "relay.example.com", authToken: "token", bridgeId: null),
    health: HealthResponse(healthy: true, version: "0.1.200", filesystemAccessDegraded: false),
  );
  const connectionLostStatus = ConnectionStatus.connectionLost(
    config: ServerConnectionConfig(relayUrl: "relay.example.com", authToken: "token", bridgeId: null),
  );

  setUpAll(() {
    registerAllFallbackValues();
    registerFallbackValue(NotificationCategory.aiInteraction);
    registerFallbackValue(PermissionReply.once);
  });

  group("SessionDetailCubit stale reconnect", () {
    late MockSessionRepository mockSourceRepository;
    late MockSessionApi mockSessionApi;
    late MockSessionRepository mockSessionRepository;
    late MockConnectionService mockConnectionService;
    late MockNotificationCanceller mockNotificationCanceller;
    late MockPermissionRepository mockPermissionRepository;
    late SessionDetailLoadService loadService;
    late SessionRepository promptDispatcher;
    late StreamController<SesoriSessionEvent> sessionEvents;
    late StreamController<SseEvent> globalEvents;
    late BehaviorSubject<ConnectionStatus> connectionStatus;

    setUp(() {
      mockSourceRepository = MockSessionRepository();
      mockSessionApi = MockSessionApi();
      mockSessionRepository = MockSessionRepository();
      mockConnectionService = MockConnectionService();
      mockNotificationCanceller = MockNotificationCanceller();
      mockPermissionRepository = MockPermissionRepository();
      loadService = SessionDetailLoadService(
        repository: mockSessionRepository,
        pluginRepository: stubbedPluginRepository(),
        sideChatRepository: MockSideChatRepository(),
        connectionService: mockConnectionService,
      );
      promptDispatcher = mockSessionRepository;
      sessionEvents = StreamController<SesoriSessionEvent>.broadcast();
      globalEvents = StreamController<SseEvent>.broadcast();
      connectionStatus = BehaviorSubject<ConnectionStatus>.seeded(connectedStatus);

      when(() => mockConnectionService.sessionEvents(sessionId)).thenAnswer((_) => sessionEvents.stream);
      when(() => mockConnectionService.events).thenAnswer((_) => globalEvents.stream);
      when(() => mockConnectionService.status).thenAnswer((_) => connectionStatus);
      when(() => mockConnectionService.currentStatus).thenAnswer((_) => connectionStatus.value);
      delegateSessionRepository(
        repository: mockSessionRepository,
        source: mockSourceRepository,
        optionsSource: mockSessionApi,
      );
      when(
        () => mockNotificationCanceller.cancelForSession(
          sessionId: any(named: "sessionId"),
        ),
      ).thenAnswer((_) async {});
      when(
        () => mockPermissionRepository.replyToPermission(
          computer: any(named: "computer"),
          requestId: any(named: "requestId"),
          sessionId: any(named: "sessionId"),
          reply: any(named: "reply"),
        ),
      ).thenAnswer((_) async => ApiResponse<void>.success(null));
      when(
        () => mockSessionApi.listCommands(
          projectId: any(named: "projectId"),
          pluginId: any(named: "pluginId"),
        ),
      ).thenAnswer(
        (_) async => ApiResponse.success(const CommandListResponse(items: <CommandInfo>[])),
      );
      stubSessionRepositoryGetSession(repository: mockSessionRepository, sessionId: sessionId);

      _stubLoadApis(mockSourceRepository, optionsApi: mockSessionApi, sessionId: sessionId);
    });

    /// Builds the cubit under test with the collaborators every case shares.
    ///
    /// [eventRefreshMinInterval] defaults to the production cooldown; cases that
    /// exercise coalescing pass the short test cooldown instead.
    SessionDetailCubit buildCubit({
      LifecycleSource? lifecycleSource,
      Duration eventRefreshMinInterval = const Duration(seconds: 5),
    }) => SessionDetailCubit(
      mockConnectionService,
      pluginManagementService: stubbedPluginManagementService(),
      interactionCalculator: const SessionInteractionCalculator(),
      loadService: loadService,
      sessionAbortService: SessionAbortService(repository: promptDispatcher),
      takeBackService: QueuedPromptTakeBackService(
        sessionRepository: promptDispatcher,
        composerDraftRepository: inMemoryComposerDraftRepository(),
      ),
      autoContinuationService: SessionAutoContinuationService(repository: promptDispatcher),
      approvalService: SessionApprovalService(repository: promptDispatcher),
      promptDispatcher: promptDispatcher,
      permissionRepository: mockPermissionRepository,
      sessionViewingService: stubbedSessionViewingService(),
      lifecycleSource: lifecycleSource ?? FakeLifecycleSource(),
      composerDraftRepository: inMemoryComposerDraftRepository(),
      productAnalyticsService: stubbedProductAnalyticsService(),
      feedbackPromptService: FakeFeedbackPromptService(),
      sessionId: sessionId,
      projectId: "project-1",
      notificationCanceller: mockNotificationCanceller,
      failureReporter: MockFailureReporter(),
      eventRefreshMinInterval: eventRefreshMinInterval,
      bridgeSettingsService: stubbedBridgeSettingsService(),
      sseEventTracker: MockSseEventTracker(),
      fileReferenceOpenService: MockFileReferenceOpenService(),
      composerRestore: MockMessageComposerRestoreService(),
      agentsService: stubbedSesoriAgentsService(),
      sessionLaunchService: inMemorySessionLaunchService(launchRepository: inMemorySessionLaunchRepository()),
    );

    tearDown(() async {
      await sessionEvents.close();
      await globalEvents.close();
      await connectionStatus.close();
    });

    test(
      "deferred refresh: stale while disconnected waits for ConnectionConnected before refreshing",
      () async {
        final cubit = buildCubit();
        addTearDown(cubit.close);

        await _awaitLoaded(cubit);
        clearInteractions(mockSourceRepository);
        clearInteractions(mockSessionApi);

        connectionStatus.add(connectionLostStatus);
        await pumpEventQueue();

        when(
          () => mockSourceRepository.getMessages(
            computer: any(named: "computer"),
            sessionId: sessionId,
            limit: any(named: "limit"),
            before: any(named: "before"),
            storedOnly: any(named: "storedOnly"),
          ),
        ).thenAnswer(
          (_) async => ApiResponse.success(
            MessageWithPartsResponse(
              messages: [_messageWithParts(messageId: "msg-refreshed")],
              nextCursor: null,
              userMessagesBefore: null,
              promptBefore: null,
              replayedPromptDefaults: null,
              cannotContinueMessage: null,
            ),
          ),
        );

        final emitted = <SessionDetailState>[];
        final sub = cubit.stream.listen(emitted.add);
        addTearDown(sub.cancel);

        mockConnectionService.emitDataMayBeStale();
        await pumpEventQueue();

        verifyNever(
          () => mockSourceRepository.getMessages(
            computer: any(named: "computer"),
            sessionId: sessionId,
            limit: any(named: "limit"),
            before: any(named: "before"),
            storedOnly: any(named: "storedOnly"),
          ),
        );
        verifyNever(() => mockSourceRepository.getPendingQuestions(sessionId: sessionId));
        verifyNever(
          () => mockSourceRepository.getChildren(
            computer: any(named: "computer"),
            sessionId: sessionId,
          ),
        );
        verifyNever(() => mockSourceRepository.getSessionStatuses(computer: const ConnectedComputer()));
        verifyNever(
          () => mockSessionApi.listAgents(
            projectId: any(named: "projectId"),
            pluginId: "plugin-1",
          ),
        );
        verifyNever(
          () => mockSessionApi.listProviders(
            projectId: any(named: "projectId"),
            pluginId: "plugin-1",
          ),
        );

        connectionStatus.add(connectedStatus);
        await pumpEventQueue();

        expect(emitted.length, 2);
        expect(emitted.first, isA<SessionDetailLoaded>().having((s) => s.isRefreshing, "isRefreshing", isTrue));
        expect(
          emitted.last,
          isA<SessionDetailLoaded>()
              .having((s) => s.isRefreshing, "isRefreshing", isFalse)
              .having((s) => s.messages.first.info.id, "updated message id", "msg-refreshed"),
        );
      },
    );

    test("deferred refresh: stale when connected triggers immediate refresh", () async {
      final cubit = buildCubit();
      addTearDown(cubit.close);

      await _awaitLoaded(cubit);
      clearInteractions(mockSourceRepository);
      clearInteractions(mockSessionApi);

      when(
        () => mockSourceRepository.getMessages(
          computer: any(named: "computer"),
          sessionId: sessionId,
          limit: any(named: "limit"),
          before: any(named: "before"),
          storedOnly: any(named: "storedOnly"),
        ),
      ).thenAnswer(
        (_) async => ApiResponse.success(
          MessageWithPartsResponse(
            messages: [_messageWithParts(messageId: "msg-immediate")],
            nextCursor: null,
            userMessagesBefore: null,
            promptBefore: null,
            replayedPromptDefaults: null,
            cannotContinueMessage: null,
          ),
        ),
      );

      final emitted = <SessionDetailState>[];
      final sub = cubit.stream.listen(emitted.add);
      addTearDown(sub.cancel);

      mockConnectionService.emitDataMayBeStale();
      await pumpEventQueue();

      verify(
        () => mockSourceRepository.getMessages(
          computer: any(named: "computer"),
          sessionId: sessionId,
          limit: any(named: "limit"),
          before: any(named: "before"),
          storedOnly: any(named: "storedOnly"),
        ),
      ).called(1);
      verify(() => mockSourceRepository.getPendingQuestions(sessionId: sessionId)).called(1);
      verify(
        () => mockSourceRepository.getChildren(
          computer: any(named: "computer"),
          sessionId: sessionId,
        ),
      ).called(1);
      verify(() => mockSourceRepository.getSessionStatuses(computer: const ConnectedComputer())).called(1);
      verify(
        () => mockSessionApi.listAgents(
          projectId: any(named: "projectId"),
          pluginId: "plugin-1",
        ),
      ).called(1);
      verify(
        () => mockSessionApi.listProviders(
          projectId: any(named: "projectId"),
          pluginId: "plugin-1",
        ),
      ).called(1);

      expect(emitted.first, isA<SessionDetailLoaded>().having((s) => s.isRefreshing, "isRefreshing", isTrue));
      expect(
        emitted.last,
        isA<SessionDetailLoaded>()
            .having((s) => s.isRefreshing, "isRefreshing", isFalse)
            .having((s) => s.messages.first.info.id, "updated message id", "msg-immediate"),
      );
    });

    test("carries a can't-continue message and clears it once a refresh succeeds", () async {
      void stubMessages({required String? cannotContinueMessage}) {
        when(
          () => mockSourceRepository.getMessages(
            computer: any(named: "computer"),
            sessionId: sessionId,
            limit: any(named: "limit"),
            before: any(named: "before"),
            storedOnly: any(named: "storedOnly"),
          ),
        ).thenAnswer(
          (_) async => ApiResponse.success(
            MessageWithPartsResponse(
              messages: [_messageWithParts()],
              nextCursor: null,
              awaitingHarnessSync: cannotContinueMessage != null,
              userMessagesBefore: null,
              promptBefore: null,
              replayedPromptDefaults: null,
              cannotContinueMessage: cannotContinueMessage,
            ),
          ),
        );
      }

      stubMessages(cannotContinueMessage: "This session can't be continued.");
      final cubit = buildCubit();
      addTearDown(cubit.close);

      await _awaitLoaded(cubit);
      expect(
        cubit.state,
        isA<SessionDetailLoaded>().having(
          (s) => s.cannotContinueMessage,
          "cannotContinueMessage",
          "This session can't be continued.",
        ),
      );

      stubMessages(cannotContinueMessage: null);
      mockConnectionService.emitDataMayBeStale();
      await pumpEventQueue();

      expect(
        cubit.state,
        isA<SessionDetailLoaded>()
            .having((s) => s.isRefreshing, "isRefreshing", isFalse)
            .having((s) => s.cannotContinueMessage, "cannotContinueMessage", isNull),
      );
    });

    test("selectAgent preserves the model when the agent has no model preference", () async {
      final cubit = buildCubit();
      addTearDown(cubit.close);

      await _awaitLoaded(cubit);
      final before = (cubit.state as SessionDetailLoaded).selectedAgentModel;
      cubit.selectAgent("Plan");

      final after = cubit.state as SessionDetailLoaded;
      expect(after.selectedAgent, "Plan");
      expect(after.selectedAgentModel, before);
    });

    test("silent refresh preserves selectedAgent and selectedAgentModel", () async {
      when(
        () => mockSessionApi.listProviders(
          projectId: any(named: "projectId"),
          pluginId: any(named: "pluginId"),
        ),
      ).thenAnswer(
        (_) async => ApiResponse.success(
          ProviderListResponse(
            connectedOnly: false,
            items: [
              ..._providers().items,
              const ProviderInfo(
                id: "openai",
                name: "OpenAI",
                defaultModelID: "gpt-4.1",
                models: {
                  "gpt-4.1": ProviderModel(
                    fastMode: null,
                    id: "gpt-4.1",
                    providerID: "openai",
                    name: "GPT-4.1",
                    variants: ["xhigh"],
                    defaultVariant: null,
                    family: null,
                    releaseDate: null,
                  ),
                },
              ),
            ],
          ),
        ),
      );
      final cubit = buildCubit();
      addTearDown(cubit.close);

      await _awaitLoaded(cubit);
      cubit.selectAgent("oracle");
      cubit.selectModel(
        providerID: "openai",
        modelID: "gpt-4.1",
        variant: const SessionVariant(id: "xhigh"),
      );

      when(
        () => mockSessionApi.listAgents(
          projectId: any(named: "projectId"),
          pluginId: any(named: "pluginId"),
        ),
      ).thenAnswer(
        (_) async => ApiResponse.success(
          const Agents(
            agents: [
              AgentInfo(name: "build", description: "build", model: null, mode: AgentMode.primary),
            ],
          ),
        ),
      );
      when(
        () => mockSessionApi.listProviders(
          projectId: any(named: "projectId"),
          pluginId: any(named: "pluginId"),
        ),
      ).thenAnswer(
        (_) async => ApiResponse.success(
          const ProviderListResponse(
            connectedOnly: false,
            items: [
              ProviderInfo(
                id: "anthropic",
                name: "Anthropic",
                defaultModelID: "claude-3-5-sonnet",
                models: {
                  "claude-3-5-sonnet": ProviderModel(
                    fastMode: null,
                    id: "claude-3-5-sonnet",
                    providerID: "anthropic",
                    name: "Claude 3.5 Sonnet",
                    variants: [],
                    defaultVariant: null,
                    family: null,
                    releaseDate: null,
                  ),
                },
              ),
            ],
          ),
        ),
      );

      mockConnectionService.emitDataMayBeStale();
      await pumpEventQueue();

      final loaded = cubit.state as SessionDetailLoaded;
      expect(loaded.selectedAgent, "oracle");
      expect(
        loaded.selectedAgentModel,
        const AgentModel(providerID: "openai", modelID: "gpt-4.1", variant: "xhigh"),
      );
      expect(loaded.isRefreshing, isFalse);
    });

    test("sendMessage forwards selectedAgentModel variant to repository", () async {
      when(
        () => mockSessionRepository.sendMessage(
          promptId: any(named: "promptId"),
          attachments: const [],
          sessionId: sessionId,
          text: "hello",
          agent: "coder",
          model: const PromptModel(providerID: "anthropic", modelID: "claude-3-5-sonnet"),
          variant: const SessionVariant(id: "low"),
          fastMode: false,
          command: null,
          commandSource: any(named: "commandSource"),
          computer: any(named: "computer"),
        ),
      ).thenAnswer((_) async => ApiResponse<void>.success(null));
      when(
        () => mockSessionApi.listProviders(
          projectId: any(named: "projectId"),
          pluginId: any(named: "pluginId"),
        ),
      ).thenAnswer((_) async => ApiResponse.success(_providersOfferingSonnetVariants(variants: ["low"])));

      final cubit = buildCubit();
      addTearDown(cubit.close);

      await _awaitLoaded(cubit);
      cubit.selectModel(
        providerID: "anthropic",
        modelID: "claude-3-5-sonnet",
        variant: const SessionVariant(id: "low"),
      );

      await cubit.sendMessage(
        attachments: const [],
        text: "hello",
        command: null,
        inputMode: ComposerInputMode.typed,
      );

      verify(
        () => mockSessionRepository.sendMessage(
          promptId: any(named: "promptId"),
          attachments: const [],
          sessionId: sessionId,
          text: "hello",
          agent: "coder",
          model: const PromptModel(providerID: "anthropic", modelID: "claude-3-5-sonnet"),
          variant: const SessionVariant(id: "low"),
          fastMode: false,
          command: null,
          commandSource: any(named: "commandSource"),
          computer: any(named: "computer"),
        ),
      ).called(1);
    });

    test("resume forwards the transcript model when the provider cache is stale", () async {
      when(
        () => mockSourceRepository.getMessages(
          computer: any(named: "computer"),
          sessionId: sessionId,
          limit: any(named: "limit"),
          before: any(named: "before"),
          storedOnly: any(named: "storedOnly"),
        ),
      ).thenAnswer(
        (_) async => ApiResponse.success(
          const MessageWithPartsResponse(
            messages: [
              MessageWithParts(
                info: Message.error(
                  id: "msg-custom-model",
                  sessionID: sessionId,
                  agent: null,
                  modelID: "test-model",
                  providerID: "sesori-local",
                  errorName: "ProviderError",
                  errorMessage: "request failed",
                  time: null,
                ),
                parts: [],
              ),
            ],
            nextCursor: null,
            userMessagesBefore: null,
            promptBefore: null,
            replayedPromptDefaults: null,
            cannotContinueMessage: null,
          ),
        ),
      );
      when(
        () => mockSessionRepository.sendMessage(
          promptId: any(named: "promptId"),
          attachments: const [],
          sessionId: sessionId,
          text: "resume",
          agent: "coder",
          model: const PromptModel(providerID: "sesori-local", modelID: "test-model"),
          variant: null,
          fastMode: false,
          command: null,
          commandSource: any(named: "commandSource"),
          computer: any(named: "computer"),
        ),
      ).thenAnswer((_) async => ApiResponse<void>.success(null));

      final cubit = buildCubit();
      addTearDown(cubit.close);

      await _awaitLoaded(cubit);
      expect(
        (cubit.state as SessionDetailLoaded).selectedAgentModel,
        const AgentModel(providerID: "sesori-local", modelID: "test-model", variant: null),
      );

      await cubit.sendMessage(
        attachments: const [],
        text: "resume",
        command: null,
        inputMode: ComposerInputMode.typed,
      );

      verify(
        () => mockSessionRepository.sendMessage(
          promptId: any(named: "promptId"),
          attachments: const [],
          sessionId: sessionId,
          text: "resume",
          agent: "coder",
          model: const PromptModel(providerID: "sesori-local", modelID: "test-model"),
          variant: null,
          fastMode: false,
          command: null,
          commandSource: any(named: "commandSource"),
          computer: any(named: "computer"),
        ),
      ).called(1);
    });

    test("delta race: streaming deltas arriving during refresh are preserved", () async {
      final cubit = buildCubit();
      addTearDown(cubit.close);

      await _awaitLoaded(cubit);
      clearInteractions(mockSourceRepository);
      clearInteractions(mockSessionApi);

      final messagesCompleter = Completer<ApiResponse<MessageWithPartsResponse>>();
      when(
        () => mockSourceRepository.getMessages(
          computer: any(named: "computer"),
          sessionId: sessionId,
          limit: any(named: "limit"),
          before: any(named: "before"),
          storedOnly: any(named: "storedOnly"),
        ),
      ).thenAnswer((_) => messagesCompleter.future);
      when(
        () => mockSourceRepository.getPendingQuestions(sessionId: sessionId),
      ).thenAnswer((_) async => ApiResponse.success(const PendingQuestionResponse(data: <PendingQuestion>[])));
      when(
        () => mockSourceRepository.getChildren(
          computer: any(named: "computer"),
          sessionId: sessionId,
        ),
      ).thenAnswer((_) async => ApiResponse.success(const SessionListResponse(items: <Session>[])));
      when(
        () => mockSourceRepository.getSessionStatuses(computer: const ConnectedComputer()),
      ).thenAnswer(
        (_) async => ApiResponse.success(const SessionStatusResponse(statuses: <String, SessionStatus>{})),
      );
      when(
        () => mockSessionApi.listAgents(
          projectId: any(named: "projectId"),
          pluginId: any(named: "pluginId"),
        ),
      ).thenAnswer((_) async => ApiResponse.success(Agents(agents: _agents())));
      when(
        () => mockSessionApi.listProviders(
          projectId: any(named: "projectId"),
          pluginId: any(named: "pluginId"),
        ),
      ).thenAnswer((_) async => ApiResponse.success(_providers()));

      final emitted = <SessionDetailState>[];
      final sub = cubit.stream.listen(emitted.add);
      addTearDown(sub.cancel);

      mockConnectionService.emitDataMayBeStale();
      await pumpEventQueue();

      sessionEvents.add(
        const SesoriMessagePartDelta(
          sessionID: sessionId,
          messageID: "msg-1",
          partID: "part-race",
          field: "text",
          delta: "delta-during-refresh",
        ),
      );
      await pumpEventQueue();

      messagesCompleter.complete(
        ApiResponse.success(
          MessageWithPartsResponse(
            messages: [_messageWithParts(messageId: "msg-race")],
            nextCursor: null,
            userMessagesBefore: null,
            promptBefore: null,
            replayedPromptDefaults: null,
            cannotContinueMessage: null,
          ),
        ),
      );
      await pumpEventQueue();

      final refreshed = emitted.last as SessionDetailLoaded;
      expect(refreshed.isRefreshing, isFalse);
      expect(refreshed.messages.first.info.id, "msg-race");
      expect(refreshed.streamingText, {"part-race": "delta-during-refresh"});
    });

    test("a session update during a refresh outlives the metadata fetched before it", () async {
      final cubit = buildCubit();
      addTearDown(cubit.close);

      await _awaitLoaded(cubit);
      final fetched = (cubit.state as SessionDetailLoaded).session;
      expect(fetched.approvalOverride, isNull);

      final messagesCompleter = Completer<ApiResponse<MessageWithPartsResponse>>();
      when(
        () => mockSourceRepository.getMessages(
          computer: any(named: "computer"),
          sessionId: sessionId,
          limit: any(named: "limit"),
          before: any(named: "before"),
          storedOnly: any(named: "storedOnly"),
        ),
      ).thenAnswer((_) => messagesCompleter.future);

      mockConnectionService.emitDataMayBeStale();
      await pumpEventQueue();

      sessionEvents.add(SesoriSessionUpdated(info: fetched.copyWith(approvalOverride: SessionApprovalMode.yolo)));
      await pumpEventQueue();

      messagesCompleter.complete(
        ApiResponse.success(
          MessageWithPartsResponse(
            messages: [_messageWithParts(messageId: "msg-race")],
            nextCursor: null,
            userMessagesBefore: null,
            promptBefore: null,
            replayedPromptDefaults: null,
            cannotContinueMessage: null,
          ),
        ),
      );
      await pumpEventQueue();

      final refreshed = cubit.state as SessionDetailLoaded;
      expect(refreshed.isRefreshing, isFalse);
      expect(refreshed.messages.first.info.id, "msg-race");
      expect(refreshed.session.approvalOverride, SessionApprovalMode.yolo);
    });

    test("option failure retains the prior snapshot while waiting for retry", () async {
      final cubit = buildCubit();
      addTearDown(cubit.close);

      await _awaitLoaded(cubit);

      when(
        () => mockSourceRepository.getMessages(
          computer: any(named: "computer"),
          sessionId: sessionId,
          limit: any(named: "limit"),
          before: any(named: "before"),
          storedOnly: any(named: "storedOnly"),
        ),
      ).thenAnswer(
        (_) async => ApiResponse.success(
          MessageWithPartsResponse(
            messages: [_messageWithParts(messageId: "msg-provider-fallback")],
            nextCursor: null,
            userMessagesBefore: null,
            promptBefore: null,
            replayedPromptDefaults: null,
            cannotContinueMessage: null,
          ),
        ),
      );
      when(
        () => mockSessionApi.listProviders(
          projectId: any(named: "projectId"),
          pluginId: any(named: "pluginId"),
        ),
      ).thenAnswer((_) async => ApiResponse.error(ApiError.generic()));

      mockConnectionService.emitDataMayBeStale();
      await pumpEventQueue();

      final loaded = cubit.state as SessionDetailLoaded;
      expect(loaded.isRefreshing, isFalse);
      expect(loaded.messages.first.info.id, "msg-1");
      expect(loaded.availableProviders, _providers().items);
    });

    test("stale signal is ignored when state is SessionDetailLoading", () async {
      final messagesCompleter = Completer<ApiResponse<MessageWithPartsResponse>>();
      when(
        () => mockSourceRepository.getMessages(
          computer: any(named: "computer"),
          sessionId: sessionId,
          limit: any(named: "limit"),
          before: any(named: "before"),
          storedOnly: any(named: "storedOnly"),
        ),
      ).thenAnswer((_) => messagesCompleter.future);

      final cubit = buildCubit();

      mockConnectionService.emitDataMayBeStale();
      await pumpEventQueue();

      verify(
        () => mockSourceRepository.getMessages(
          computer: any(named: "computer"),
          sessionId: sessionId,
          limit: any(named: "limit"),
          before: any(named: "before"),
          storedOnly: any(named: "storedOnly"),
        ),
      ).called(1);
      verify(() => mockSourceRepository.getPendingQuestions(sessionId: sessionId)).called(1);
      verify(() => mockSourceRepository.getPendingPermissions(sessionId: any(named: "sessionId"))).called(1);
      verify(
        () => mockSourceRepository.getChildren(
          computer: any(named: "computer"),
          sessionId: sessionId,
        ),
      ).called(1);
      verify(() => mockSourceRepository.getSessionStatuses(computer: const ConnectedComputer())).called(1);
      verify(
        () => mockSessionApi.listAgents(
          projectId: any(named: "projectId"),
          pluginId: "plugin-1",
        ),
      ).called(1);
      verify(
        () => mockSessionApi.listProviders(
          projectId: any(named: "projectId"),
          pluginId: "plugin-1",
        ),
      ).called(1);

      messagesCompleter.complete(
        ApiResponse.success(
          MessageWithPartsResponse(
            messages: [_messageWithParts()],
            nextCursor: null,
            userMessagesBefore: null,
            promptBefore: null,
            replayedPromptDefaults: null,
            cannotContinueMessage: null,
          ),
        ),
      );
      await _awaitLoaded(cubit);
      await cubit.close();
    });

    test("stale signal is ignored when state is SessionDetailFailed", () async {
      when(
        () => mockSourceRepository.getMessages(
          computer: any(named: "computer"),
          sessionId: sessionId,
          limit: any(named: "limit"),
          before: any(named: "before"),
          storedOnly: any(named: "storedOnly"),
        ),
      ).thenAnswer((_) async => ApiResponse.error(ApiError.generic()));

      final cubit = buildCubit();
      addTearDown(cubit.close);

      await _awaitFailed(cubit);
      mockConnectionService.emitDataMayBeStale();
      await pumpEventQueue();

      verify(
        () => mockSourceRepository.getMessages(
          computer: any(named: "computer"),
          sessionId: sessionId,
          limit: any(named: "limit"),
          before: any(named: "before"),
          storedOnly: any(named: "storedOnly"),
        ),
      ).called(1);
      expect(cubit.state, isA<SessionDetailFailed>());
    });

    test(
      "silent refresh failure logs warning and resets isRefreshing to false without changing state",
      () async {
        final logs = <String>[];
        final previousLogLevel = logLevel;
        setLogLevel(LogLevel.debug);
        addTearDown(() => setLogLevel(previousLogLevel));
        final cubit = runZoned(
          buildCubit,
          zoneSpecification: ZoneSpecification(
            print: (self, parent, zone, line) => logs.add(line),
          ),
        );
        addTearDown(cubit.close);

        await _awaitLoaded(cubit);
        final before = cubit.state as SessionDetailLoaded;
        final error = StateError("silent refresh sentinel");

        when(
          () => mockSourceRepository.getMessages(
            computer: any(named: "computer"),
            sessionId: sessionId,
            limit: any(named: "limit"),
            before: any(named: "before"),
            storedOnly: any(named: "storedOnly"),
          ),
        ).thenThrow(error);

        final emitted = <SessionDetailState>[];
        final sub = cubit.stream.listen(emitted.add);
        addTearDown(sub.cancel);

        mockConnectionService.emitDataMayBeStale();
        await pumpEventQueue();

        expect(emitted.length, 2);
        expect((emitted.first as SessionDetailLoaded).isRefreshing, isTrue);
        final afterFailure = emitted.last as SessionDetailLoaded;
        expect(afterFailure.isRefreshing, isFalse);
        expect(afterFailure.messages, before.messages);
        expect(afterFailure.selectedAgent, before.selectedAgent);
        expect(afterFailure.selectedAgentModel, before.selectedAgentModel);
        expect(logs, contains(contains("Silent refresh failed: Bad state: silent refresh sentinel")));
        expect(logs, contains(contains("SessionDetailCubit._doSilentRefresh")));
        expect(
          logs,
          contains(
            allOf(
              contains("[session-refresh] action=completed trigger=data_may_be_stale"),
              contains("result=failed"),
            ),
          ),
        );
        expect(
          logs.where((line) => line.startsWith("[session-refresh]")),
          everyElement(isNot(contains("silent refresh sentinel"))),
        );
      },
    );

    test("a failed leading stale refresh retries until a snapshot succeeds", () {
      fakeAsync((FakeAsync async) {
        final cubit = buildCubit(eventRefreshMinInterval: _cooldown);

        _settleLoaded(async: async, cubit: cubit);
        reset(mockSourceRepository);
        reset(mockSessionApi);
        _stubLoadApis(mockSourceRepository, optionsApi: mockSessionApi, sessionId: sessionId);
        when(
          () => mockSessionApi.listCommands(
            projectId: any(named: "projectId"),
            pluginId: any(named: "pluginId"),
          ),
        ).thenAnswer(
          (_) async => ApiResponse.success(const CommandListResponse(items: <CommandInfo>[])),
        );
        var messageLoads = 0;
        when(
          () => mockSourceRepository.getMessages(
            computer: any(named: "computer"),
            sessionId: any(named: "sessionId"),
            limit: any(named: "limit"),
            before: any(named: "before"),
            storedOnly: any(named: "storedOnly"),
          ),
        ).thenAnswer((_) async {
          messageLoads++;
          if (messageLoads == 1) {
            return ApiResponse.error(ApiError.generic());
          }
          return ApiResponse.success(
            MessageWithPartsResponse(
              messages: [_messageWithParts()],
              nextCursor: null,
              userMessagesBefore: null,
              promptBefore: null,
              replayedPromptDefaults: null,
              cannotContinueMessage: null,
            ),
          );
        });

        mockConnectionService.emitDataMayBeStale();
        async.elapse(Duration.zero);
        expect(messageLoads, 1);

        // The cooldown elapses and the restored staleness produces the retry.
        async.elapse(_cooldown);
        expect(messageLoads, 2);

        // The successful retry consumed the signal; later windows stay quiet.
        async.elapse(_cooldown * 2);
        expect(messageLoads, 2);

        _completeCleanup(async: async, futures: [cubit.close()]);
      });
    });

    test("an option load failure preserves catalogs and retries until options load", () {
      fakeAsync((FakeAsync async) {
        final cubit = buildCubit(eventRefreshMinInterval: _cooldown);

        _settleLoaded(async: async, cubit: cubit);
        final before = cubit.state as SessionDetailLoaded;
        var providerLoads = 0;
        when(
          () => mockSessionApi.listProviders(
            projectId: any(named: "projectId"),
            pluginId: any(named: "pluginId"),
          ),
        ).thenAnswer((_) async {
          providerLoads++;
          return providerLoads == 1
              ? ApiResponse<ProviderListResponse>.error(ApiError.generic())
              : ApiResponse.success(_providers());
        });

        mockConnectionService.emitDataMayBeStale();
        async.elapse(Duration.zero);

        expect(providerLoads, 1);
        final afterFailure = cubit.state as SessionDetailLoaded;
        expect(afterFailure.availableAgents, before.availableAgents);
        expect(afterFailure.availableProviders, before.availableProviders);
        expect(afterFailure.availableCommands, before.availableCommands);

        // The cooldown elapses and the retained staleness retries the options.
        async.elapse(_cooldown);
        expect(providerLoads, 2);

        // The successful retry consumed the signal; later windows stay quiet.
        async.elapse(_cooldown * 2);
        expect(providerLoads, 2);

        _completeCleanup(async: async, futures: [cubit.close()]);
      });
    });

    test("a disconnected failed refresh waits for reconnect instead of retrying each cooldown", () async {
      late final SessionDetailCubit cubit;
      late final StreamSubscription<SessionDetailState> sub;
      fakeAsync((FakeAsync async) {
        cubit = buildCubit(eventRefreshMinInterval: _cooldown);

        _settleLoaded(async: async, cubit: cubit);
        reset(mockSourceRepository);
        reset(mockSessionApi);
        _stubLoadApis(mockSourceRepository, optionsApi: mockSessionApi, sessionId: sessionId);
        when(
          () => mockSessionApi.listCommands(
            projectId: any(named: "projectId"),
            pluginId: any(named: "pluginId"),
          ),
        ).thenAnswer(
          (_) async => ApiResponse.success(const CommandListResponse(items: <CommandInfo>[])),
        );

        final firstMessages = Completer<ApiResponse<MessageWithPartsResponse>>();
        var messageLoads = 0;
        when(
          () => mockSourceRepository.getMessages(
            computer: any(named: "computer"),
            sessionId: any(named: "sessionId"),
            limit: any(named: "limit"),
            before: any(named: "before"),
            storedOnly: any(named: "storedOnly"),
          ),
        ).thenAnswer((_) {
          messageLoads++;
          if (messageLoads == 1) return firstMessages.future;
          return Future.value(
            ApiResponse.success(
              MessageWithPartsResponse(
                messages: [_messageWithParts()],
                nextCursor: null,
                userMessagesBefore: null,
                promptBefore: null,
                replayedPromptDefaults: null,
                cannotContinueMessage: null,
              ),
            ),
          );
        });

        final emitted = <SessionDetailState>[];
        sub = cubit.stream.listen(emitted.add);

        mockConnectionService.emitDataMayBeStale();
        async.elapse(Duration.zero);
        connectionStatus.add(connectionLostStatus);
        firstMessages.complete(ApiResponse.error(ApiError.generic()));

        // Several cooldown windows pass while disconnected: no retry fires.
        async.elapse(_cooldown * 3);
        expect(messageLoads, 1);
        // One refresh started. The drop itself only marks the bridge's
        // capabilities unresolved on the refreshing state.
        final loaded = emitted.whereType<SessionDetailLoaded>().toList();
        final refreshStarts = [
          for (var i = 0; i < loaded.length; i++)
            if (loaded[i].isRefreshing && (i == 0 || !loaded[i - 1].isRefreshing)) loaded[i],
        ];
        expect(refreshStarts, hasLength(1));
        expect(loaded.last.supportsFileUploads, isNull);

        connectionStatus.add(connectedStatus);
        async.elapse(Duration.zero);
        expect(messageLoads, 2);
      });
      await sub.cancel();
      await cubit.close();
    });

    test("concurrent stale signals are coalesced (single API call)", () async {
      final cubit = buildCubit();
      addTearDown(cubit.close);

      await _awaitLoaded(cubit);
      reset(mockSourceRepository);
      reset(mockSessionApi);

      final messagesCompleter = Completer<ApiResponse<MessageWithPartsResponse>>();
      when(
        () => mockSourceRepository.getMessages(
          computer: any(named: "computer"),
          sessionId: sessionId,
          limit: any(named: "limit"),
          before: any(named: "before"),
          storedOnly: any(named: "storedOnly"),
        ),
      ).thenAnswer((_) => messagesCompleter.future);
      when(
        () => mockSourceRepository.getPendingQuestions(sessionId: sessionId),
      ).thenAnswer((_) async => ApiResponse.success(const PendingQuestionResponse(data: <PendingQuestion>[])));
      when(
        () => mockSourceRepository.getPendingPermissions(sessionId: any(named: "sessionId")),
      ).thenAnswer((_) async => ApiResponse.success(const PendingPermissionResponse(data: <PendingPermission>[])));
      when(
        () => mockSourceRepository.getChildren(
          computer: any(named: "computer"),
          sessionId: sessionId,
        ),
      ).thenAnswer((_) async => ApiResponse.success(const SessionListResponse(items: <Session>[])));
      when(
        () => mockSourceRepository.getSessionStatuses(computer: const ConnectedComputer()),
      ).thenAnswer(
        (_) async => ApiResponse.success(const SessionStatusResponse(statuses: <String, SessionStatus>{})),
      );
      when(
        () => mockSessionApi.listAgents(
          projectId: any(named: "projectId"),
          pluginId: any(named: "pluginId"),
        ),
      ).thenAnswer((_) async => ApiResponse.success(Agents(agents: _agents())));
      when(
        () => mockSessionApi.listProviders(
          projectId: any(named: "projectId"),
          pluginId: any(named: "pluginId"),
        ),
      ).thenAnswer((_) async => ApiResponse.success(_providers()));
      when(
        () => mockSessionApi.listCommands(
          projectId: any(named: "projectId"),
          pluginId: any(named: "pluginId"),
        ),
      ).thenAnswer(
        (_) async => ApiResponse.success(const CommandListResponse(items: <CommandInfo>[])),
      );

      mockConnectionService.emitDataMayBeStale();
      mockConnectionService.emitDataMayBeStale();
      await pumpEventQueue();

      messagesCompleter.complete(
        ApiResponse.success(
          MessageWithPartsResponse(
            messages: [_messageWithParts(messageId: "msg-coalesced")],
            nextCursor: null,
            userMessagesBefore: null,
            promptBefore: null,
            replayedPromptDefaults: null,
            cannotContinueMessage: null,
          ),
        ),
      );
      await pumpEventQueue();

      verify(
        () => mockSourceRepository.getMessages(
          computer: any(named: "computer"),
          sessionId: sessionId,
          limit: any(named: "limit"),
          before: any(named: "before"),
          storedOnly: any(named: "storedOnly"),
        ),
      ).called(1);
      verify(() => mockSourceRepository.getPendingQuestions(sessionId: sessionId)).called(1);
      verify(() => mockSourceRepository.getPendingPermissions(sessionId: any(named: "sessionId"))).called(1);
      verify(
        () => mockSourceRepository.getChildren(
          computer: any(named: "computer"),
          sessionId: sessionId,
        ),
      ).called(1);
      verify(() => mockSourceRepository.getSessionStatuses(computer: const ConnectedComputer())).called(1);
      verify(
        () => mockSessionApi.listAgents(
          projectId: any(named: "projectId"),
          pluginId: "plugin-1",
        ),
      ).called(1);
      verify(
        () => mockSessionApi.listProviders(
          projectId: any(named: "projectId"),
          pluginId: "plugin-1",
        ),
      ).called(1);
    });

    test("staleness bursts inside the cooldown collapse into one immediate and one trailing refresh", () {
      fakeAsync((FakeAsync async) {
        final cubit = buildCubit(eventRefreshMinInterval: _cooldown);

        _settleLoaded(async: async, cubit: cubit);
        reset(mockSourceRepository);
        reset(mockSessionApi);
        _stubLoadApis(mockSourceRepository, optionsApi: mockSessionApi, sessionId: sessionId);
        when(
          () => mockSessionApi.listCommands(
            projectId: any(named: "projectId"),
            pluginId: any(named: "pluginId"),
          ),
        ).thenAnswer(
          (_) async => ApiResponse.success(const CommandListResponse(items: <CommandInfo>[])),
        );

        // A burst of staleness signals: the first refreshes immediately, the
        // rest queue behind the cooldown.
        mockConnectionService.emitDataMayBeStale();
        mockConnectionService.emitDataMayBeStale();
        mockConnectionService.emitDataMayBeStale();
        async.elapse(Duration.zero);
        verify(
          () => mockSourceRepository.getMessages(
            computer: any(named: "computer"),
            sessionId: any(named: "sessionId"),
            limit: any(named: "limit"),
            before: any(named: "before"),
            storedOnly: any(named: "storedOnly"),
          ),
        ).called(1);

        // Once the cooldown elapses, the queued signals collapse into exactly
        // one trailing refresh...
        async.elapse(_cooldown);
        verify(
          () => mockSourceRepository.getMessages(
            computer: any(named: "computer"),
            sessionId: any(named: "sessionId"),
            limit: any(named: "limit"),
            before: any(named: "before"),
            storedOnly: any(named: "storedOnly"),
          ),
        ).called(1);

        // ...and a drained queue schedules nothing further.
        async.elapse(_cooldown * 2);
        verifyNever(
          () => mockSourceRepository.getMessages(
            computer: any(named: "computer"),
            sessionId: any(named: "sessionId"),
            limit: any(named: "limit"),
            before: any(named: "before"),
            storedOnly: any(named: "storedOnly"),
          ),
        );

        _completeCleanup(async: async, futures: [cubit.close()]);
      });
    });

    test("a queued signal survives a refresh that outlives the cooldown window", () {
      fakeAsync((FakeAsync async) {
        final cubit = buildCubit(eventRefreshMinInterval: _cooldown);

        _settleLoaded(async: async, cubit: cubit);
        reset(mockSourceRepository);
        reset(mockSessionApi);
        _stubLoadApis(mockSourceRepository, optionsApi: mockSessionApi, sessionId: sessionId);
        when(
          () => mockSessionApi.listCommands(
            projectId: any(named: "projectId"),
            pluginId: any(named: "pluginId"),
          ),
        ).thenAnswer(
          (_) async => ApiResponse.success(const CommandListResponse(items: <CommandInfo>[])),
        );

        // Hold the first refresh's message fetch so the refresh itself spans
        // the entire cooldown window.
        final messagesCompleter = Completer<ApiResponse<MessageWithPartsResponse>>();
        when(
          () => mockSourceRepository.getMessages(
            computer: any(named: "computer"),
            sessionId: any(named: "sessionId"),
            limit: any(named: "limit"),
            before: any(named: "before"),
            storedOnly: any(named: "storedOnly"),
          ),
        ).thenAnswer((_) => messagesCompleter.future);

        mockConnectionService.emitDataMayBeStale();
        mockConnectionService.emitDataMayBeStale();
        async.elapse(Duration.zero);
        verify(
          () => mockSourceRepository.getMessages(
            computer: any(named: "computer"),
            sessionId: any(named: "sessionId"),
            limit: any(named: "limit"),
            before: any(named: "before"),
            storedOnly: any(named: "storedOnly"),
          ),
        ).called(1);

        // The cooldown elapses while the first refresh is still in flight; the
        // queued signal must be retained, not silently coalesced into the
        // stale in-flight run.
        async.elapse(_cooldown);
        when(
          () => mockSourceRepository.getMessages(
            computer: any(named: "computer"),
            sessionId: any(named: "sessionId"),
            limit: any(named: "limit"),
            before: any(named: "before"),
            storedOnly: any(named: "storedOnly"),
          ),
        ).thenAnswer(
          (_) async => ApiResponse.success(
            MessageWithPartsResponse(
              messages: [_messageWithParts()],
              nextCursor: null,
              userMessagesBefore: null,
              promptBefore: null,
              replayedPromptDefaults: null,
              cannotContinueMessage: null,
            ),
          ),
        );
        messagesCompleter.complete(
          ApiResponse.success(
            MessageWithPartsResponse(
              messages: [_messageWithParts()],
              nextCursor: null,
              userMessagesBefore: null,
              promptBefore: null,
              replayedPromptDefaults: null,
              cannotContinueMessage: null,
            ),
          ),
        );

        // Once the next window elapses, the retained signal produces the
        // trailing refresh against fresh data.
        async.elapse(_cooldown * 2);
        verify(
          () => mockSourceRepository.getMessages(
            computer: any(named: "computer"),
            sessionId: any(named: "sessionId"),
            limit: any(named: "limit"),
            before: any(named: "before"),
            storedOnly: any(named: "storedOnly"),
          ),
        ).called(1);

        _completeCleanup(async: async, futures: [cubit.close()]);
      });
    });

    test("the trailing refresh runs as soon as a slow refresh completes, not a window later", () {
      fakeAsync((FakeAsync async) {
        final cubit = buildCubit(eventRefreshMinInterval: _cooldown);

        _settleLoaded(async: async, cubit: cubit);
        reset(mockSourceRepository);
        reset(mockSessionApi);
        _stubLoadApis(mockSourceRepository, optionsApi: mockSessionApi, sessionId: sessionId);
        when(
          () => mockSessionApi.listCommands(
            projectId: any(named: "projectId"),
            pluginId: any(named: "pluginId"),
          ),
        ).thenAnswer(
          (_) async => ApiResponse.success(const CommandListResponse(items: <CommandInfo>[])),
        );

        final messagesCompleter = Completer<ApiResponse<MessageWithPartsResponse>>();
        when(
          () => mockSourceRepository.getMessages(
            computer: any(named: "computer"),
            sessionId: any(named: "sessionId"),
            limit: any(named: "limit"),
            before: any(named: "before"),
            storedOnly: any(named: "storedOnly"),
          ),
        ).thenAnswer((_) => messagesCompleter.future);

        mockConnectionService.emitDataMayBeStale();
        mockConnectionService.emitDataMayBeStale();
        // The minimum interval elapses while the first refresh is still in
        // flight.
        async.elapse(_cooldown);
        verify(
          () => mockSourceRepository.getMessages(
            computer: any(named: "computer"),
            sessionId: any(named: "sessionId"),
            limit: any(named: "limit"),
            before: any(named: "before"),
            storedOnly: any(named: "storedOnly"),
          ),
        ).called(1);

        // When the slow refresh finally completes, the queued trailing refresh
        // must start right away rather than waiting out another full cooldown
        // window.
        when(
          () => mockSourceRepository.getMessages(
            computer: any(named: "computer"),
            sessionId: any(named: "sessionId"),
            limit: any(named: "limit"),
            before: any(named: "before"),
            storedOnly: any(named: "storedOnly"),
          ),
        ).thenAnswer(
          (_) async => ApiResponse.success(
            MessageWithPartsResponse(
              messages: [_messageWithParts()],
              nextCursor: null,
              userMessagesBefore: null,
              promptBefore: null,
              replayedPromptDefaults: null,
              cannotContinueMessage: null,
            ),
          ),
        );
        messagesCompleter.complete(
          ApiResponse.success(
            MessageWithPartsResponse(
              messages: [_messageWithParts()],
              nextCursor: null,
              userMessagesBefore: null,
              promptBefore: null,
              replayedPromptDefaults: null,
              cannotContinueMessage: null,
            ),
          ),
        );
        async.elapse(Duration.zero);
        verify(
          () => mockSourceRepository.getMessages(
            computer: any(named: "computer"),
            sessionId: any(named: "sessionId"),
            limit: any(named: "limit"),
            before: any(named: "before"),
            storedOnly: any(named: "storedOnly"),
          ),
        ).called(1);

        _completeCleanup(async: async, futures: [cubit.close()]);
      });
    });

    test("the queue is held while hidden and consumed by the resume refresh", () {
      fakeAsync((FakeAsync async) {
        final lifecycle = FakeLifecycleSource();
        final cubit = buildCubit(lifecycleSource: lifecycle, eventRefreshMinInterval: _cooldown);

        _settleLoaded(async: async, cubit: cubit);
        reset(mockSourceRepository);
        reset(mockSessionApi);
        _stubLoadApis(mockSourceRepository, optionsApi: mockSessionApi, sessionId: sessionId);
        when(
          () => mockSessionApi.listCommands(
            projectId: any(named: "projectId"),
            pluginId: any(named: "pluginId"),
          ),
        ).thenAnswer(
          (_) async => ApiResponse.success(const CommandListResponse(items: <CommandInfo>[])),
        );

        mockConnectionService.emitDataMayBeStale();
        mockConnectionService.emitDataMayBeStale();
        async.elapse(Duration.zero);
        verify(
          () => mockSourceRepository.getMessages(
            computer: any(named: "computer"),
            sessionId: any(named: "sessionId"),
            limit: any(named: "limit"),
            before: any(named: "before"),
            storedOnly: any(named: "storedOnly"),
          ),
        ).called(1);

        // Backgrounding cancels the cooldown: the queued trailing refresh must
        // not spend the radio while the app is hidden.
        lifecycle.emitState(LifecycleState.paused);
        async.elapse(_cooldown * 3);
        verifyNever(
          () => mockSourceRepository.getMessages(
            computer: any(named: "computer"),
            sessionId: any(named: "sessionId"),
            limit: any(named: "limit"),
            before: any(named: "before"),
            storedOnly: any(named: "storedOnly"),
          ),
        );

        // The resume bypass refresh consumes the held signal...
        lifecycle.emitState(LifecycleState.resumed);
        async.elapse(Duration.zero);
        verify(
          () => mockSourceRepository.getMessages(
            computer: any(named: "computer"),
            sessionId: any(named: "sessionId"),
            limit: any(named: "limit"),
            before: any(named: "before"),
            storedOnly: any(named: "storedOnly"),
          ),
        ).called(1);

        // ...so nothing further fires afterwards.
        async.elapse(_cooldown * 3);
        verifyNever(
          () => mockSourceRepository.getMessages(
            computer: any(named: "computer"),
            sessionId: any(named: "sessionId"),
            limit: any(named: "limit"),
            before: any(named: "before"),
            storedOnly: any(named: "storedOnly"),
          ),
        );

        _completeCleanup(async: async, futures: [cubit.close()]);
      });
    });

    test("a failed resume refresh preserves hidden staleness until a snapshot succeeds", () {
      fakeAsync((FakeAsync async) {
        final lifecycle = FakeLifecycleSource();
        final cubit = buildCubit(lifecycleSource: lifecycle, eventRefreshMinInterval: _cooldown);

        _settleLoaded(async: async, cubit: cubit);
        reset(mockSourceRepository);
        reset(mockSessionApi);
        _stubLoadApis(mockSourceRepository, optionsApi: mockSessionApi, sessionId: sessionId);
        when(
          () => mockSessionApi.listCommands(
            projectId: any(named: "projectId"),
            pluginId: any(named: "pluginId"),
          ),
        ).thenAnswer(
          (_) async => ApiResponse.success(const CommandListResponse(items: <CommandInfo>[])),
        );
        var messageLoads = 0;
        when(
          () => mockSourceRepository.getMessages(
            computer: any(named: "computer"),
            sessionId: any(named: "sessionId"),
            limit: any(named: "limit"),
            before: any(named: "before"),
            storedOnly: any(named: "storedOnly"),
          ),
        ).thenAnswer((_) async {
          messageLoads++;
          if (messageLoads == 1) {
            return ApiResponse.error(ApiError.generic());
          }
          return ApiResponse.success(
            MessageWithPartsResponse(
              messages: [_messageWithParts()],
              nextCursor: null,
              userMessagesBefore: null,
              promptBefore: null,
              replayedPromptDefaults: null,
              cannotContinueMessage: null,
            ),
          );
        });

        lifecycle.emitState(LifecycleState.paused);
        mockConnectionService.emitDataMayBeStale();
        async.elapse(_cooldown * 2);
        expect(messageLoads, 0);

        lifecycle.emitState(LifecycleState.resumed);
        async.elapse(Duration.zero);
        expect(messageLoads, 1);

        // The cooldown elapses and the preserved staleness retries.
        async.elapse(_cooldown);
        expect(messageLoads, 2);

        // The successful retry consumed the signal; later windows stay quiet.
        async.elapse(_cooldown * 2);
        expect(messageLoads, 2);

        _completeCleanup(async: async, futures: [cubit.close()]);
      });
    });

    test("a signal queued behind an in-flight refresh survives a pause/resume cycle", () {
      fakeAsync((FakeAsync async) {
        final lifecycle = FakeLifecycleSource();
        final cubit = buildCubit(lifecycleSource: lifecycle, eventRefreshMinInterval: _cooldown);

        _settleLoaded(async: async, cubit: cubit);
        reset(mockSourceRepository);
        reset(mockSessionApi);
        _stubLoadApis(mockSourceRepository, optionsApi: mockSessionApi, sessionId: sessionId);
        when(
          () => mockSessionApi.listCommands(
            projectId: any(named: "projectId"),
            pluginId: any(named: "pluginId"),
          ),
        ).thenAnswer(
          (_) async => ApiResponse.success(const CommandListResponse(items: <CommandInfo>[])),
        );

        final messagesCompleter = Completer<ApiResponse<MessageWithPartsResponse>>();
        when(
          () => mockSourceRepository.getMessages(
            computer: any(named: "computer"),
            sessionId: any(named: "sessionId"),
            limit: any(named: "limit"),
            before: any(named: "before"),
            storedOnly: any(named: "storedOnly"),
          ),
        ).thenAnswer((_) => messagesCompleter.future);

        // Refresh A starts and stays in flight; a second signal queues.
        mockConnectionService.emitDataMayBeStale();
        mockConnectionService.emitDataMayBeStale();
        async.elapse(Duration.zero);
        verify(
          () => mockSourceRepository.getMessages(
            computer: any(named: "computer"),
            sessionId: any(named: "sessionId"),
            limit: any(named: "limit"),
            before: any(named: "before"),
            storedOnly: any(named: "storedOnly"),
          ),
        ).called(1);

        // Pause cancels the cooldown (the only armed trailing trigger); the
        // resume bypass finds A still in flight and cannot start a refresh.
        lifecycle.emitState(LifecycleState.paused);
        lifecycle.emitState(LifecycleState.resumed);
        async.elapse(Duration.zero);

        // When A finally completes, the queued signal must still produce the
        // trailing refresh instead of being stranded.
        when(
          () => mockSourceRepository.getMessages(
            computer: any(named: "computer"),
            sessionId: any(named: "sessionId"),
            limit: any(named: "limit"),
            before: any(named: "before"),
            storedOnly: any(named: "storedOnly"),
          ),
        ).thenAnswer(
          (_) async => ApiResponse.success(
            MessageWithPartsResponse(
              messages: [_messageWithParts()],
              nextCursor: null,
              userMessagesBefore: null,
              promptBefore: null,
              replayedPromptDefaults: null,
              cannotContinueMessage: null,
            ),
          ),
        );
        messagesCompleter.complete(
          ApiResponse.success(
            MessageWithPartsResponse(
              messages: [_messageWithParts()],
              nextCursor: null,
              userMessagesBefore: null,
              promptBefore: null,
              replayedPromptDefaults: null,
              cannotContinueMessage: null,
            ),
          ),
        );
        async.elapse(Duration.zero);
        verify(
          () => mockSourceRepository.getMessages(
            computer: any(named: "computer"),
            sessionId: any(named: "sessionId"),
            limit: any(named: "limit"),
            before: any(named: "before"),
            storedOnly: any(named: "storedOnly"),
          ),
        ).called(1);

        _completeCleanup(async: async, futures: [cubit.close()]);
      });
    });
  });
}

void _stubLoadApis(
  MockSessionRepository sourceRepository, {
  required MockSessionApi optionsApi,
  required String sessionId,
}) {
  when(
    () => sourceRepository.getMessages(
      computer: any(named: "computer"),
      sessionId: any(named: "sessionId"),
      limit: any(named: "limit"),
      before: any(named: "before"),
      storedOnly: any(named: "storedOnly"),
    ),
  ).thenAnswer(
    (_) => Future<ApiResponse<MessageWithPartsResponse>>.value(
      ApiResponse.success(
        MessageWithPartsResponse(
          messages: [_messageWithParts()],
          nextCursor: null,
          userMessagesBefore: null,
          promptBefore: null,
          replayedPromptDefaults: null,
          cannotContinueMessage: null,
        ),
      ),
    ),
  );
  when(
    () => sourceRepository.getPendingQuestions(sessionId: any(named: "sessionId")),
  ).thenAnswer(
    (_) => Future<ApiResponse<PendingQuestionResponse>>.value(
      ApiResponse.success(const PendingQuestionResponse(data: <PendingQuestion>[])),
    ),
  );
  when(
    () => sourceRepository.getPendingPermissions(sessionId: any(named: "sessionId")),
  ).thenAnswer(
    (_) => Future<ApiResponse<PendingPermissionResponse>>.value(
      ApiResponse.success(const PendingPermissionResponse(data: <PendingPermission>[])),
    ),
  );
  when(
    () => sourceRepository.getChildren(
      computer: any(named: "computer"),
      sessionId: any(named: "sessionId"),
    ),
  ).thenAnswer(
    (_) => Future<ApiResponse<SessionListResponse>>.value(
      ApiResponse.success(const SessionListResponse(items: <Session>[])),
    ),
  );
  when(
    () => sourceRepository.getSessionStatuses(computer: const ConnectedComputer()),
  ).thenAnswer(
    (_) => Future<ApiResponse<SessionStatusResponse>>.value(
      ApiResponse.success(const SessionStatusResponse(statuses: <String, SessionStatus>{})),
    ),
  );
  when(
    () => optionsApi.listAgents(
      projectId: any(named: "projectId"),
      pluginId: any(named: "pluginId"),
    ),
  ).thenAnswer(
    (_) => Future<ApiResponse<Agents>>.value(ApiResponse.success(Agents(agents: _agents()))),
  );
  when(
    () => optionsApi.listProviders(
      projectId: any(named: "projectId"),
      pluginId: any(named: "pluginId"),
    ),
  ).thenAnswer(
    (_) => Future<ApiResponse<ProviderListResponse>>.value(ApiResponse.success(_providers())),
  );
}

MessageWithParts _messageWithParts({String messageId = "msg-1"}) {
  return MessageWithParts(
    info: Message.assistant(
      id: messageId,
      sessionID: "session-1",
      agent: null,
      modelID: null,
      providerID: null,
      time: null,
      notice: null,
    ),
    parts: const [],
  );
}

List<AgentInfo> _agents() {
  return const [
    AgentInfo(name: "coder", description: "A coding assistant", model: null, mode: AgentMode.primary),
    AgentInfo(name: "oracle", description: "Answers questions", model: null, mode: AgentMode.primary),
    AgentInfo(name: "Plan", description: "Plans before editing", model: null, mode: AgentMode.primary),
  ];
}

/// [_providers] with its one model offering [variants].
ProviderListResponse _providersOfferingSonnetVariants({required List<String> variants}) {
  final anthropic = _providers().items.single;
  return ProviderListResponse(
    connectedOnly: false,
    items: [
      anthropic.copyWith(
        models: {
          for (final entry in anthropic.models.entries) entry.key: entry.value.copyWith(variants: variants),
        },
      ),
    ],
  );
}

ProviderListResponse _providers() {
  return const ProviderListResponse(
    connectedOnly: false,
    items: [
      ProviderInfo(
        id: "anthropic",
        name: "Anthropic",
        defaultModelID: "claude-3-5-sonnet",
        models: {
          "claude-3-5-sonnet": ProviderModel(
            fastMode: null,
            id: "claude-3-5-sonnet",
            providerID: "anthropic",
            name: "Claude 3.5 Sonnet",
            variants: [],
            defaultVariant: null,
            family: null,
            releaseDate: null,
          ),
        },
      ),
    ],
  );
}

void _settleLoaded({required FakeAsync async, required SessionDetailCubit cubit}) {
  async.elapse(Duration.zero);
  expect(
    cubit.state,
    isA<SessionDetailLoaded>(),
    reason: "initial load should settle synchronously under fake time",
  );
}

void _completeCleanup({required FakeAsync async, required List<Future<void>> futures}) {
  var completed = false;
  unawaited(Future.wait(futures).then((_) => completed = true));
  async.flushMicrotasks();
  expect(completed, isTrue, reason: "fake-time cleanup should complete");
}

Future<void> _awaitLoaded(SessionDetailCubit cubit) async {
  await awaitState(
    cubit: cubit,
    predicate: (state) => state is SessionDetailLoaded,
    description: "SessionDetailLoaded",
  );
}

Future<void> _awaitFailed(SessionDetailCubit cubit) async {
  await awaitState(
    cubit: cubit,
    predicate: (state) => state is SessionDetailFailed,
    description: "SessionDetailFailed",
  );
}
