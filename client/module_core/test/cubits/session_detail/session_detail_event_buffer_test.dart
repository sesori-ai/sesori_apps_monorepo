import "dart:async";
import "dart:typed_data";

import "package:mocktail/mocktail.dart";
import "package:rxdart/rxdart.dart";
import "package:sesori_auth/sesori_auth.dart";
import "package:sesori_dart_core/src/capabilities/server_connection/models/connection_status.dart";
import "package:sesori_dart_core/src/capabilities/server_connection/models/sse_event.dart";
import "package:sesori_dart_core/src/capabilities/server_connection/server_connection_config.dart";
import "package:sesori_dart_core/src/cubits/session_detail/local_send_phase.dart";
import "package:sesori_dart_core/src/cubits/session_detail/session_detail_cubit.dart";
import "package:sesori_dart_core/src/cubits/session_detail/session_detail_resolvers.dart";
import "package:sesori_dart_core/src/cubits/session_detail/session_detail_state.dart";
import "package:sesori_dart_core/src/foundation/models/composer/composer_attachment.dart";
import "package:sesori_dart_core/src/foundation/models/composer/composer_draft.dart";
import "package:sesori_dart_core/src/foundation/models/composer/queued_session_submission.dart";
import "package:sesori_dart_core/src/foundation/models/session_options/session_options_request_mode.dart";
import "package:sesori_dart_core/src/foundation/models/side_question_availability.dart";
import "package:sesori_dart_core/src/repositories/models/session_options_repository_result.dart";
import "package:sesori_dart_core/src/repositories/models/session_prompt_index_result.dart";
import "package:sesori_dart_core/src/services/queued_prompt_take_back_service.dart";
import "package:sesori_dart_core/src/services/session_abort_service.dart";
import "package:sesori_dart_core/src/services/session_approval_service.dart";
import "package:sesori_dart_core/src/services/session_auto_continuation_service.dart";
import "package:sesori_dart_core/src/services/session_detail_load_service.dart";
import "package:sesori_dart_core/src/services/session_interaction_calculator.dart";
import "package:sesori_shared/sesori_shared.dart";
import "package:test/test.dart";

import "../../helpers/test_helpers.dart";
import "staged_send_actions.dart";

const _sessionId = "session-1";

void main() {
  const connectedStatus = ConnectionStatus.connected(
    config: ServerConnectionConfig(relayUrl: "relay.example.com", authToken: "token", bridgeId: null),
    health: HealthResponse(healthy: true, version: "0.1.200", filesystemAccessDegraded: false),
  );

  setUpAll(() {
    registerAllFallbackValues();
    registerFallbackValue(NotificationCategory.aiInteraction);
    registerFallbackValue(PermissionReply.once);
  });

  group("SessionDetailCubit SSE event buffering", () {
    late MockSessionRepository mockSessionRepository;
    late MockConnectionService mockConnectionService;
    late MockNotificationCanceller mockNotificationCanceller;
    late MockPermissionRepository mockPermissionRepository;
    late StreamController<SesoriSessionEvent> sessionEvents;
    late StreamController<SseEvent> globalEvents;
    late BehaviorSubject<ConnectionStatus> connectionStatus;

    setUp(() {
      mockSessionRepository = MockSessionRepository();
      mockConnectionService = MockConnectionService();
      mockNotificationCanceller = MockNotificationCanceller();
      mockPermissionRepository = MockPermissionRepository();
      sessionEvents = StreamController<SesoriSessionEvent>.broadcast();
      globalEvents = StreamController<SseEvent>.broadcast();
      connectionStatus = BehaviorSubject<ConnectionStatus>.seeded(connectedStatus);
    });

    tearDown(() async {
      await sessionEvents.close();
      await globalEvents.close();
      await connectionStatus.close();
    });

    SessionDetailCubit createCubit({
      required SessionDetailLoadService loadService,
    }) {
      when(() => mockConnectionService.sessionEvents(_sessionId)).thenAnswer((_) => sessionEvents.stream);
      when(() => mockConnectionService.events).thenAnswer((_) => globalEvents.stream);
      when(() => mockConnectionService.status).thenAnswer((_) => connectionStatus);
      when(() => mockConnectionService.currentStatus).thenAnswer((_) => connectionStatus.value);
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
      ).thenAnswer((_) async => ApiResponse.success(null));

      final cubit = SessionDetailCubit(
        mockConnectionService,
        pluginManagementService: stubbedPluginManagementService(),
        interactionCalculator: const SessionInteractionCalculator(),
        loadService: loadService,
        sessionAbortService: SessionAbortService(repository: mockSessionRepository),
        takeBackService: QueuedPromptTakeBackService(
          sessionRepository: mockSessionRepository,
          composerDraftRepository: inMemoryComposerDraftRepository(),
        ),
        autoContinuationService: SessionAutoContinuationService(repository: mockSessionRepository),
        approvalService: SessionApprovalService(repository: mockSessionRepository),
        promptDispatcher: mockSessionRepository,
        permissionRepository: mockPermissionRepository,
        sessionViewingService: stubbedSessionViewingService(),
        lifecycleSource: FakeLifecycleSource(),
        composerDraftRepository: inMemoryComposerDraftRepository(),
        productAnalyticsService: stubbedProductAnalyticsService(),
        feedbackPromptService: FakeFeedbackPromptService(),
        sessionId: _sessionId,
        projectId: "project-1",
        notificationCanceller: mockNotificationCanceller,
        failureReporter: MockFailureReporter(),
        bridgeSettingsService: stubbedBridgeSettingsService(),
        sseEventTracker: MockSseEventTracker(),
        fileReferenceOpenService: MockFileReferenceOpenService(),
        composerRestore: MockMessageComposerRestoreService(),
        agentsService: stubbedSesoriAgentsService(),
        sessionLaunchService: inMemorySessionLaunchService(launchRepository: inMemorySessionLaunchRepository()),
      );
      addTearDown(cubit.close);
      return cubit;
    }

    test("buffers session-scoped SSE events during loading and replays after loaded", () async {
      final mockLoadService = MockSessionDetailLoadService();
      final completer = Completer<SessionDetailLoadResult>();

      when(
        () => mockLoadService.load(
          session: any(named: "session"),
          projectId: any(named: "projectId"),
        ),
      ).thenAnswer((_) => completer.future);

      final cubit = createCubit(loadService: mockLoadService);

      // Cubit starts in loading state
      expect(cubit.state, const SessionDetailState.loading(launchHandoff: null, seededComposer: null));

      // Emit a session-scoped event while still loading
      const updatedMessage = Message.assistant(
        id: "msg-1",
        sessionID: _sessionId,
        agent: "build",
        modelID: "gpt-4",
        providerID: "openai",
        time: null,
        notice: null,
      );
      sessionEvents.add(const SesoriMessageUpdated(info: updatedMessage));
      await Future<void>.delayed(Duration.zero);

      // Still loading — event should be buffered, not processed yet
      expect(cubit.state, const SessionDetailState.loading(launchHandoff: null, seededComposer: null));

      // Complete the load with an empty snapshot
      completer.complete(
        const SessionDetailLoadResult.loaded(
          snapshot: SessionDetailSnapshot(
            areOptionsStale: false,
            bridgeQueuedPrompts: [],
            pluginId: "opencode",
            supportsPromptAttachments: false,
            supportsFileUploads: false,
            offersSessionMcp: true,
            sideQuestions: SideQuestionAvailability.unresolved,
            messages: <MessageWithParts>[],
            olderMessagesCursor: null,
            userMessagesBefore: null,
            promptBefore: null,
            awaitingHarnessSync: false,
            pendingQuestions: <PendingQuestion>[],
            pendingPermissions: <PendingPermission>[],
            editsAutoAccepted: false,
            childSessions: <Session>[],
            statuses: <String, SessionStatus>{},
            agents: <AgentInfo>[],
            providerData: null,
            commands: <CommandInfo>[],
            canonicalSessionTitle: null,
            promptDefaults: null,
            isRootSession: true,
            isArchived: false,
            cannotContinueMessage: null,
            namesCommandInvocations: false,
            supportsRewind: false,
          ),
        ),
      );
      await _awaitLoaded(cubit);

      // The buffered event should have been replayed, adding the message
      final state = cubit.state as SessionDetailLoaded;
      expect(state.messages.length, 1);
      expect(state.messages.first.info.id, "msg-1");

      sessionEvents.add(
        const SesoriMessageUpdated(
          info: Message.assistant(
            id: "system-1",
            sessionID: _sessionId,
            agent: "automation",
            modelID: "automation-model",
            providerID: "automation-provider",
            sender: MessageSender.system,
            time: null,
            notice: null,
          ),
        ),
      );
      await Future<void>.delayed(Duration.zero);

      final afterSystem = cubit.state as SessionDetailLoaded;
      expect(afterSystem.messages.map((message) => message.info.id), ["msg-1", "system-1"]);
      expect(afterSystem.assistantAgentModel, state.assistantAgentModel);
    });

    test("a live error updates assistant model attribution", () async {
      final mockLoadService = MockSessionDetailLoadService();
      when(
        () => mockLoadService.load(
          session: any(named: "session"),
          projectId: any(named: "projectId"),
        ),
      ).thenAnswer(
        (_) async => const SessionDetailLoadResult.loaded(
          snapshot: SessionDetailSnapshot(
            areOptionsStale: false,
            bridgeQueuedPrompts: [],
            pluginId: "opencode",
            supportsPromptAttachments: false,
            supportsFileUploads: false,
            offersSessionMcp: true,
            sideQuestions: SideQuestionAvailability.unresolved,
            messages: [],
            olderMessagesCursor: null,
            userMessagesBefore: null,
            promptBefore: null,
            awaitingHarnessSync: false,
            pendingQuestions: [],
            pendingPermissions: [],
            editsAutoAccepted: false,
            childSessions: [],
            statuses: {},
            agents: [],
            providerData: null,
            commands: [],
            canonicalSessionTitle: null,
            promptDefaults: null,
            isRootSession: true,
            isArchived: false,
            cannotContinueMessage: null,
            namesCommandInvocations: false,
            supportsRewind: false,
          ),
        ),
      );
      final cubit = createCubit(loadService: mockLoadService);
      await _awaitLoaded(cubit);

      sessionEvents.add(
        const SesoriMessageUpdated(
          info: Message.error(
            id: "msg-error",
            sessionID: _sessionId,
            agent: "build",
            modelID: "test-model",
            providerID: "sesori-local",
            errorName: "ProviderError",
            errorMessage: "request failed",
            time: null,
          ),
        ),
      );
      await Future<void>.delayed(Duration.zero);

      final state = cubit.state as SessionDetailLoaded;
      expect(
        state.assistantAgentModel,
        const AgentModel(providerID: "sesori-local", modelID: "test-model", variant: null),
      );
    });

    test("buffers global SSE events during loading and replays after loaded", () async {
      final mockLoadService = MockSessionDetailLoadService();
      final completer = Completer<SessionDetailLoadResult>();

      when(
        () => mockLoadService.load(
          session: any(named: "session"),
          projectId: any(named: "projectId"),
        ),
      ).thenAnswer((_) => completer.future);

      final cubit = createCubit(loadService: mockLoadService);

      // Emit a global child-session event while still loading
      const childSession = Session(
        approvalOverride: null,
        autoContinuation: null,
        branchName: null,
        id: "child-1",
        pluginId: "plugin-1",
        projectID: "project-1",
        directory: "/home/user/my-project",
        parentID: _sessionId,
        title: "Child session",
        time: SessionTime(created: 1700000000000, updated: 1700000000000, archived: null),
        promptDefaults: null,
        lastUserActivityAt: null,
        pinOrder: null,
        scheduledTask: null,
        interruption: null,
        forkedFrom: null,
        accountId: null,
      );
      globalEvents.add(
        SseEvent(data: const SesoriSessionCreated(info: childSession)),
      );
      await Future<void>.delayed(Duration.zero);

      // Still loading
      expect(cubit.state, const SessionDetailState.loading(launchHandoff: null, seededComposer: null));

      // Complete the load
      completer.complete(
        const SessionDetailLoadResult.loaded(
          snapshot: SessionDetailSnapshot(
            areOptionsStale: false,
            bridgeQueuedPrompts: [],
            pluginId: "opencode",
            supportsPromptAttachments: false,
            supportsFileUploads: false,
            offersSessionMcp: true,
            sideQuestions: SideQuestionAvailability.unresolved,
            messages: <MessageWithParts>[],
            olderMessagesCursor: null,
            userMessagesBefore: null,
            promptBefore: null,
            awaitingHarnessSync: false,
            pendingQuestions: <PendingQuestion>[],
            pendingPermissions: <PendingPermission>[],
            editsAutoAccepted: false,
            childSessions: <Session>[],
            statuses: <String, SessionStatus>{},
            agents: <AgentInfo>[],
            providerData: null,
            commands: <CommandInfo>[],
            canonicalSessionTitle: null,
            promptDefaults: null,
            isRootSession: true,
            isArchived: false,
            cannotContinueMessage: null,
            namesCommandInvocations: false,
            supportsRewind: false,
          ),
        ),
      );
      await _awaitLoaded(cubit);

      // The buffered global event should have been replayed
      final state = cubit.state as SessionDetailLoaded;
      expect(state.children.length, 1);
      expect(state.children.first.id, "child-1");
    });

    test("re-reads the options cache when an options update arrives during loading", () async {
      final mockLoadService = MockSessionDetailLoadService();
      final loadCompleter = Completer<SessionDetailLoadResult>();

      when(
        () => mockLoadService.load(
          session: any(named: "session"),
          projectId: any(named: "projectId"),
        ),
      ).thenAnswer((_) => loadCompleter.future);
      when(
        () => mockSessionRepository.loadSessionOptions(
          projectId: "project-1",
          pluginId: "opencode",
          mode: SessionOptionsRequestMode.cacheOnly,
        ),
      ).thenAnswer(
        (_) async => SessionOptionsRepositoryAvailable(
          catalog: SessionOptionsCatalog(
            agents: const <AgentInfo>[],
            providers: const <ProviderInfo>[],
            providersConnectedOnly: true,
            commands: [testCommandInfo(name: "compact", template: "/compact")],
            lastUsedPromptDefaults: null,
          ),
          isStale: false,
        ),
      );

      final cubit = createCubit(loadService: mockLoadService);
      globalEvents.add(
        SseEvent(data: const SesoriSessionOptionsUpdated(pluginId: "cursor", projectId: null)),
      );
      globalEvents.add(
        SseEvent(data: const SesoriSessionOptionsUpdated(pluginId: "opencode", projectId: null)),
      );
      await Future<void>.delayed(Duration.zero);

      loadCompleter.complete(
        const SessionDetailLoadResult.loaded(
          snapshot: SessionDetailSnapshot(
            areOptionsStale: false,
            bridgeQueuedPrompts: [],
            pluginId: "opencode",
            supportsPromptAttachments: false,
            supportsFileUploads: false,
            offersSessionMcp: true,
            sideQuestions: SideQuestionAvailability.unresolved,
            messages: <MessageWithParts>[],
            olderMessagesCursor: null,
            userMessagesBefore: null,
            promptBefore: null,
            awaitingHarnessSync: false,
            pendingQuestions: <PendingQuestion>[],
            pendingPermissions: <PendingPermission>[],
            editsAutoAccepted: false,
            childSessions: <Session>[],
            statuses: <String, SessionStatus>{},
            agents: <AgentInfo>[],
            providerData: null,
            commands: <CommandInfo>[],
            canonicalSessionTitle: null,
            promptDefaults: null,
            isRootSession: true,
            isArchived: false,
            cannotContinueMessage: null,
            namesCommandInvocations: false,
            supportsRewind: false,
          ),
        ),
      );

      await _awaitLoadedWithCommand(cubit, command: "compact");
      verify(
        () => mockSessionRepository.loadSessionOptions(
          projectId: "project-1",
          pluginId: "opencode",
          mode: SessionOptionsRequestMode.cacheOnly,
        ),
      ).called(1);
      verifyNever(
        () => mockSessionRepository.loadSessionOptions(
          projectId: "project-1",
          pluginId: "cursor",
          mode: any(named: "mode"),
        ),
      );
      verifyNever(
        () => mockLoadService.reload(
          session: any(named: "session"),
          projectId: any(named: "projectId"),
        ),
      );
    });

    test("keeps the newest options catalog when re-reads finish out of order", () async {
      final mockLoadService = MockSessionDetailLoadService();
      when(
        () => mockLoadService.load(
          session: any(named: "session"),
          projectId: any(named: "projectId"),
        ),
      ).thenAnswer(
        (_) async => const SessionDetailLoadResult.loaded(
          snapshot: SessionDetailSnapshot(
            areOptionsStale: false,
            bridgeQueuedPrompts: [],
            pluginId: "opencode",
            supportsPromptAttachments: false,
            supportsFileUploads: false,
            offersSessionMcp: true,
            sideQuestions: SideQuestionAvailability.unresolved,
            messages: <MessageWithParts>[],
            olderMessagesCursor: null,
            userMessagesBefore: null,
            promptBefore: null,
            awaitingHarnessSync: false,
            pendingQuestions: <PendingQuestion>[],
            pendingPermissions: <PendingPermission>[],
            editsAutoAccepted: false,
            childSessions: <Session>[],
            statuses: <String, SessionStatus>{},
            agents: <AgentInfo>[],
            providerData: null,
            commands: <CommandInfo>[],
            canonicalSessionTitle: null,
            promptDefaults: null,
            isRootSession: true,
            isArchived: false,
            cannotContinueMessage: null,
            namesCommandInvocations: false,
            supportsRewind: false,
          ),
        ),
      );
      final responses = <Completer<SessionOptionsRepositoryResult>>[];
      when(
        () => mockSessionRepository.loadSessionOptions(
          projectId: "project-1",
          pluginId: "opencode",
          mode: SessionOptionsRequestMode.cacheOnly,
        ),
      ).thenAnswer((_) {
        final response = Completer<SessionOptionsRepositoryResult>();
        responses.add(response);
        return response.future;
      });

      SessionOptionsRepositoryResult catalogWith({required String command}) {
        return SessionOptionsRepositoryAvailable(
          catalog: SessionOptionsCatalog(
            agents: const <AgentInfo>[],
            providers: const <ProviderInfo>[],
            providersConnectedOnly: true,
            commands: [testCommandInfo(name: command, template: "/$command")],
            lastUsedPromptDefaults: null,
          ),
          isStale: false,
        );
      }

      final cubit = createCubit(loadService: mockLoadService);
      await _awaitLoaded(cubit);

      globalEvents.add(
        SseEvent(data: const SesoriSessionOptionsUpdated(pluginId: "opencode", projectId: null)),
      );
      await _awaitCondition(() => responses.length == 1);
      globalEvents.add(
        SseEvent(data: const SesoriSessionOptionsUpdated(pluginId: "opencode", projectId: null)),
      );
      await _awaitCondition(() => responses.length == 2);

      responses[1].complete(catalogWith(command: "newest"));
      await _awaitLoadedWithCommand(cubit, command: "newest");
      responses[0].complete(catalogWith(command: "stale"));
      await Future<void>.delayed(Duration.zero);

      final state = cubit.state as SessionDetailLoaded;
      expect(state.availableCommands.map((command) => command.name), ["newest"]);
    });

    test("silent refresh fails closed when attachment support is unresolved", () async {
      final mockLoadService = MockSessionDetailLoadService();
      SessionDetailSnapshot snapshot({required bool? supportsPromptAttachments}) {
        return SessionDetailSnapshot(
          areOptionsStale: false,
          bridgeQueuedPrompts: const [],
          pluginId: "codex",
          supportsPromptAttachments: supportsPromptAttachments,
          supportsFileUploads: false,
          offersSessionMcp: true,
          sideQuestions: SideQuestionAvailability.unresolved,
          messages: const <MessageWithParts>[],
          olderMessagesCursor: null,
          userMessagesBefore: null,
          promptBefore: null,
          awaitingHarnessSync: false,
          pendingQuestions: const <PendingQuestion>[],
          pendingPermissions: const <PendingPermission>[],
          editsAutoAccepted: false,
          childSessions: const <Session>[],
          statuses: const <String, SessionStatus>{},
          agents: const <AgentInfo>[],
          providerData: null,
          commands: const <CommandInfo>[],
          canonicalSessionTitle: null,
          promptDefaults: null,
          isRootSession: true,
          isArchived: false,
          cannotContinueMessage: null,
          namesCommandInvocations: false,
          supportsRewind: false,
        );
      }

      when(
        () => mockLoadService.load(
          session: any(named: "session"),
          projectId: any(named: "projectId"),
        ),
      ).thenAnswer(
        (_) async => SessionDetailLoadResult.loaded(
          snapshot: snapshot(supportsPromptAttachments: true),
        ),
      );
      when(
        () => mockLoadService.reload(
          session: any(named: "session"),
          projectId: any(named: "projectId"),
        ),
      ).thenAnswer(
        (_) async => SessionDetailLoadResult.loaded(
          snapshot: snapshot(supportsPromptAttachments: null),
        ),
      );

      final cubit = createCubit(loadService: mockLoadService);
      await _awaitLoaded(cubit);
      expect((cubit.state as SessionDetailLoaded).supportsPromptAttachments, isTrue);

      mockConnectionService.emitDataMayBeStale();
      await untilCalled(
        () => mockLoadService.reload(
          session: any(named: "session"),
          projectId: any(named: "projectId"),
        ),
      );
      await awaitState(
        cubit: cubit,
        predicate: (state) => state is SessionDetailLoaded && !state.isRefreshing,
        description: "completed refresh",
      );

      final refreshed = cubit.state as SessionDetailLoaded;
      expect(refreshed.isRefreshing, isFalse);
      expect(refreshed.supportsPromptAttachments, isNull);
    });

    test("file upload capability follows each load and is unresolved without the connection", () async {
      final mockLoadService = MockSessionDetailLoadService();
      SessionDetailSnapshot snapshot({required bool supportsFileUploads}) {
        return SessionDetailSnapshot(
          areOptionsStale: false,
          bridgeQueuedPrompts: const [],
          pluginId: "codex",
          supportsPromptAttachments: false,
          supportsFileUploads: supportsFileUploads,
          offersSessionMcp: true,
          sideQuestions: SideQuestionAvailability.unresolved,
          messages: const <MessageWithParts>[],
          olderMessagesCursor: null,
          userMessagesBefore: null,
          promptBefore: null,
          awaitingHarnessSync: false,
          pendingQuestions: const <PendingQuestion>[],
          pendingPermissions: const <PendingPermission>[],
          editsAutoAccepted: false,
          childSessions: const <Session>[],
          statuses: const <String, SessionStatus>{},
          agents: const <AgentInfo>[],
          providerData: null,
          commands: const <CommandInfo>[],
          canonicalSessionTitle: null,
          promptDefaults: null,
          isRootSession: true,
          isArchived: false,
          cannotContinueMessage: null,
          namesCommandInvocations: false,
          supportsRewind: false,
        );
      }

      when(
        () => mockLoadService.load(
          session: any(named: "session"),
          projectId: any(named: "projectId"),
        ),
      ).thenAnswer((_) async => SessionDetailLoadResult.loaded(snapshot: snapshot(supportsFileUploads: false)));
      when(
        () => mockLoadService.reload(
          session: any(named: "session"),
          projectId: any(named: "projectId"),
        ),
      ).thenAnswer((_) async => SessionDetailLoadResult.loaded(snapshot: snapshot(supportsFileUploads: true)));

      final cubit = createCubit(loadService: mockLoadService);
      await _awaitLoaded(cubit);
      expect(
        cubit.state,
        isA<SessionDetailLoaded>().having((s) => s.supportsFileUploads, "supportsFileUploads", isFalse),
      );

      mockConnectionService.emitDataMayBeStale();
      await awaitState(
        cubit: cubit,
        predicate: (state) => state is SessionDetailLoaded && (state.supportsFileUploads ?? false),
        description: "refresh carrying file upload support",
      );

      connectionStatus.add(
        const ConnectionStatus.connectionLost(
          config: ServerConnectionConfig(relayUrl: "relay.example.com", authToken: "token", bridgeId: null),
        ),
      );
      await Future<void>.delayed(Duration.zero);

      expect(
        cubit.state,
        isA<SessionDetailLoaded>().having((s) => s.supportsFileUploads, "supportsFileUploads", isNull),
      );
    });

    test("queued attachment waits for a current capability load after reconnect", () async {
      final mockLoadService = MockSessionDetailLoadService();
      final refreshes = <Completer<SessionDetailLoadResult>>[];
      const snapshot = SessionDetailSnapshot(
        areOptionsStale: false,
        bridgeQueuedPrompts: [],
        pluginId: "codex",
        supportsPromptAttachments: true,
        supportsFileUploads: false,
        offersSessionMcp: true,
        sideQuestions: SideQuestionAvailability.unresolved,
        messages: <MessageWithParts>[],
        olderMessagesCursor: null,
        userMessagesBefore: null,
        promptBefore: null,
        awaitingHarnessSync: false,
        pendingQuestions: <PendingQuestion>[],
        pendingPermissions: <PendingPermission>[],
        editsAutoAccepted: false,
        childSessions: <Session>[],
        statuses: <String, SessionStatus>{},
        agents: <AgentInfo>[],
        providerData: null,
        commands: <CommandInfo>[],
        canonicalSessionTitle: null,
        promptDefaults: null,
        isRootSession: true,
        isArchived: false,
        cannotContinueMessage: null,
        namesCommandInvocations: false,
        supportsRewind: false,
      );
      when(
        () => mockLoadService.load(
          session: any(named: "session"),
          projectId: any(named: "projectId"),
        ),
      ).thenAnswer(
        (_) async => const SessionDetailLoadResult.loaded(
          snapshot: snapshot,
        ),
      );
      when(
        () => mockLoadService.reload(
          session: any(named: "session"),
          projectId: any(named: "projectId"),
        ),
      ).thenAnswer((_) {
        final refresh = Completer<SessionDetailLoadResult>();
        refreshes.add(refresh);
        return refresh.future;
      });
      var sendCalls = 0;
      when(
        () => mockSessionRepository.sendMessage(
          promptId: any(named: "promptId"),
          sessionId: any(named: "sessionId"),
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
      ).thenAnswer((_) async {
        sendCalls++;
        return sendCalls == 1 ? ApiResponse<void>.error(ApiError.generic()) : ApiResponse<void>.success(null);
      });

      final cubit = createCubit(loadService: mockLoadService);
      await _awaitLoaded(cubit);
      await cubit.sendMessage(
        text: "look at this",
        command: null,
        inputMode: ComposerInputMode.typed,
        attachments: [
          ComposerImageAttachment(
            mime: "image/png",
            bytes: Uint8List(1),
            filename: "shot.png",
          ),
        ],
      );
      expect(sendCalls, 1);
      final failedPromptId = cubit.failedPromptId;

      unawaited(cubit.reload());
      await _awaitCondition(() => refreshes.length == 1);
      connectionStatus.add(
        const ConnectionStatus.connectionLost(
          config: ServerConnectionConfig(relayUrl: "relay.example.com", authToken: "token", bridgeId: null),
        ),
      );
      await Future<void>.delayed(Duration.zero);
      // Retry while offline stages the image again without sending it.
      cubit.retryFailedSend(promptId: failedPromptId);
      expect(cubit.state, isA<SessionDetailLoading>());

      connectionStatus.add(connectedStatus);
      expect(sendCalls, 1);

      refreshes.first.complete(
        const SessionDetailLoadResult.loaded(
          snapshot: snapshot,
        ),
      );
      await _awaitCondition(() => refreshes.length == 2);
      expect(sendCalls, 1);

      refreshes[1].complete(
        const SessionDetailLoadResult.loaded(
          snapshot: snapshot,
        ),
      );
      await _awaitCondition(() => sendCalls == 2);

      expect(sendCalls, 2);
      expect((cubit.state as SessionDetailLoaded).queuedMessages, isEmpty);
    });

    test("connected send stays visible until the bridge accepts it", () async {
      final mockLoadService = MockSessionDetailLoadService();
      final accepted = Completer<ApiResponse<void>>();
      when(
        () => mockLoadService.load(
          session: any(named: "session"),
          projectId: any(named: "projectId"),
        ),
      ).thenAnswer(
        (_) async => const SessionDetailLoadResult.loaded(
          snapshot: SessionDetailSnapshot(
            areOptionsStale: false,
            bridgeQueuedPrompts: [],
            pluginId: "opencode",
            supportsPromptAttachments: false,
            supportsFileUploads: false,
            offersSessionMcp: true,
            sideQuestions: SideQuestionAvailability.unresolved,
            messages: <MessageWithParts>[],
            olderMessagesCursor: null,
            userMessagesBefore: null,
            promptBefore: null,
            awaitingHarnessSync: false,
            pendingQuestions: <PendingQuestion>[],
            pendingPermissions: <PendingPermission>[],
            editsAutoAccepted: false,
            childSessions: <Session>[],
            statuses: <String, SessionStatus>{},
            agents: <AgentInfo>[],
            providerData: null,
            commands: <CommandInfo>[],
            canonicalSessionTitle: null,
            promptDefaults: null,
            isRootSession: true,
            isArchived: false,
            cannotContinueMessage: null,
            namesCommandInvocations: false,
            supportsRewind: false,
          ),
        ),
      );
      when(
        () => mockSessionRepository.sendMessage(
          promptId: any(named: "promptId"),
          sessionId: any(named: "sessionId"),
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
      ).thenAnswer((_) => accepted.future);

      final cubit = createCubit(loadService: mockLoadService);
      await _awaitLoaded(cubit);

      final send = cubit.sendMessage(
        text: "Cold-start prompt",
        command: null,
        inputMode: ComposerInputMode.typed,
        attachments: const [],
      );
      await _awaitCondition(() {
        final state = cubit.state;
        return state is SessionDetailLoaded && _sendingOf(state: state)?.displayText == "Cold-start prompt";
      });

      var state = cubit.state as SessionDetailLoaded;
      expect(state.queuedMessages, isEmpty);
      expect(_sendingOf(state: state)?.displayText, "Cold-start prompt");

      accepted.complete(ApiResponse.success(null));
      await send;

      state = cubit.state as SessionDetailLoaded;
      expect(_sendingOf(state: state), isNull);
      expect(state.queuedMessages, isEmpty);
    });

    test("a send failed after reconnect is retried on the replacement connection", () async {
      final mockLoadService = MockSessionDetailLoadService();
      final firstAttempt = Completer<ApiResponse<void>>();
      const snapshot = SessionDetailSnapshot(
        areOptionsStale: false,
        bridgeQueuedPrompts: [],
        pluginId: "opencode",
        supportsPromptAttachments: false,
        supportsFileUploads: false,
        offersSessionMcp: true,
        sideQuestions: SideQuestionAvailability.unresolved,
        messages: <MessageWithParts>[],
        olderMessagesCursor: null,
        userMessagesBefore: null,
        promptBefore: null,
        awaitingHarnessSync: false,
        pendingQuestions: <PendingQuestion>[],
        pendingPermissions: <PendingPermission>[],
        editsAutoAccepted: false,
        childSessions: <Session>[],
        statuses: <String, SessionStatus>{},
        agents: <AgentInfo>[],
        providerData: null,
        commands: <CommandInfo>[],
        canonicalSessionTitle: null,
        promptDefaults: null,
        isRootSession: true,
        isArchived: false,
        cannotContinueMessage: null,
        namesCommandInvocations: false,
        supportsRewind: false,
      );
      when(
        () => mockLoadService.load(
          session: any(named: "session"),
          projectId: any(named: "projectId"),
        ),
      ).thenAnswer(
        (_) async => const SessionDetailLoadResult.loaded(
          snapshot: snapshot,
        ),
      );
      when(
        () => mockLoadService.reload(
          session: any(named: "session"),
          projectId: any(named: "projectId"),
        ),
      ).thenAnswer(
        (_) async => const SessionDetailLoadResult.loaded(
          snapshot: snapshot,
        ),
      );
      var sendCalls = 0;
      when(
        () => mockSessionRepository.sendMessage(
          promptId: any(named: "promptId"),
          sessionId: any(named: "sessionId"),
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
      ).thenAnswer((_) {
        sendCalls++;
        return sendCalls == 1 ? firstAttempt.future : Future.value(ApiResponse.success(null));
      });

      final cubit = createCubit(loadService: mockLoadService);
      await _awaitLoaded(cubit);
      unawaited(
        cubit.sendMessage(
          text: "Retry me",
          command: null,
          inputMode: ComposerInputMode.typed,
          attachments: const [],
        ),
      );
      await _awaitCondition(() => sendCalls == 1);

      connectionStatus.add(
        const ConnectionStatus.connectionLost(
          config: ServerConnectionConfig(relayUrl: "relay.example.com", authToken: "token", bridgeId: null),
        ),
      );
      await Future<void>.delayed(Duration.zero);
      connectionStatus.add(connectedStatus);
      await Future<void>.delayed(Duration.zero);
      expect(sendCalls, 1);

      firstAttempt.complete(ApiResponse.error(ApiError.generic()));
      await _awaitCondition(() => sendCalls == 2);

      expect((cubit.state as SessionDetailLoaded).queuedMessages, isEmpty);
    });

    test("stale pre-disconnect refresh cannot authorize a queued attachment", () async {
      final mockLoadService = MockSessionDetailLoadService();
      const supportedSnapshot = SessionDetailSnapshot(
        areOptionsStale: false,
        bridgeQueuedPrompts: [],
        pluginId: "codex",
        supportsPromptAttachments: true,
        supportsFileUploads: false,
        offersSessionMcp: true,
        sideQuestions: SideQuestionAvailability.unresolved,
        messages: <MessageWithParts>[],
        olderMessagesCursor: null,
        userMessagesBefore: null,
        promptBefore: null,
        awaitingHarnessSync: false,
        pendingQuestions: <PendingQuestion>[],
        pendingPermissions: <PendingPermission>[],
        editsAutoAccepted: false,
        childSessions: <Session>[],
        statuses: <String, SessionStatus>{},
        agents: <AgentInfo>[],
        providerData: null,
        commands: <CommandInfo>[],
        canonicalSessionTitle: null,
        promptDefaults: null,
        isRootSession: true,
        isArchived: false,
        cannotContinueMessage: null,
        namesCommandInvocations: false,
        supportsRewind: false,
      );
      const unsupportedSnapshot = SessionDetailSnapshot(
        areOptionsStale: false,
        bridgeQueuedPrompts: [],
        pluginId: "codex",
        supportsPromptAttachments: false,
        supportsFileUploads: false,
        offersSessionMcp: true,
        sideQuestions: SideQuestionAvailability.unresolved,
        messages: <MessageWithParts>[],
        olderMessagesCursor: null,
        userMessagesBefore: null,
        promptBefore: null,
        awaitingHarnessSync: false,
        pendingQuestions: <PendingQuestion>[],
        pendingPermissions: <PendingPermission>[],
        editsAutoAccepted: false,
        childSessions: <Session>[],
        statuses: <String, SessionStatus>{},
        agents: <AgentInfo>[],
        providerData: null,
        commands: <CommandInfo>[],
        canonicalSessionTitle: null,
        promptDefaults: null,
        isRootSession: true,
        isArchived: false,
        cannotContinueMessage: null,
        namesCommandInvocations: false,
        supportsRewind: false,
      );
      when(
        () => mockLoadService.load(
          session: any(named: "session"),
          projectId: any(named: "projectId"),
        ),
      ).thenAnswer(
        (_) async => const SessionDetailLoadResult.loaded(
          snapshot: supportedSnapshot,
        ),
      );
      final refreshes = <Completer<SessionDetailLoadResult>>[];
      when(
        () => mockLoadService.reload(
          session: any(named: "session"),
          projectId: any(named: "projectId"),
        ),
      ).thenAnswer((_) {
        final refresh = Completer<SessionDetailLoadResult>();
        refreshes.add(refresh);
        return refresh.future;
      });
      var sendCalls = 0;
      when(
        () => mockSessionRepository.sendMessage(
          promptId: any(named: "promptId"),
          sessionId: any(named: "sessionId"),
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
      ).thenAnswer((_) async {
        sendCalls++;
        return sendCalls == 1 ? ApiResponse<void>.error(ApiError.generic()) : ApiResponse<void>.success(null);
      });

      final cubit = createCubit(loadService: mockLoadService);
      await _awaitLoaded(cubit);
      await cubit.sendMessage(
        text: "look at this",
        command: null,
        inputMode: ComposerInputMode.typed,
        attachments: [
          ComposerImageAttachment(
            mime: "image/png",
            bytes: Uint8List(1),
            filename: "shot.png",
          ),
        ],
      );
      expect(sendCalls, 1);

      mockConnectionService.emitDataMayBeStale();
      await _awaitCondition(() => refreshes.length == 1);
      connectionStatus.add(
        const ConnectionStatus.connectionLost(
          config: ServerConnectionConfig(relayUrl: "relay.example.com", authToken: "token", bridgeId: null),
        ),
      );
      await Future<void>.delayed(Duration.zero);
      // Retry while offline stages the image again without sending it.
      cubit.retryShownFailedSend();
      connectionStatus.add(connectedStatus);

      refreshes.first.complete(
        const SessionDetailLoadResult.loaded(
          snapshot: supportedSnapshot,
        ),
      );
      await _awaitCondition(() => refreshes.length == 2);
      expect(sendCalls, 1);
      expect((cubit.state as SessionDetailLoaded).supportsPromptAttachments, isNull);

      refreshes[1].complete(
        const SessionDetailLoadResult.loaded(
          snapshot: unsupportedSnapshot,
        ),
      );
      await _awaitCondition(() {
        final state = cubit.state;
        return state is SessionDetailLoaded && !state.isRefreshing;
      });

      expect(sendCalls, 1);
      final state = cubit.state as SessionDetailLoaded;
      expect(state.supportsPromptAttachments, isFalse);
      expect(state.queuedMessages, hasLength(1));

      await cubit.sendMessage(
        text: "continue without the image",
        command: null,
        inputMode: ComposerInputMode.typed,
        attachments: const [],
      );
      expect(sendCalls, 1);
      expect((cubit.state as SessionDetailLoaded).queuedMessages, hasLength(2));

      cubit.cancelShownMessage(index: 0);
      await _awaitCondition(() => sendCalls == 2);
      expect((cubit.state as SessionDetailLoaded).queuedMessages, isEmpty);
    });

    test("stale pre-disconnect failure cannot overwrite the reconnect load", () async {
      final mockLoadService = MockSessionDetailLoadService();
      const snapshot = SessionDetailSnapshot(
        areOptionsStale: false,
        bridgeQueuedPrompts: [],
        pluginId: "codex",
        supportsPromptAttachments: true,
        supportsFileUploads: false,
        offersSessionMcp: true,
        sideQuestions: SideQuestionAvailability.unresolved,
        messages: <MessageWithParts>[],
        olderMessagesCursor: null,
        userMessagesBefore: null,
        promptBefore: null,
        awaitingHarnessSync: false,
        pendingQuestions: <PendingQuestion>[],
        pendingPermissions: <PendingPermission>[],
        editsAutoAccepted: false,
        childSessions: <Session>[],
        statuses: <String, SessionStatus>{},
        agents: <AgentInfo>[],
        providerData: null,
        commands: <CommandInfo>[],
        canonicalSessionTitle: null,
        promptDefaults: null,
        isRootSession: true,
        isArchived: false,
        cannotContinueMessage: null,
        namesCommandInvocations: false,
        supportsRewind: false,
      );
      when(
        () => mockLoadService.load(
          session: any(named: "session"),
          projectId: any(named: "projectId"),
        ),
      ).thenAnswer(
        (_) async => const SessionDetailLoadResult.loaded(
          snapshot: snapshot,
        ),
      );
      final refreshes = <Completer<SessionDetailLoadResult>>[];
      when(
        () => mockLoadService.reload(
          session: any(named: "session"),
          projectId: any(named: "projectId"),
        ),
      ).thenAnswer((_) {
        final refresh = Completer<SessionDetailLoadResult>();
        refreshes.add(refresh);
        return refresh.future;
      });

      final cubit = createCubit(loadService: mockLoadService);
      await _awaitLoaded(cubit);

      unawaited(cubit.reload());
      await _awaitCondition(() => refreshes.length == 1);
      connectionStatus.add(
        const ConnectionStatus.connectionLost(
          config: ServerConnectionConfig(relayUrl: "relay.example.com", authToken: "token", bridgeId: null),
        ),
      );
      await Future<void>.delayed(Duration.zero);
      connectionStatus.add(connectedStatus);

      refreshes.first.complete(
        SessionDetailLoadResult.failed(
          error: ApiError.generic(),
          stackTrace: StackTrace.current,
        ),
      );
      await _awaitCondition(() => refreshes.length == 2);
      expect(cubit.state, isA<SessionDetailLoading>());

      refreshes[1].complete(
        const SessionDetailLoadResult.loaded(
          snapshot: snapshot,
        ),
      );
      await _awaitLoaded(cubit);
      expect((cubit.state as SessionDetailLoaded).supportsPromptAttachments, isTrue);
    });

    test("clears pending events when load fails", () async {
      final mockLoadService = MockSessionDetailLoadService();
      final completer = Completer<SessionDetailLoadResult>();

      when(
        () => mockLoadService.load(
          session: any(named: "session"),
          projectId: any(named: "projectId"),
        ),
      ).thenAnswer((_) => completer.future);

      final cubit = createCubit(loadService: mockLoadService);

      // Emit an event while loading
      const updatedMessage = Message.assistant(
        id: "msg-1",
        sessionID: _sessionId,
        agent: "build",
        modelID: "gpt-4",
        providerID: "openai",
        time: null,
        notice: null,
      );
      sessionEvents.add(const SesoriMessageUpdated(info: updatedMessage));
      await Future<void>.delayed(Duration.zero);

      // Complete the load with failure
      completer.complete(
        SessionDetailLoadResult.failed(
          error: ApiError.generic(),
          stackTrace: StackTrace.current,
        ),
      );

      // Wait for the failure state to be emitted
      await awaitState(
        cubit: cubit,
        predicate: (state) => state is SessionDetailFailed,
        description: "SessionDetailFailed",
      );
      expect(cubit.state, isA<SessionDetailFailed>());

      // Now reload manually — the old buffered event should NOT be replayed
      final reloadedCompleter = Completer<SessionDetailLoadResult>();
      when(
        () => mockLoadService.reload(
          session: any(named: "session"),
          projectId: any(named: "projectId"),
        ),
      ).thenAnswer((_) => reloadedCompleter.future);

      unawaited(cubit.reload());

      reloadedCompleter.complete(
        const SessionDetailLoadResult.loaded(
          snapshot: SessionDetailSnapshot(
            areOptionsStale: false,
            bridgeQueuedPrompts: [],
            pluginId: "opencode",
            supportsPromptAttachments: false,
            supportsFileUploads: false,
            offersSessionMcp: true,
            sideQuestions: SideQuestionAvailability.unresolved,
            messages: <MessageWithParts>[],
            olderMessagesCursor: null,
            userMessagesBefore: null,
            promptBefore: null,
            awaitingHarnessSync: false,
            pendingQuestions: <PendingQuestion>[],
            pendingPermissions: <PendingPermission>[],
            editsAutoAccepted: false,
            childSessions: <Session>[],
            statuses: <String, SessionStatus>{},
            agents: <AgentInfo>[],
            providerData: null,
            commands: <CommandInfo>[],
            canonicalSessionTitle: null,
            promptDefaults: null,
            isRootSession: true,
            isArchived: false,
            cannotContinueMessage: null,
            namesCommandInvocations: false,
            supportsRewind: false,
          ),
        ),
      );
      await _awaitLoaded(cubit);

      // The old buffered event should have been cleared on failure
      final state = cubit.state as SessionDetailLoaded;
      expect(state.messages, isEmpty);
    });

    test("events arriving during failed state are dropped, not buffered", () async {
      final mockLoadService = MockSessionDetailLoadService();

      when(
        () => mockLoadService.load(
          session: any(named: "session"),
          projectId: any(named: "projectId"),
        ),
      ).thenAnswer(
        (_) async => SessionDetailLoadResult.failed(
          error: ApiError.generic(),
          stackTrace: StackTrace.current,
        ),
      );

      final cubit = createCubit(loadService: mockLoadService);

      // Wait for the failure state
      await awaitState(
        cubit: cubit,
        predicate: (state) => state is SessionDetailFailed,
        description: "SessionDetailFailed",
      );
      expect(cubit.state, isA<SessionDetailFailed>());

      // Emit an event while in failed state — should be dropped
      const updatedMessage = Message.assistant(
        id: "msg-1",
        sessionID: _sessionId,
        agent: "build",
        modelID: "gpt-4",
        providerID: "openai",
        time: null,
        notice: null,
      );
      sessionEvents.add(const SesoriMessageUpdated(info: updatedMessage));
      await Future<void>.delayed(Duration.zero);

      // Now reload successfully
      final reloadedCompleter = Completer<SessionDetailLoadResult>();
      when(
        () => mockLoadService.reload(
          session: any(named: "session"),
          projectId: any(named: "projectId"),
        ),
      ).thenAnswer((_) => reloadedCompleter.future);

      unawaited(cubit.reload());

      reloadedCompleter.complete(
        const SessionDetailLoadResult.loaded(
          snapshot: SessionDetailSnapshot(
            areOptionsStale: false,
            bridgeQueuedPrompts: [],
            pluginId: "opencode",
            supportsPromptAttachments: false,
            supportsFileUploads: false,
            offersSessionMcp: true,
            sideQuestions: SideQuestionAvailability.unresolved,
            messages: <MessageWithParts>[],
            olderMessagesCursor: null,
            userMessagesBefore: null,
            promptBefore: null,
            awaitingHarnessSync: false,
            pendingQuestions: <PendingQuestion>[],
            pendingPermissions: <PendingPermission>[],
            editsAutoAccepted: false,
            childSessions: <Session>[],
            statuses: <String, SessionStatus>{},
            agents: <AgentInfo>[],
            providerData: null,
            commands: <CommandInfo>[],
            canonicalSessionTitle: null,
            promptDefaults: null,
            isRootSession: true,
            isArchived: false,
            cannotContinueMessage: null,
            namesCommandInvocations: false,
            supportsRewind: false,
          ),
        ),
      );
      await _awaitLoaded(cubit);

      // The event emitted during failed state should NOT have been replayed
      final state = cubit.state as SessionDetailLoaded;
      expect(state.messages, isEmpty);
    });

    test("processes events immediately and updates archive state", () async {
      final mockLoadService = MockSessionDetailLoadService();

      when(
        () => mockLoadService.load(
          session: any(named: "session"),
          projectId: any(named: "projectId"),
        ),
      ).thenAnswer(
        (_) async => const SessionDetailLoadResult.loaded(
          snapshot: SessionDetailSnapshot(
            areOptionsStale: false,
            bridgeQueuedPrompts: [],
            pluginId: "opencode",
            supportsPromptAttachments: false,
            supportsFileUploads: false,
            offersSessionMcp: true,
            sideQuestions: SideQuestionAvailability.unresolved,
            messages: <MessageWithParts>[],
            olderMessagesCursor: null,
            userMessagesBefore: null,
            promptBefore: null,
            awaitingHarnessSync: false,
            pendingQuestions: <PendingQuestion>[],
            pendingPermissions: <PendingPermission>[],
            editsAutoAccepted: false,
            childSessions: <Session>[],
            statuses: <String, SessionStatus>{},
            agents: <AgentInfo>[],
            providerData: null,
            commands: <CommandInfo>[],
            canonicalSessionTitle: null,
            promptDefaults: null,
            isRootSession: true,
            isArchived: false,
            cannotContinueMessage: null,
            namesCommandInvocations: false,
            supportsRewind: false,
          ),
        ),
      );

      final cubit = createCubit(loadService: mockLoadService);
      await _awaitLoaded(cubit);

      // Emit an event after already loaded
      const updatedMessage = Message.assistant(
        id: "msg-1",
        sessionID: _sessionId,
        agent: "build",
        modelID: "gpt-4",
        providerID: "openai",
        time: null,
        notice: null,
      );
      sessionEvents.add(const SesoriMessageUpdated(info: updatedMessage));
      await Future<void>.delayed(Duration.zero);

      // Should be processed immediately
      final state = cubit.state as SessionDetailLoaded;
      expect(state.messages.length, 1);
      expect(state.messages.first.info.id, "msg-1");

      sessionEvents.add(
        SesoriSessionUpdated(
          info: testSession(
            id: _sessionId,
            archivedAt: DateTime.utc(2026),
          ),
        ),
      );
      await Future<void>.delayed(Duration.zero);

      expect((cubit.state as SessionDetailLoaded).isArchived, isTrue);

      sessionEvents.add(SesoriSessionUpdated(info: testSession(id: _sessionId)));
      await Future<void>.delayed(Duration.zero);

      expect((cubit.state as SessionDetailLoaded).isArchived, isFalse);
    });

    test("refresh supersedes older deferred parts and retains in-flight events", () async {
      final mockLoadService = MockSessionDetailLoadService();
      final refresh = Completer<SessionDetailLoadResult>();

      MessagePart textPart({required String id, required String text}) => MessagePart.text(
        id: id,
        sessionID: _sessionId,
        messageID: "message-1",
        text: text,
      );

      SessionDetailSnapshot snapshot({required List<MessageWithParts> messages}) => SessionDetailSnapshot(
        areOptionsStale: false,
        bridgeQueuedPrompts: const [],
        pluginId: "opencode",
        supportsPromptAttachments: false,
        supportsFileUploads: false,
        offersSessionMcp: true,
        sideQuestions: SideQuestionAvailability.unresolved,
        messages: messages,
        olderMessagesCursor: null,
        userMessagesBefore: null,
        promptBefore: null,
        awaitingHarnessSync: false,
        pendingQuestions: const <PendingQuestion>[],
        pendingPermissions: const <PendingPermission>[],
        editsAutoAccepted: false,
        childSessions: const <Session>[],
        statuses: const <String, SessionStatus>{},
        agents: const <AgentInfo>[],
        providerData: null,
        commands: const <CommandInfo>[],
        canonicalSessionTitle: null,
        promptDefaults: null,
        isRootSession: true,
        isArchived: false,
        cannotContinueMessage: null,
        namesCommandInvocations: false,
        supportsRewind: false,
      );

      when(
        () => mockLoadService.load(
          session: any(named: "session"),
          projectId: any(named: "projectId"),
        ),
      ).thenAnswer(
        (_) async => SessionDetailLoadResult.loaded(
          snapshot: snapshot(messages: const []),
        ),
      );
      when(
        () => mockLoadService.reload(
          session: any(named: "session"),
          projectId: any(named: "projectId"),
        ),
      ).thenAnswer((_) => refresh.future);

      final cubit = createCubit(loadService: mockLoadService);
      await _awaitLoaded(cubit);

      sessionEvents.add(
        SesoriMessagePartUpdated(
          part: textPart(id: "part-before-refresh", text: "stale"),
        ),
      );
      await Future<void>.delayed(Duration.zero);

      mockConnectionService.emitDataMayBeStale();
      await untilCalled(
        () => mockLoadService.reload(
          session: any(named: "session"),
          projectId: any(named: "projectId"),
        ),
      );

      sessionEvents.add(
        SesoriMessagePartUpdated(
          part: textPart(id: "part-during-refresh", text: "live"),
        ),
      );
      await Future<void>.delayed(Duration.zero);

      final snapshotPart = textPart(id: "part-before-refresh", text: "fresh snapshot");
      refresh.complete(
        SessionDetailLoadResult.loaded(
          snapshot: snapshot(
            messages: [
              MessageWithParts(
                info: const Message.user(
                  invocation: null,
                  handoff: null,
                  promptId: null,
                  id: "message-1",
                  sessionID: _sessionId,
                  agent: "build",
                  time: MessageTime(created: 100, completed: null),
                ),
                parts: [snapshotPart],
              ),
            ],
          ),
        ),
      );
      await _awaitCondition(() {
        final state = cubit.state;
        return state is SessionDetailLoaded && !state.isRefreshing && state.messages.single.parts.length == 2;
      });

      final parts = (cubit.state as SessionDetailLoaded).messages.single.parts;
      expect(parts.whereType<MessagePartText>().map((part) => (part.id, part.text)), [
        ("part-before-refresh", "fresh snapshot"),
        ("part-during-refresh", "live"),
      ]);
    });

    group("archived side chats", () {
      Future<(SessionDetailCubit, MockSessionDetailLoadService)> load({
        required SideQuestionAvailability sideQuestions,
      }) async {
        final mockLoadService = MockSessionDetailLoadService();
        when(
          () => mockLoadService.load(
            session: any(named: "session"),
            projectId: any(named: "projectId"),
          ),
        ).thenAnswer(
          (_) async => SessionDetailLoadResult.loaded(
            snapshot: _snapshot(messages: const [], isArchived: true, sideQuestions: sideQuestions),
          ),
        );
        when(
          () => mockLoadService.countSideChats(
            computer: any(named: "computer"),
            sessionId: _sessionId,
          ),
        ).thenAnswer((_) async => 2);
        final cubit = createCubit(loadService: mockLoadService);
        await _awaitLoaded(cubit);
        return (cubit, mockLoadService);
      }

      test("are counted after the load while the bridge stores them", () async {
        for (final availability in [SideQuestionAvailability.available, SideQuestionAvailability.harnessUnsupported]) {
          final (cubit, _) = await load(sideQuestions: availability);
          await _awaitCondition(
            () => switch (cubit.state) {
              SessionDetailLoaded(:final archivedSideChatCount) => archivedSideChatCount == 2,
              _ => false,
            },
          );
          await cubit.close();
        }
      });

      test("keep their count through a reload until counted again", () async {
        final (cubit, loadService) = await load(sideQuestions: SideQuestionAvailability.available);
        await _awaitCondition(
          () => switch (cubit.state) {
            SessionDetailLoaded(:final archivedSideChatCount) => archivedSideChatCount == 2,
            _ => false,
          },
        );
        when(
          () => loadService.reload(
            session: any(named: "session"),
            projectId: any(named: "projectId"),
          ),
        ).thenAnswer(
          (_) async => SessionDetailLoadResult.loaded(
            snapshot: _snapshot(
              messages: const [],
              isArchived: true,
              sideQuestions: SideQuestionAvailability.available,
            ),
          ),
        );
        final recount = Completer<int>();
        when(
          () => loadService.countSideChats(
            computer: any(named: "computer"),
            sessionId: _sessionId,
          ),
        ).thenAnswer((_) => recount.future);
        final loadedCounts = cubit.stream
            .whereType<SessionDetailLoaded>()
            .map((state) => state.archivedSideChatCount)
            .first;
        await cubit.reload();
        expect(await loadedCounts, 2);
        recount.complete(2);
        await cubit.close();
      });

      test("aren't counted on a bridge without them or with no known harness", () async {
        for (final availability in [
          SideQuestionAvailability.bridgeUpdateRequired,
          SideQuestionAvailability.unresolved,
        ]) {
          final (cubit, loadService) = await load(sideQuestions: availability);
          await pumpEventQueue();
          verifyNever(
            () => loadService.countSideChats(
              computer: any(named: "computer"),
              sessionId: any(named: "sessionId"),
            ),
          );
          await cubit.close();
        }
      });
    });

    group("live changes during a silent refresh", () {
      Future<
        ({
          SessionDetailCubit cubit,
          MockSessionDetailLoadService loadService,
          Completer<SessionDetailLoadResult> refresh,
        })
      >
      startRefresh({required SessionDetailSnapshot initial}) async {
        final mockLoadService = MockSessionDetailLoadService();
        final refresh = Completer<SessionDetailLoadResult>();
        when(
          () => mockLoadService.load(
            session: any(named: "session"),
            projectId: any(named: "projectId"),
          ),
        ).thenAnswer((_) async => SessionDetailLoadResult.loaded(snapshot: initial));
        when(
          () => mockLoadService.reload(
            session: any(named: "session"),
            projectId: any(named: "projectId"),
          ),
        ).thenAnswer((_) => refresh.future);
        when(
          () => mockLoadService.loadPromptIndex(
            computer: any(named: "computer"),
            sessionId: _sessionId,
          ),
        ).thenAnswer((_) async => const SessionPromptIndexUnsupported());
        final cubit = createCubit(loadService: mockLoadService);
        await _awaitLoaded(cubit);
        mockConnectionService.emitDataMayBeStale();
        await untilCalled(
          () => mockLoadService.reload(
            session: any(named: "session"),
            projectId: any(named: "projectId"),
          ),
        );
        return (cubit: cubit, loadService: mockLoadService, refresh: refresh);
      }

      Future<SessionDetailLoaded> completeRefresh({
        required SessionDetailCubit cubit,
        required Completer<SessionDetailLoadResult> refresh,
        required SessionDetailSnapshot snapshot,
      }) async {
        refresh.complete(SessionDetailLoadResult.loaded(snapshot: snapshot));
        await _awaitCondition(() => !(cubit.state as SessionDetailLoaded).isRefreshing);
        return cubit.state as SessionDetailLoaded;
      }

      test("a part received during the reload survives the fetched replacement of its sibling", () async {
        final (:cubit, :refresh, loadService: _) = await startRefresh(
          initial: _snapshot(
            messages: [
              _assistantMessage(parts: [_StreamedPartKind.text.part(content: "stale")]),
            ],
          ),
        );

        const livePart = MessagePart.text(
          id: "part-during-refresh",
          sessionID: _sessionId,
          messageID: _streamedMessageId,
          text: "live",
        );
        sessionEvents.add(const SesoriMessagePartUpdated(part: livePart));
        await Future<void>.delayed(Duration.zero);

        final state = await completeRefresh(
          cubit: cubit,
          refresh: refresh,
          snapshot: _snapshot(
            messages: [
              _assistantMessage(parts: [_StreamedPartKind.text.part(content: "fresh snapshot")]),
            ],
          ),
        );

        expect(state.messages.single.parts.whereType<MessagePartText>().map((part) => (part.id, part.text)), [
          (_streamedPartId, "fresh snapshot"),
          ("part-during-refresh", "live"),
        ]);
      });

      test("an assistant added during the reload sets the model of the installed transcript", () async {
        final (:cubit, :refresh, loadService: _) = await startRefresh(initial: _snapshot(messages: const []));

        sessionEvents.add(
          const SesoriMessageUpdated(
            info: Message.assistant(
              id: "assistant-live",
              sessionID: _sessionId,
              agent: "coder",
              modelID: "live-model",
              providerID: "provider",
              time: MessageTime(created: 200, completed: null),
              notice: null,
            ),
          ),
        );
        await Future<void>.delayed(Duration.zero);

        final state = await completeRefresh(
          cubit: cubit,
          refresh: refresh,
          snapshot: _snapshot(messages: const []),
        );

        expect(state.messages.map((message) => message.info.id), ["assistant-live"]);
        expect(
          state.assistantAgentModel,
          const AgentModel(providerID: "provider", modelID: "live-model", variant: null),
        );
      });

      test("an assistant whose model changed during the reload outranks the fetched page", () async {
        Message assistant({required String modelID}) => Message.assistant(
          id: _streamedMessageId,
          sessionID: _sessionId,
          agent: "build",
          modelID: modelID,
          providerID: "provider",
          time: const MessageTime(created: 100, completed: null),
          notice: null,
        );
        final stale = _snapshot(
          messages: [
            MessageWithParts(
              info: assistant(modelID: "old"),
              parts: const [],
            ),
          ],
        );
        final (:cubit, :refresh, loadService: _) = await startRefresh(initial: stale);

        sessionEvents.add(SesoriMessageUpdated(info: assistant(modelID: "new")));
        await Future<void>.delayed(Duration.zero);

        final state = await completeRefresh(cubit: cubit, refresh: refresh, snapshot: stale);

        expect((state.messages.single.info as MessageAssistant).modelID, "new");
        expect(state.assistantAgentModel, const AgentModel(providerID: "provider", modelID: "new", variant: null));
      });

      test("loading older messages is a no-op while a refresh is in flight", () async {
        final (:cubit, :refresh, :loadService) = await startRefresh(
          initial: _snapshot(messages: const [], olderMessagesCursor: 50),
        );

        await cubit.loadOlderMessages();

        verifyNever(
          () => loadService.loadOlderMessages(
            computer: any(named: "computer"),
            sessionId: _sessionId,
            before: any(named: "before"),
            storedOnly: any(named: "storedOnly"),
          ),
        );
        await completeRefresh(
          cubit: cubit,
          refresh: refresh,
          snapshot: _snapshot(messages: const []),
        );
      });
    });

    group("streamed text across a silent refresh", () {
      // History from several backends carries no completion time, so every
      // refreshed message below is an assistant message with `completed: null`
      // and the outcome must follow from part content alone.
      for (final kind in _StreamedPartKind.values) {
        Future<
          ({
            SessionDetailCubit cubit,
            Completer<SessionDetailLoadResult> refresh,
          })
        >
        startStreaming({required String delta}) async {
          final mockLoadService = MockSessionDetailLoadService();
          final refresh = Completer<SessionDetailLoadResult>();
          when(
            () => mockLoadService.load(
              session: any(named: "session"),
              projectId: any(named: "projectId"),
            ),
          ).thenAnswer(
            (_) async => SessionDetailLoadResult.loaded(
              snapshot: _snapshot(messages: [_assistantMessage(parts: const [])]),
            ),
          );
          when(
            () => mockLoadService.reload(
              session: any(named: "session"),
              projectId: any(named: "projectId"),
            ),
          ).thenAnswer((_) => refresh.future);
          final cubit = createCubit(loadService: mockLoadService);
          await _awaitLoaded(cubit);
          sessionEvents.add(kind.delta(delta: delta));
          await _awaitStreamingText(cubit, partId: _streamedPartId, text: delta);
          mockConnectionService.emitDataMayBeStale();
          await untilCalled(
            () => mockLoadService.reload(
              session: any(named: "session"),
              projectId: any(named: "projectId"),
            ),
          );
          return (cubit: cubit, refresh: refresh);
        }

        Future<void> completeRefresh({
          required SessionDetailCubit cubit,
          required Completer<SessionDetailLoadResult> refresh,
          required List<MessagePart> parts,
        }) async {
          refresh.complete(
            SessionDetailLoadResult.loaded(
              snapshot: _snapshot(messages: [_assistantMessage(parts: parts)]),
            ),
          );
          await _awaitCondition(() => !(cubit.state as SessionDetailLoaded).isRefreshing);
        }

        test("${kind.name}: deltas held while loading are not doubled onto a page that has them", () async {
          final loadService = MockSessionDetailLoadService();
          final load = Completer<SessionDetailLoadResult>();
          when(
            () => loadService.load(
              session: any(named: "session"),
              projectId: any(named: "projectId"),
            ),
          ).thenAnswer((_) => load.future);
          final cubit = createCubit(loadService: loadService);

          // The bridge follows the page it serves with the same text as a part
          // update, queued behind the deltas that text already has.
          sessionEvents
            ..add(kind.delta(delta: "before-"))
            ..add(SesoriMessagePartUpdated(part: kind.part(content: "before-")))
            ..add(kind.delta(delta: "after"));
          await Future<void>.delayed(Duration.zero);
          load.complete(
            SessionDetailLoadResult.loaded(
              snapshot: _snapshot(
                messages: [
                  _assistantMessage(parts: [kind.part(content: "before-")]),
                ],
              ),
            ),
          );

          await _awaitStreamingText(cubit, partId: _streamedPartId, text: "before-after");
        });

        test("${kind.name}: a snapshot covering the streamed text retires the buffer", () async {
          final (:cubit, :refresh) = await startStreaming(delta: "before-");
          await completeRefresh(
            cubit: cubit,
            refresh: refresh,
            parts: [kind.part(content: "before-after")],
          );

          final state = cubit.state as SessionDetailLoaded;
          expect(state.streamingText, isEmpty);
          expect(
            state.resolvePartContent(partId: _streamedPartId, messageId: _streamedMessageId),
            (text: "before-after", isStreaming: false),
          );
        });

        test("${kind.name}: a delta after retirement continues from the installed text", () async {
          final (:cubit, :refresh) = await startStreaming(delta: "before-");
          await completeRefresh(
            cubit: cubit,
            refresh: refresh,
            parts: [kind.part(content: "before-middle")],
          );

          sessionEvents.add(kind.delta(delta: "after"));
          await _awaitStreamingText(cubit, partId: _streamedPartId, text: "before-middleafter");
        });

        test("${kind.name}: a shorter or absent snapshot part keeps the streamed text", () async {
          final (:cubit, :refresh) = await startStreaming(delta: "before-");
          sessionEvents.add(kind.delta(delta: "during-"));
          await _awaitStreamingText(cubit, partId: _streamedPartId, text: "before-during-");
          await completeRefresh(
            cubit: cubit,
            refresh: refresh,
            parts: [kind.part(content: "before-")],
          );

          expect((cubit.state as SessionDetailLoaded).streamingText, {_streamedPartId: "before-during-"});

          sessionEvents.add(kind.delta(delta: "after"));
          await _awaitStreamingText(cubit, partId: _streamedPartId, text: "before-during-after");
        });

        test("${kind.name}: a snapshot ending with a tail-only buffer retires it and supplies the prefix", () async {
          // A reconnect outside the replay window delivers deltas from the
          // middle of a part; only the snapshot knows how it started.
          final (:cubit, :refresh) = await startStreaming(delta: "-after");
          await completeRefresh(
            cubit: cubit,
            refresh: refresh,
            parts: [kind.part(content: "before-after")],
          );

          final state = cubit.state as SessionDetailLoaded;
          expect(state.streamingText, isEmpty);
          expect(
            state.resolvePartContent(partId: _streamedPartId, messageId: _streamedMessageId),
            (text: "before-after", isStreaming: false),
          );
        });

        test("${kind.name}: a divergent snapshot part keeps the streamed text", () async {
          final (:cubit, :refresh) = await startStreaming(delta: "before-");
          await completeRefresh(
            cubit: cubit,
            refresh: refresh,
            parts: [kind.part(content: "rewritten")],
          );

          expect((cubit.state as SessionDetailLoaded).streamingText, {_streamedPartId: "before-"});
        });

        test("${kind.name}: a final part event during the reload still retires the buffer", () async {
          final (:cubit, :refresh) = await startStreaming(delta: "before-");
          sessionEvents.add(SesoriMessagePartUpdated(part: kind.part(content: "before-final")));
          await _awaitCondition(() => (cubit.state as SessionDetailLoaded).streamingText.isEmpty);
          await completeRefresh(cubit: cubit, refresh: refresh, parts: const []);

          expect((cubit.state as SessionDetailLoaded).streamingText, isEmpty);
        });

        if (kind == _StreamedPartKind.runningCompaction) {
          test("a snapshot settling the compaction retires its buffer", () async {
            final (:cubit, :refresh) = await startStreaming(delta: "before-");
            await completeRefresh(
              cubit: cubit,
              refresh: refresh,
              parts: const [
                MessagePart.compaction(
                  id: _streamedPartId,
                  sessionID: _sessionId,
                  messageID: _streamedMessageId,
                  state: CompactionState.failed(reason: null),
                ),
              ],
            );

            expect((cubit.state as SessionDetailLoaded).streamingText, isEmpty);
          });
        }
      }
    });

    test("keeps a finalized part that arrives before its message envelope", () async {
      final mockLoadService = MockSessionDetailLoadService();
      when(
        () => mockLoadService.load(
          session: any(named: "session"),
          projectId: any(named: "projectId"),
        ),
      ).thenAnswer(
        (_) async => const SessionDetailLoadResult.loaded(
          snapshot: SessionDetailSnapshot(
            areOptionsStale: false,
            bridgeQueuedPrompts: [],
            pluginId: "opencode",
            supportsPromptAttachments: false,
            supportsFileUploads: false,
            offersSessionMcp: true,
            sideQuestions: SideQuestionAvailability.unresolved,
            messages: <MessageWithParts>[],
            olderMessagesCursor: null,
            userMessagesBefore: null,
            promptBefore: null,
            awaitingHarnessSync: false,
            pendingQuestions: <PendingQuestion>[],
            pendingPermissions: <PendingPermission>[],
            editsAutoAccepted: false,
            childSessions: <Session>[],
            statuses: <String, SessionStatus>{},
            agents: <AgentInfo>[],
            providerData: null,
            commands: <CommandInfo>[],
            canonicalSessionTitle: null,
            promptDefaults: null,
            isRootSession: true,
            isArchived: false,
            cannotContinueMessage: null,
            namesCommandInvocations: false,
            supportsRewind: false,
          ),
        ),
      );

      final cubit = createCubit(loadService: mockLoadService);
      await _awaitLoaded(cubit);

      const part = MessagePart.text(
        id: "part-1",
        sessionID: _sessionId,
        messageID: "message-1",
        text: "Keep this prompt",
      );
      sessionEvents.add(const SesoriMessagePartUpdated(part: part));
      await Future<void>.delayed(Duration.zero);
      expect((cubit.state as SessionDetailLoaded).messages, isEmpty);

      sessionEvents.add(
        const SesoriMessageUpdated(
          info: Message.user(
            invocation: null,
            handoff: null,
            promptId: null,
            id: "message-1",
            sessionID: _sessionId,
            agent: "build",
            time: MessageTime(created: 100, completed: null),
          ),
        ),
      );
      await Future<void>.delayed(Duration.zero);

      final message = (cubit.state as SessionDetailLoaded).messages.single;
      expect(message.info.id, "message-1");
      expect(message.parts, [part]);
    });

    test("applies the latest deferred update without changing part order", () async {
      final mockLoadService = MockSessionDetailLoadService();
      when(
        () => mockLoadService.load(
          session: any(named: "session"),
          projectId: any(named: "projectId"),
        ),
      ).thenAnswer(
        (_) async => const SessionDetailLoadResult.loaded(
          snapshot: SessionDetailSnapshot(
            areOptionsStale: false,
            bridgeQueuedPrompts: [],
            pluginId: "opencode",
            supportsPromptAttachments: false,
            supportsFileUploads: false,
            offersSessionMcp: true,
            sideQuestions: SideQuestionAvailability.unresolved,
            messages: <MessageWithParts>[],
            olderMessagesCursor: null,
            userMessagesBefore: null,
            promptBefore: null,
            awaitingHarnessSync: false,
            pendingQuestions: <PendingQuestion>[],
            pendingPermissions: <PendingPermission>[],
            editsAutoAccepted: false,
            childSessions: <Session>[],
            statuses: <String, SessionStatus>{},
            agents: <AgentInfo>[],
            providerData: null,
            commands: <CommandInfo>[],
            canonicalSessionTitle: null,
            promptDefaults: null,
            isRootSession: true,
            isArchived: false,
            cannotContinueMessage: null,
            namesCommandInvocations: false,
            supportsRewind: false,
          ),
        ),
      );

      MessagePart part({required String id, required String text}) => MessagePart.text(
        id: id,
        sessionID: _sessionId,
        messageID: "message-1",
        text: text,
      );

      final cubit = createCubit(loadService: mockLoadService);
      await _awaitLoaded(cubit);
      sessionEvents.add(
        SesoriMessagePartUpdated(
          part: part(id: "part-a", text: "old"),
        ),
      );
      sessionEvents.add(
        SesoriMessagePartUpdated(
          part: part(id: "part-b", text: "second"),
        ),
      );
      sessionEvents.add(
        SesoriMessagePartUpdated(
          part: part(id: "part-a", text: "new"),
        ),
      );
      await Future<void>.delayed(Duration.zero);

      sessionEvents.add(
        const SesoriMessageUpdated(
          info: Message.user(
            invocation: null,
            handoff: null,
            promptId: null,
            id: "message-1",
            sessionID: _sessionId,
            agent: "build",
            time: MessageTime(created: 100, completed: null),
          ),
        ),
      );
      await Future<void>.delayed(Duration.zero);

      final parts = (cubit.state as SessionDetailLoaded).messages.single.parts;
      expect(parts.map((item) => item.id), ["part-a", "part-b"]);
      expect(parts.whereType<MessagePartText>().map((item) => item.text), ["new", "second"]);
    });

    test("inserts late message envelopes by transcript time", () async {
      final mockLoadService = MockSessionDetailLoadService();
      const newest = MessageWithParts(
        info: Message.assistant(
          id: "message-3",
          sessionID: _sessionId,
          agent: "build",
          modelID: "gpt-4",
          providerID: "openai",
          time: MessageTime(created: 300, completed: null),
          notice: null,
        ),
        parts: <MessagePart>[],
      );
      when(
        () => mockLoadService.load(
          session: any(named: "session"),
          projectId: any(named: "projectId"),
        ),
      ).thenAnswer(
        (_) async => const SessionDetailLoadResult.loaded(
          snapshot: SessionDetailSnapshot(
            areOptionsStale: false,
            bridgeQueuedPrompts: [],
            pluginId: "opencode",
            supportsPromptAttachments: false,
            supportsFileUploads: false,
            offersSessionMcp: true,
            sideQuestions: SideQuestionAvailability.unresolved,
            messages: <MessageWithParts>[newest],
            olderMessagesCursor: null,
            userMessagesBefore: null,
            promptBefore: null,
            awaitingHarnessSync: false,
            pendingQuestions: <PendingQuestion>[],
            pendingPermissions: <PendingPermission>[],
            editsAutoAccepted: false,
            childSessions: <Session>[],
            statuses: <String, SessionStatus>{},
            agents: <AgentInfo>[],
            providerData: null,
            commands: <CommandInfo>[],
            canonicalSessionTitle: null,
            promptDefaults: null,
            isRootSession: true,
            isArchived: false,
            cannotContinueMessage: null,
            namesCommandInvocations: false,
            supportsRewind: false,
          ),
        ),
      );

      final cubit = createCubit(loadService: mockLoadService);
      await _awaitLoaded(cubit);
      sessionEvents.add(
        const SesoriMessageUpdated(
          info: Message.user(
            invocation: null,
            handoff: null,
            promptId: null,
            id: "message-1",
            sessionID: _sessionId,
            agent: "build",
            time: MessageTime(created: 100, completed: null),
          ),
        ),
      );
      sessionEvents.add(
        const SesoriMessageUpdated(
          info: Message.assistant(
            id: "message-2",
            sessionID: _sessionId,
            agent: "build",
            modelID: "gpt-4",
            providerID: "openai",
            time: MessageTime(created: 200, completed: null),
            notice: null,
          ),
        ),
      );
      await Future<void>.delayed(Duration.zero);

      expect(
        (cubit.state as SessionDetailLoaded).messages.map((message) => message.info.id),
        ["message-1", "message-2", "message-3"],
      );
    });

    test("appends a late envelope when its timestamp ties existing messages", () async {
      final mockLoadService = MockSessionDetailLoadService();
      const assistant = MessageWithParts(
        info: Message.assistant(
          id: "a-assistant",
          sessionID: _sessionId,
          agent: "build",
          modelID: "gpt-4",
          providerID: "openai",
          time: MessageTime(created: 100, completed: null),
          notice: null,
        ),
        parts: <MessagePart>[],
      );
      when(
        () => mockLoadService.load(
          session: any(named: "session"),
          projectId: any(named: "projectId"),
        ),
      ).thenAnswer(
        (_) async => const SessionDetailLoadResult.loaded(
          snapshot: SessionDetailSnapshot(
            areOptionsStale: false,
            bridgeQueuedPrompts: [],
            pluginId: "opencode",
            supportsPromptAttachments: false,
            supportsFileUploads: false,
            offersSessionMcp: true,
            sideQuestions: SideQuestionAvailability.unresolved,
            messages: <MessageWithParts>[assistant],
            olderMessagesCursor: null,
            userMessagesBefore: null,
            promptBefore: null,
            awaitingHarnessSync: false,
            pendingQuestions: <PendingQuestion>[],
            pendingPermissions: <PendingPermission>[],
            editsAutoAccepted: false,
            childSessions: <Session>[],
            statuses: <String, SessionStatus>{},
            agents: <AgentInfo>[],
            providerData: null,
            commands: <CommandInfo>[],
            canonicalSessionTitle: null,
            promptDefaults: null,
            isRootSession: true,
            isArchived: false,
            cannotContinueMessage: null,
            namesCommandInvocations: false,
            supportsRewind: false,
          ),
        ),
      );

      final cubit = createCubit(loadService: mockLoadService);
      await _awaitLoaded(cubit);
      sessionEvents.add(
        const SesoriMessageUpdated(
          info: Message.user(
            invocation: null,
            handoff: null,
            promptId: null,
            id: "z-user",
            sessionID: _sessionId,
            agent: "build",
            time: MessageTime(created: 100, completed: null),
          ),
        ),
      );
      await Future<void>.delayed(Duration.zero);

      expect(
        (cubit.state as SessionDetailLoaded).messages.map((message) => message.info.id),
        ["a-assistant", "z-user"],
      );
    });

    test("appends a later same-time user envelope after an existing turn", () async {
      final mockLoadService = MockSessionDetailLoadService();
      const messages = <MessageWithParts>[
        MessageWithParts(
          info: Message.user(
            invocation: null,
            handoff: null,
            promptId: null,
            id: "user-1",
            sessionID: _sessionId,
            agent: "build",
            time: MessageTime(created: 100, completed: null),
          ),
          parts: <MessagePart>[],
        ),
        MessageWithParts(
          info: Message.assistant(
            id: "assistant-1",
            sessionID: _sessionId,
            agent: "build",
            modelID: "gpt-4",
            providerID: "openai",
            time: MessageTime(created: 100, completed: null),
            notice: null,
          ),
          parts: <MessagePart>[],
        ),
      ];
      when(
        () => mockLoadService.load(
          session: any(named: "session"),
          projectId: any(named: "projectId"),
        ),
      ).thenAnswer(
        (_) async => const SessionDetailLoadResult.loaded(
          snapshot: SessionDetailSnapshot(
            areOptionsStale: false,
            bridgeQueuedPrompts: [],
            pluginId: "opencode",
            supportsPromptAttachments: false,
            supportsFileUploads: false,
            offersSessionMcp: true,
            sideQuestions: SideQuestionAvailability.unresolved,
            messages: messages,
            olderMessagesCursor: null,
            userMessagesBefore: null,
            promptBefore: null,
            awaitingHarnessSync: false,
            pendingQuestions: <PendingQuestion>[],
            pendingPermissions: <PendingPermission>[],
            editsAutoAccepted: false,
            childSessions: <Session>[],
            statuses: <String, SessionStatus>{},
            agents: <AgentInfo>[],
            providerData: null,
            commands: <CommandInfo>[],
            canonicalSessionTitle: null,
            promptDefaults: null,
            isRootSession: true,
            isArchived: false,
            cannotContinueMessage: null,
            namesCommandInvocations: false,
            supportsRewind: false,
          ),
        ),
      );

      final cubit = createCubit(loadService: mockLoadService);
      await _awaitLoaded(cubit);
      sessionEvents.add(
        const SesoriMessageUpdated(
          info: Message.user(
            invocation: null,
            handoff: null,
            promptId: null,
            id: "user-2",
            sessionID: _sessionId,
            agent: "build",
            time: MessageTime(created: 100, completed: null),
          ),
        ),
      );
      await Future<void>.delayed(Duration.zero);

      expect(
        (cubit.state as SessionDetailLoaded).messages.map((message) => message.info.id),
        ["user-1", "assistant-1", "user-2"],
      );
    });

    test("does not buffer irrelevant global events (PTY, file watcher, etc.)", () async {
      final mockLoadService = MockSessionDetailLoadService();
      final completer = Completer<SessionDetailLoadResult>();

      when(
        () => mockLoadService.load(
          session: any(named: "session"),
          projectId: any(named: "projectId"),
        ),
      ).thenAnswer((_) => completer.future);

      final cubit = createCubit(loadService: mockLoadService);

      // Emit high-volume irrelevant global events while loading
      globalEvents.add(SseEvent(data: const SesoriServerHeartbeat()));
      globalEvents.add(SseEvent(data: const SesoriVcsBranchUpdated()));
      globalEvents.add(SseEvent(data: const SesoriFileEdited(file: null)));
      globalEvents.add(SseEvent(data: const SesoriInstallationUpdateAvailable(version: null)));
      await Future<void>.delayed(Duration.zero);

      expect(cubit.state, const SessionDetailState.loading(launchHandoff: null, seededComposer: null));

      // Complete the load
      completer.complete(
        const SessionDetailLoadResult.loaded(
          snapshot: SessionDetailSnapshot(
            areOptionsStale: false,
            bridgeQueuedPrompts: [],
            pluginId: "opencode",
            supportsPromptAttachments: false,
            supportsFileUploads: false,
            offersSessionMcp: true,
            sideQuestions: SideQuestionAvailability.unresolved,
            messages: <MessageWithParts>[],
            olderMessagesCursor: null,
            userMessagesBefore: null,
            promptBefore: null,
            awaitingHarnessSync: false,
            pendingQuestions: <PendingQuestion>[],
            pendingPermissions: <PendingPermission>[],
            editsAutoAccepted: false,
            childSessions: <Session>[],
            statuses: <String, SessionStatus>{},
            agents: <AgentInfo>[],
            providerData: null,
            commands: <CommandInfo>[],
            canonicalSessionTitle: null,
            promptDefaults: null,
            isRootSession: true,
            isArchived: false,
            cannotContinueMessage: null,
            namesCommandInvocations: false,
            supportsRewind: false,
          ),
        ),
      );
      await _awaitLoaded(cubit);

      // No children or other side effects from the irrelevant events
      final state = cubit.state as SessionDetailLoaded;
      expect(state.children, isEmpty);
      expect(state.pendingPermissions, isEmpty);
      expect(state.pendingQuestions, isEmpty);
    });
  });
}

Future<void> _awaitLoaded(SessionDetailCubit cubit) async {
  await awaitState(
    cubit: cubit,
    predicate: (state) => state is SessionDetailLoaded,
    description: "SessionDetailLoaded",
  );
}

Future<void> _awaitLoadedWithCommand(
  SessionDetailCubit cubit, {
  required String command,
}) async {
  await awaitState(
    cubit: cubit,
    predicate: (state) =>
        state is SessionDetailLoaded &&
        !state.isRefreshing &&
        state.availableCommands.any((item) => item.name == command),
    description: "available command '$command'",
  );
}

Future<void> _awaitCondition(bool Function() condition) async {
  for (var i = 0; i < 100; i++) {
    if (condition()) return;
    await Future<void>.delayed(Duration.zero);
  }
  fail("Timed out waiting for condition");
}

const _streamedMessageId = "message-1";
const _streamedPartId = "stream-part";

/// Text and reasoning parts stream through the same buffer; each case runs for both.
enum _StreamedPartKind() {
  text,
  reasoning,
  runningCompaction;

  MessagePart part({required String content}) => switch (this) {
    _StreamedPartKind.text => MessagePart.text(
      id: _streamedPartId,
      sessionID: _sessionId,
      messageID: _streamedMessageId,
      text: content,
    ),
    _StreamedPartKind.reasoning => MessagePart.reasoning(
      id: _streamedPartId,
      sessionID: _sessionId,
      messageID: _streamedMessageId,
      text: content,
    ),
    _StreamedPartKind.runningCompaction => MessagePart.compaction(
      id: _streamedPartId,
      sessionID: _sessionId,
      messageID: _streamedMessageId,
      state: CompactionState.running(summary: content),
    ),
  };

  SesoriMessagePartDelta delta({required String delta}) => SesoriMessagePartDelta(
    sessionID: _sessionId,
    messageID: _streamedMessageId,
    partID: _streamedPartId,
    field: name,
    delta: delta,
  );
}

MessageWithParts _assistantMessage({required List<MessagePart> parts}) => MessageWithParts(
  info: const Message.assistant(
    id: _streamedMessageId,
    sessionID: _sessionId,
    agent: "build",
    modelID: null,
    providerID: null,
    time: MessageTime(created: 100, completed: null),
    notice: null,
  ),
  parts: parts,
);

SessionDetailSnapshot _snapshot({
  required List<MessageWithParts> messages,
  int? olderMessagesCursor,
  bool isArchived = false,
  SideQuestionAvailability sideQuestions = SideQuestionAvailability.unresolved,
}) => SessionDetailSnapshot(
  areOptionsStale: false,
  bridgeQueuedPrompts: const [],
  pluginId: "opencode",
  supportsPromptAttachments: false,
  supportsFileUploads: false,
  offersSessionMcp: true,
  sideQuestions: sideQuestions,
  messages: messages,
  olderMessagesCursor: olderMessagesCursor,
  userMessagesBefore: null,
  promptBefore: null,
  awaitingHarnessSync: false,
  pendingQuestions: const <PendingQuestion>[],
  pendingPermissions: const <PendingPermission>[],
  editsAutoAccepted: false,
  childSessions: const <Session>[],
  statuses: const <String, SessionStatus>{},
  agents: const <AgentInfo>[],
  providerData: null,
  commands: const <CommandInfo>[],
  canonicalSessionTitle: null,
  promptDefaults: null,
  isRootSession: true,
  isArchived: isArchived,
  cannotContinueMessage: null,
  namesCommandInvocations: false,
  supportsRewind: false,
);

Future<void> _awaitStreamingText(SessionDetailCubit cubit, {required String partId, required String text}) async {
  await awaitState(
    cubit: cubit,
    predicate: (state) => state is SessionDetailLoaded && state.streamingText[partId] == text,
    description: "streaming text '$text' for $partId",
  );
}

QueuedSessionSubmission? _sendingOf({required SessionDetailLoaded state}) => switch (state.localSend) {
  LocalSendSending(:final submission) => submission,
  LocalSendIdle() || LocalSendFailed() => null,
};
