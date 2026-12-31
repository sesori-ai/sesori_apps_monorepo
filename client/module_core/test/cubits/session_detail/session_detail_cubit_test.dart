import "dart:async";
import "dart:convert";
import "dart:typed_data";

import "package:bloc_test/bloc_test.dart";
import "package:mocktail/mocktail.dart";
import "package:rxdart/rxdart.dart";
import "package:sesori_auth/sesori_auth.dart";
import "package:sesori_dart_core/src/capabilities/server_connection/connection_service.dart" show ClockProvider;
import "package:sesori_dart_core/src/capabilities/server_connection/models/connection_status.dart";
import "package:sesori_dart_core/src/capabilities/server_connection/models/sse_event.dart";
import "package:sesori_dart_core/src/capabilities/server_connection/request_computer.dart";
import "package:sesori_dart_core/src/capabilities/server_connection/server_connection_config.dart";
import "package:sesori_dart_core/src/cubits/session_detail/interrupted_turn.dart";
import "package:sesori_dart_core/src/cubits/session_detail/local_send_phase.dart";
import "package:sesori_dart_core/src/cubits/session_detail/prompt_turn_shape.dart";
import "package:sesori_dart_core/src/cubits/session_detail/session_abort_outcome.dart";
import "package:sesori_dart_core/src/cubits/session_detail/session_detail_cubit.dart";
import "package:sesori_dart_core/src/cubits/session_detail/session_detail_notice.dart";
import "package:sesori_dart_core/src/cubits/session_detail/session_detail_state.dart";
import "package:sesori_dart_core/src/foundation/models/composer/composer_attachment.dart";
import "package:sesori_dart_core/src/foundation/models/composer/composer_draft.dart";
import "package:sesori_dart_core/src/foundation/models/composer/prompt_send_failure.dart";
import "package:sesori_dart_core/src/foundation/models/composer/queued_session_submission.dart";
import "package:sesori_dart_core/src/foundation/models/file_reference/file_reference.dart";
import "package:sesori_dart_core/src/foundation/models/product_analytics/product_analytics_event.dart";
import "package:sesori_dart_core/src/foundation/models/session_interaction_state.dart";
import "package:sesori_dart_core/src/foundation/models/session_options/session_options_request_mode.dart";
import "package:sesori_dart_core/src/platform/lifecycle_source.dart";
import "package:sesori_dart_core/src/repositories/models/agent_account_switch.dart";
import "package:sesori_dart_core/src/repositories/models/plugin_discovery_snapshot.dart";
import "package:sesori_dart_core/src/repositories/models/plugin_management_result.dart";
import "package:sesori_dart_core/src/repositories/models/session_abort_rejected_exception.dart";
import "package:sesori_dart_core/src/repositories/models/session_options_repository_result.dart";
import "package:sesori_dart_core/src/repositories/models/session_prompt_index_result.dart";
import "package:sesori_dart_core/src/repositories/permission_repository.dart";
import "package:sesori_dart_core/src/repositories/plugin_repository.dart";
import "package:sesori_dart_core/src/repositories/session_repository.dart";
import "package:sesori_dart_core/src/services/bridge_settings_service.dart";
import "package:sesori_dart_core/src/services/fast_mode_toggle_calculator.dart";
import "package:sesori_dart_core/src/services/file_reference_open_service.dart";
import "package:sesori_dart_core/src/services/models/file_reference_open_outcome.dart";
import "package:sesori_dart_core/src/services/models/sesori_chat_match.dart";
import "package:sesori_dart_core/src/services/models/session_activity_info.dart";
import "package:sesori_dart_core/src/services/plugin_management_service.dart";
import "package:sesori_dart_core/src/services/queued_prompt_take_back_service.dart";
import "package:sesori_dart_core/src/services/sesori_agents_service.dart";
import "package:sesori_dart_core/src/services/session_abort_service.dart";
import "package:sesori_dart_core/src/services/session_approval_calculator.dart";
import "package:sesori_dart_core/src/services/session_approval_service.dart";
import "package:sesori_dart_core/src/services/session_auto_continuation_service.dart";
import "package:sesori_dart_core/src/services/session_detail_load_service.dart";
import "package:sesori_dart_core/src/services/session_interaction_calculator.dart";
import "package:sesori_dart_core/src/services/session_viewing_service.dart";
import "package:sesori_dart_core/src/services/sse_event_tracker.dart";
import "package:sesori_shared/sesori_shared.dart";
import "package:test/test.dart";

import "../../helpers/test_helpers.dart";
import "../../services/session_interaction_calculator_test.dart" show managementFixture;
import "staged_send_actions.dart";

class MockPermissionRepository() extends Mock implements PermissionRepository;

class MockPluginRepository() extends Mock implements PluginRepository;

void main() {
  const sessionId = "session-1";

  setUpAll(() {
    registerAllFallbackValues();
    registerFallbackValue(NotificationCategory.aiInteraction);
    registerFallbackValue(PermissionReply.once);
  });

  group("SessionDetailCubit", () {
    late MockSessionRepository mockSourceRepository;
    late MockSessionApi mockSessionApi;
    late MockSessionRepository mockSessionRepository;
    late MockPluginRepository mockPluginRepository;
    late MockConnectionService mockConnectionService;
    late MockNotificationCanceller mockNotificationCanceller;
    late MockPermissionRepository mockPermissionRepository;
    late MockFailureReporter mockFailureReporter;
    late MockProductAnalyticsService mockProductAnalyticsService;
    late FakeFeedbackPromptService feedbackPromptService;
    late SessionDetailLoadService loadService;
    late SessionRepository promptDispatcher;
    late BehaviorSubject<SesoriSessionEvent> sessionEvents;
    late BehaviorSubject<SseEvent> globalEvents;
    late BehaviorSubject<ConnectionStatus> connectionStatus;

    setUp(() {
      mockSourceRepository = MockSessionRepository();
      mockSessionApi = MockSessionApi();
      mockSessionRepository = MockSessionRepository();
      mockPluginRepository = MockPluginRepository();
      mockConnectionService = MockConnectionService();
      mockNotificationCanceller = MockNotificationCanceller();
      mockPermissionRepository = MockPermissionRepository();
      mockFailureReporter = MockFailureReporter();
      mockProductAnalyticsService = MockProductAnalyticsService();
      feedbackPromptService = FakeFeedbackPromptService();
      stubProductAnalyticsService(service: mockProductAnalyticsService);
      _stubPromptAttachmentCapability(
        repository: mockPluginRepository,
        pluginId: "plugin-1",
        supportsPromptAttachments: false,
        supportsFileUploads: false,
      );
      loadService = SessionDetailLoadService(
        repository: mockSessionRepository,
        pluginRepository: mockPluginRepository,
        sideChatRepository: MockSideChatRepository(),
        connectionService: mockConnectionService,
      );
      promptDispatcher = mockSessionRepository;
      sessionEvents = BehaviorSubject<SesoriSessionEvent>();
      globalEvents = BehaviorSubject<SseEvent>();
      connectionStatus = BehaviorSubject<ConnectionStatus>();

      when(
        () => mockFailureReporter.recordFailure(
          error: any(named: "error"),
          stackTrace: any(named: "stackTrace"),
          uniqueIdentifier: any(named: "uniqueIdentifier"),
          fatal: any(named: "fatal"),
          reason: any(named: "reason"),
          information: any(named: "information"),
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

      delegateSessionRepository(
        repository: mockSessionRepository,
        source: mockSourceRepository,
        optionsSource: mockSessionApi,
      );
      stubSessionRepositoryGetSession(repository: mockSessionRepository, sessionId: sessionId);

      _stubAllDefaults(
        mockSourceRepository,
        mockSourceRepository,
        mockConnectionService,
        optionsApi: mockSessionApi,
        sessionId: sessionId,
        notificationCanceller: mockNotificationCanceller,
        sessionEvents: sessionEvents,
        globalEvents: globalEvents,
        connectionStatus: connectionStatus,
      );
    });

    /// Builds the cubit under test with the collaborators every case shares.
    ///
    /// Only the viewing service and the lifecycle source differ between cases,
    /// so each test names just the seam it exercises.
    SessionDetailCubit buildCubit({
      SessionViewingService? sessionViewingService,
      LifecycleSource? lifecycleSource,
      PluginManagementService? pluginManagementService,
      BridgeSettingsService? bridgeSettingsService,
      SseEventTracker? sseEventTracker,
      FileReferenceOpenService? fileReferenceOpenService,
      SesoriAgentsService? agentsService,
      ClockProvider clock = const ClockProvider(),
      String pageSessionId = sessionId,
    }) => SessionDetailCubit(
      mockConnectionService,
      pluginManagementService: pluginManagementService ?? stubbedPluginManagementService(),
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
      sessionViewingService: sessionViewingService ?? stubbedSessionViewingService(),
      lifecycleSource: lifecycleSource ?? MockLifecycleSource(),
      composerDraftRepository: inMemoryComposerDraftRepository(),
      productAnalyticsService: mockProductAnalyticsService,
      feedbackPromptService: feedbackPromptService,
      sessionId: pageSessionId,
      projectId: "project-1",
      notificationCanceller: mockNotificationCanceller,
      failureReporter: mockFailureReporter,
      bridgeSettingsService: bridgeSettingsService ?? stubbedBridgeSettingsService(),
      sseEventTracker: sseEventTracker ?? MockSseEventTracker(),
      fileReferenceOpenService: fileReferenceOpenService ?? MockFileReferenceOpenService(),
      composerRestore: MockMessageComposerRestoreService(),
      agentsService: agentsService ?? stubbedSesoriAgentsService(),
      sessionLaunchService: inMemorySessionLaunchService(launchRepository: inMemorySessionLaunchRepository()),
      clock: clock,
    );

    tearDown(() async {
      await sessionEvents.close();
      await globalEvents.close();
      await connectionStatus.close();
    });

    group("orchestrator account switch", () {
      const work = HarnessAccountSummary(id: "work", label: "Work", email: null);

      MockSesoriAgentsService orchestratorAgents({required String? agentId}) {
        final agents = MockSesoriAgentsService();
        when(() => agents.accountSwitchAgentOf(sessionId: sessionId)).thenAnswer((_) => Stream.value(agentId));
        when(() => agents.sesoriChatMatch(sessionId: sessionId)).thenAnswer(
          (_) => Stream.value(agentId == null ? SesoriChatMatch.otherSession : SesoriChatMatch.sesoriChat),
        );
        return agents;
      }

      test("offers the harness's added accounts and shows the one a switch set", () async {
        final agents = orchestratorAgents(agentId: "sesori");
        when(
          () => agents.setAccount(
            computer: any(named: "computer"),
            agentId: "sesori",
            accountId: "work",
          ),
        ).thenAnswer(
          (_) async => AgentAccountSwitched(
            session: testSession(id: sessionId).copyWith(accountId: "work"),
          ),
        );
        final cubit = buildCubit(
          agentsService: agents,
          pluginManagementService: pluginManagementServiceWithAccounts(pluginId: "plugin-1", accounts: const [work]),
        );
        addTearDown(cubit.close);
        await awaitState(
          cubit: cubit,
          predicate: (state) => state is SessionDetailLoaded && state.accountChoices.isNotEmpty,
          description: "loaded with the account choices",
        );

        expect(await cubit.setAccount(accountId: "work"), AgentAccountSwitchOutcome.done);
        expect(cubit.state, isA<SessionDetailLoaded>().having((s) => s.session.accountId, "accountId", "work"));
      });

      test("says why the bridge refused a switch", () async {
        final agents = orchestratorAgents(agentId: "sesori");
        when(
          () => agents.setAccount(
            computer: any(named: "computer"),
            agentId: "sesori",
            accountId: "work",
          ),
        ).thenAnswer(
          (_) async => const AgentAccountSwitchNotDone(outcome: AgentAccountSwitchOutcome.turnNotStopped),
        );
        final cubit = buildCubit(
          agentsService: agents,
          pluginManagementService: pluginManagementServiceWithAccounts(pluginId: "plugin-1", accounts: const [work]),
        );
        addTearDown(cubit.close);
        await awaitState(
          cubit: cubit,
          predicate: (state) => state is SessionDetailLoaded && state.accountChoices.isNotEmpty,
          description: "loaded with the account choices",
        );

        expect(await cubit.setAccount(accountId: "work"), AgentAccountSwitchOutcome.turnNotStopped);
        expect(cubit.state, isA<SessionDetailLoaded>().having((s) => s.session.accountId, "accountId", isNull));
      });

      test("offers no accounts for a session that is not a switchable orchestrator chat", () async {
        final cubit = buildCubit(
          agentsService: orchestratorAgents(agentId: null),
          pluginManagementService: pluginManagementServiceWithAccounts(pluginId: "plugin-1", accounts: const [work]),
        );
        addTearDown(cubit.close);
        await awaitState(cubit: cubit, predicate: (state) => state is SessionDetailLoaded, description: "loaded");
        await pumpEventQueue();

        expect(cubit.state, isA<SessionDetailLoaded>().having((s) => s.accountChoices, "accountChoices", isEmpty));
      });
    });

    group("mode choices", () {
      Future<SessionDetailLoaded> loaded({required Stream<SesoriChatMatch> match}) async {
        final agents = MockSesoriAgentsService();
        when(() => agents.accountSwitchAgentOf(sessionId: sessionId)).thenAnswer((_) => Stream.value(null));
        when(() => agents.sesoriChatMatch(sessionId: sessionId)).thenAnswer((_) => match);
        final cubit = buildCubit(agentsService: agents);
        addTearDown(cubit.close);
        await awaitState(cubit: cubit, predicate: (state) => state is SessionDetailLoaded, description: "loaded");
        await pumpEventQueue();
        return cubit.state as SessionDetailLoaded;
      }

      test("Sesori's chat offers no agent to choose", () async {
        final state = await loaded(match: Stream.value(SesoriChatMatch.sesoriChat));

        expect(state.availableAgents, isNotEmpty);
        expect(state.modeChoices, isEmpty);
      });

      test("any other session offers every available agent", () async {
        final state = await loaded(match: Stream.value(SesoriChatMatch.otherSession));

        expect(state.availableAgents, isNotEmpty);
        expect(state.modeChoices, state.availableAgents);
      });

      test("offers none until Sesori's profiles tell which chat this is, then every agent", () async {
        final match = StreamController<SesoriChatMatch>();
        addTearDown(match.close);
        final agents = MockSesoriAgentsService();
        when(() => agents.accountSwitchAgentOf(sessionId: sessionId)).thenAnswer((_) => Stream.value(null));
        when(() => agents.sesoriChatMatch(sessionId: sessionId)).thenAnswer((_) => match.stream);
        final cubit = buildCubit(agentsService: agents);
        addTearDown(cubit.close);
        await awaitState(cubit: cubit, predicate: (state) => state is SessionDetailLoaded, description: "loaded");
        await pumpEventQueue();
        expect(cubit.state, isA<SessionDetailLoaded>().having((s) => s.modeChoices, "modeChoices", isEmpty));

        match.add(SesoriChatMatch.otherSession);
        await awaitState(
          cubit: cubit,
          predicate: (state) => state is SessionDetailLoaded && state.modeChoices.isNotEmpty,
          description: "loaded with mode choices",
        );
      });
    });

    test("carries the last-known YOLO setting and follows its changes", () async {
      final yoloSettings = BehaviorSubject.seeded(const YoloSettingsResponse(enabled: true));
      addTearDown(yoloSettings.close);
      final bridgeSettingsService = MockBridgeSettingsService();
      when(() => bridgeSettingsService.yoloSettings).thenAnswer((_) => yoloSettings.stream);
      final cubit = buildCubit(bridgeSettingsService: bridgeSettingsService);
      addTearDown(cubit.close);

      await awaitState(
        cubit: cubit,
        predicate: (state) => state is SessionDetailLoaded && state.approvalControl is SessionApprovalBridgeWideYolo,
        description: "loaded with bridge-wide YOLO on",
      );

      yoloSettings.add(const YoloSettingsResponse(enabled: false));
      await awaitState(
        cubit: cubit,
        predicate: (state) => state is SessionDetailLoaded && state.approvalControl is SessionApprovalHidden,
        description: "YOLO off on an older bridge",
      );
    });

    test("carries whether the bridge reports the main agent mid-turn and follows it", () async {
      final tracker = MockSseEventTracker();
      tracker.emitSessionActivity(const {
        "project-1": {
          sessionId: SessionActivityInfo(
            sending: null,
            mainAgentRunning: true,
            isRunning: true,
            lastUserActivityAt: null,
            updatedAt: null,
          ),
        },
      });
      final cubit = buildCubit(sseEventTracker: tracker);
      addTearDown(cubit.close);

      await awaitState(
        cubit: cubit,
        predicate: (state) => state is SessionDetailLoaded && state.mainAgentRunning,
        description: "loaded with the main agent running",
      );

      tracker.emitSessionActivity(const {
        "project-1": {
          sessionId: SessionActivityInfo(
            sending: null,
            backgroundTaskCount: 1,
            isRunning: true,
            lastUserActivityAt: null,
            updatedAt: null,
          ),
        },
      });
      await awaitState(
        cubit: cubit,
        predicate: (state) => state is SessionDetailLoaded && !state.mainAgentRunning,
        description: "only sub-agents running",
      );
    });

    test("keeps the bridge's prompt defaults as reported for surfaces that only show them", () async {
      const recorded = SessionPromptDefaults(
        agent: "explore",
        model: AgentModel(providerID: "anthropic", modelID: "claude-3-5-sonnet", variant: "high"),
      );
      stubSessionRepositoryGetSession(
        repository: mockSessionRepository,
        sessionId: sessionId,
        session: testSession(id: sessionId, promptDefaults: recorded),
      );
      final cubit = buildCubit();
      addTearDown(cubit.close);

      final loaded = await awaitState(
        cubit: cubit,
        predicate: (state) => state is SessionDetailLoaded,
        description: "loaded",
      );
      expect((loaded as SessionDetailLoaded).promptDefaults, recorded);

      const changed = SessionPromptDefaults(agent: "general", model: null);
      sessionEvents.add(const SesoriSessionPromptDefaultsChanged(sessionID: sessionId, promptDefaults: changed));
      await awaitState(
        cubit: cubit,
        predicate: (state) => state is SessionDetailLoaded && state.promptDefaults == changed,
        description: "prompt defaults followed",
      );
    });

    group("approval mode", () {
      Future<SessionDetailCubit> loadedCubit({
        required bool bridgeYolo,
        required SessionApprovalMode? sessionOverride,
      }) async {
        stubSessionRepositoryGetSession(
          repository: mockSessionRepository,
          sessionId: sessionId,
          session: testSession(id: sessionId).copyWith(approvalOverride: sessionOverride),
        );
        final yoloSettings = BehaviorSubject.seeded(
          YoloSettingsResponse(enabled: bridgeYolo, supportsSessionOverride: true),
        );
        addTearDown(yoloSettings.close);
        final bridgeSettingsService = MockBridgeSettingsService();
        when(() => bridgeSettingsService.yoloSettings).thenAnswer((_) => yoloSettings.stream);
        final cubit = buildCubit(bridgeSettingsService: bridgeSettingsService);
        addTearDown(cubit.close);
        await awaitState(cubit: cubit, predicate: (state) => state is SessionDetailLoaded, description: "loaded");
        return cubit;
      }

      void replyWith({required SessionApprovalMode? sent}) {
        when(
          () => mockSessionRepository.setApprovalOverride(
            computer: any(named: "computer"),
            sessionId: sessionId,
            approvalOverride: sent,
          ),
        ).thenAnswer(
          (_) async => ApiResponse.success(testSession(id: sessionId).copyWith(approvalOverride: sent)),
        );
      }

      SessionApprovalControl controlOf(SessionDetailCubit cubit) =>
          (cubit.state as SessionDetailLoaded).approvalControl;

      test("picking YOLO over an asking default stores a YOLO override", () async {
        replyWith(sent: SessionApprovalMode.yolo);
        final cubit = await loadedCubit(bridgeYolo: false, sessionOverride: null);
        expect(
          controlOf(cubit),
          isA<SessionApprovalPerSession>().having((c) => c.effective, "effective", SessionApprovalMode.ask),
        );

        await cubit.setApprovalMode(mode: SessionApprovalMode.yolo);

        verify(
          () => mockSessionRepository.setApprovalOverride(
            computer: any(named: "computer"),
            sessionId: sessionId,
            approvalOverride: SessionApprovalMode.yolo,
          ),
        ).called(1);
        expect(
          controlOf(cubit),
          isA<SessionApprovalPerSession>()
              .having((c) => c.effective, "effective", SessionApprovalMode.yolo)
              .having((c) => c.bridgeDefault, "bridgeDefault", SessionApprovalMode.ask),
        );
      });

      test("picking the bridge default clears the override", () async {
        replyWith(sent: null);
        final cubit = await loadedCubit(bridgeYolo: true, sessionOverride: SessionApprovalMode.ask);

        await cubit.setApprovalMode(mode: SessionApprovalMode.yolo);

        verify(
          () => mockSessionRepository.setApprovalOverride(
            computer: any(named: "computer"),
            sessionId: sessionId,
            approvalOverride: null,
          ),
        ).called(1);
        expect(
          controlOf(cubit),
          isA<SessionApprovalPerSession>().having((c) => c.effective, "effective", SessionApprovalMode.yolo),
        );
      });

      test("picking the current mode sends nothing", () async {
        final cubit = await loadedCubit(bridgeYolo: true, sessionOverride: null);

        await cubit.setApprovalMode(mode: SessionApprovalMode.yolo);

        verifyNever(
          () => mockSessionRepository.setApprovalOverride(
            computer: any(named: "computer"),
            sessionId: any(named: "sessionId"),
            approvalOverride: any(named: "approvalOverride"),
          ),
        );
      });

      test("keeps the acknowledged mode and reports a failed change", () async {
        when(
          () => mockSessionRepository.setApprovalOverride(
            computer: any(named: "computer"),
            sessionId: sessionId,
            approvalOverride: SessionApprovalMode.yolo,
          ),
        ).thenAnswer((_) async => ApiResponse.error(ApiError.generic()));
        final cubit = await loadedCubit(bridgeYolo: false, sessionOverride: null);
        final notice = cubit.noticeStream.first;

        await cubit.setApprovalMode(mode: SessionApprovalMode.yolo);

        expect(await notice, isA<SessionDetailApprovalUpdateFailed>());
        expect(
          controlOf(cubit),
          isA<SessionApprovalPerSession>().having((c) => c.effective, "effective", SessionApprovalMode.ask),
        );
        expect((cubit.state as SessionDetailLoaded).isUpdatingApproval, isFalse);
      });
    });

    test("reports each Prompts screen opening with its entry", () async {
      final cubit = buildCubit(pageSessionId: sessionId);
      addTearDown(cubit.close);
      await awaitState(cubit: cubit, predicate: (state) => state is SessionDetailLoaded, description: "loaded");
      await pumpEventQueue();
      clearInteractions(mockProductAnalyticsService);

      cubit.reportPromptsOpened(entry: AnalyticsPromptsEntry.sessionBar);
      cubit.reportPromptsOpened(entry: AnalyticsPromptsEntry.sessionBar);
      await pumpEventQueue();
      verify(
        () => mockProductAnalyticsService.logEvent(
          event: const ProductAnalyticsEvent.transcriptPromptsOpened(entry: AnalyticsPromptsEntry.sessionBar),
          occurredAtUtc: any(named: "occurredAtUtc"),
        ),
      ).called(2);
    });

    group("openFileReference", () {
      late MockFileReferenceOpenService openService;

      setUp(() {
        openService = MockFileReferenceOpenService();
        registerFallbackValue(const FileReference(absolutePath: "/fallback.txt", line: null));
      });

      Future<SessionDetailCubit> loadedCubit() async {
        final cubit = buildCubit(fileReferenceOpenService: openService);
        addTearDown(cubit.close);
        await awaitState(cubit: cubit, predicate: (state) => state is SessionDetailLoaded, description: "loaded");
        return cubit;
      }

      test("resolves against the session directory and returns how the file opened", () async {
        const outcome = FileReferenceOpenedLocally();
        when(
          () => openService.open(
            computer: any(named: "computer"),
            reference: any(named: "reference"),
          ),
        ).thenAnswer((_) async => outcome);
        final cubit = await loadedCubit();
        final directory = cubit.state.hydratedSession?.directory;

        expect(await cubit.openFileReference(raw: "lib/main.dart:9"), same(outcome));
        verify(
          () => openService.open(
            computer: any(named: "computer"),
            reference: FileReference(absolutePath: "$directory/lib/main.dart", line: 9),
          ),
        ).called(1);
      });

      test("ignores text that is not a file reference", () async {
        final cubit = await loadedCubit();

        expect(await cubit.openFileReference(raw: "foo()"), isNull);
        verifyNever(
          () => openService.open(
            computer: any(named: "computer"),
            reference: any(named: "reference"),
          ),
        );
      });
    });

    group("auto continuation", () {
      const disabled = SessionAutoContinuationView(
        enabled: false,
        availability: AutoContinuationAvailability.conditional,
        status: SessionAutoContinuationStatus.resetKnown(resetAt: 100000, continueAt: 220000),
      );
      const enabled = SessionAutoContinuationView(
        enabled: true,
        availability: AutoContinuationAvailability.conditional,
        status: SessionAutoContinuationStatus.resetKnown(resetAt: 100000, continueAt: 220000),
      );

      Future<SessionDetailCubit> loadedCubit() async {
        stubSessionRepositoryGetSession(
          repository: mockSessionRepository,
          sessionId: sessionId,
          session: testSession(id: sessionId).copyWith(autoContinuation: disabled),
        );
        final cubit = buildCubit();
        addTearDown(cubit.close);
        await awaitState(cubit: cubit, predicate: (state) => state is SessionDetailLoaded, description: "loaded");
        return cubit;
      }

      test("waits for acknowledgement and ignores duplicate taps while saving", () async {
        final response = Completer<ApiResponse<Session>>();
        when(
          () => mockSessionRepository.setAutoContinuation(
            computer: any(named: "computer"),
            sessionId: sessionId,
            enabled: true,
          ),
        ).thenAnswer((_) => response.future);
        final cubit = await loadedCubit();
        final saving = cubit.setAutoContinuation(enabled: true);
        expect(cubit.state.autoContinuationUpdatePending, isTrue);
        expect(cubit.state.hydratedSession?.autoContinuation, disabled);
        await cubit.setAutoContinuation(enabled: true);
        verify(
          () => mockSessionRepository.setAutoContinuation(
            computer: any(named: "computer"),
            sessionId: sessionId,
            enabled: true,
          ),
        ).called(1);

        response.complete(ApiResponse.success(testSession(id: sessionId).copyWith(autoContinuation: enabled)));
        await saving;
        expect(cubit.state.hydratedSession?.autoContinuation, enabled);
        expect(cubit.state.autoContinuationUpdatePending, isFalse);
      });

      test("keeps the last acknowledged setting and reports a failed update", () async {
        when(
          () => mockSessionRepository.setAutoContinuation(
            computer: any(named: "computer"),
            sessionId: sessionId,
            enabled: true,
          ),
        ).thenAnswer((_) async => ApiResponse.error(ApiError.generic()));
        final cubit = await loadedCubit();
        final notice = cubit.noticeStream.first;
        await cubit.setAutoContinuation(enabled: true);
        expect(await notice, isA<SessionDetailAutoContinuationUpdateFailed>());
        expect(cubit.state.hydratedSession?.autoContinuation, disabled);
        expect(cubit.state.autoContinuationUpdatePending, isFalse);
      });

      for (final metadataFails in [false, true]) {
        test("preserves an acknowledgement during reload (metadata fails: $metadataFails)", () async {
          final response = Completer<ApiResponse<Session>>();
          when(
            () => mockSessionRepository.setAutoContinuation(
              computer: any(named: "computer"),
              sessionId: sessionId,
              enabled: true,
            ),
          ).thenAnswer((_) => response.future);
          final cubit = await loadedCubit();
          final saving = cubit.setAutoContinuation(enabled: true);
          final metadata = Completer<ApiResponse<Session>>();
          when(() => mockSessionRepository.getSession(sessionId: sessionId)).thenAnswer((_) => metadata.future);
          final reloading = cubit.reload();
          expect(cubit.state, isA<SessionDetailLoading>());
          response.complete(ApiResponse.success(testSession(id: sessionId).copyWith(autoContinuation: enabled)));
          await saving;
          metadata.complete(
            metadataFails
                ? ApiResponse.error(ApiError.generic())
                : ApiResponse.success(testSession(id: sessionId).copyWith(autoContinuation: disabled)),
          );
          await reloading;
          expect(cubit.state.hydratedSession?.autoContinuation, enabled);
          expect(cubit.state.autoContinuationUpdatePending, isFalse);
        });
      }

      for (final historyFails in [false, true]) {
        test("keeps a disable acknowledgement in the unavailable shell (history fails: $historyFails)", () async {
          final session = testSession(id: sessionId).copyWith(autoContinuation: enabled);
          stubSessionRepositoryGetSession(repository: mockSessionRepository, sessionId: sessionId, session: session);
          final management = MockPluginManagementService();
          final snapshots = BehaviorSubject<PluginManagementLoadResult>.seeded(
            managementFixture(
              pluginId: "plugin-1",
              setup: PluginSetupState.authenticationRequired,
              runtime: PluginRuntimeState.blocked,
            ),
          );
          addTearDown(snapshots.close);
          when(() => management.snapshots).thenAnswer((_) => snapshots);
          when(management.refresh).thenAnswer((_) async {});
          when(
            () => mockSourceRepository.getMessages(
              computer: any(named: "computer"),
              sessionId: any(named: "sessionId"),
              limit: any(named: "limit"),
              before: any(named: "before"),
              storedOnly: any(named: "storedOnly"),
            ),
          ).thenAnswer(
            (_) async => historyFails
                ? ApiResponse.error(ApiError.generic())
                : ApiResponse.success(
                    const MessageWithPartsResponse(
                      messages: [],
                      nextCursor: null,
                      userMessagesBefore: null,
                      promptBefore: null,
                      replayedPromptDefaults: null,
                      awaitingHarnessSync: true,
                      cannotContinueMessage: null,
                    ),
                  ),
          );
          final cubit = buildCubit(pluginManagementService: management);
          addTearDown(cubit.close);
          await awaitState(
            cubit: cubit,
            predicate: (state) => state is SessionDetailHarnessUnavailable,
            description: "unavailable shell",
          );
          final response = Completer<ApiResponse<Session>>();
          when(
            () => mockSessionRepository.setAutoContinuation(
              computer: any(named: "computer"),
              sessionId: sessionId,
              enabled: false,
            ),
          ).thenAnswer((_) => response.future);
          final saving = cubit.setAutoContinuation(enabled: false);
          final metadata = Completer<ApiResponse<Session>>();
          when(() => mockSessionRepository.getSession(sessionId: sessionId)).thenAnswer((_) => metadata.future);
          final reloading = cubit.reload();
          response.complete(ApiResponse.success(session.copyWith(autoContinuation: disabled)));
          await saving;
          metadata.complete(ApiResponse.success(session));
          await reloading;
          expect(cubit.state, isA<SessionDetailHarnessUnavailable>());
          expect(cubit.state.hydratedSession?.autoContinuation, disabled);
          expect(cubit.state.autoContinuationUpdatePending, isFalse);
        });
      }

      test("applies changes from another client through the normal session event", () async {
        final cubit = await loadedCubit();
        sessionEvents.add(
          SesoriSessionUpdated(
            info: testSession(id: sessionId).copyWith(autoContinuation: enabled),
          ),
        );
        await awaitState(
          cubit: cubit,
          predicate: (state) => state.hydratedSession?.autoContinuation == enabled,
          description: "remote continuation update",
        );
        expect(cubit.state.autoContinuationUpdatePending, isFalse);
      });

      test("can disable an unavailable preference and reports an already accepted send", () async {
        const submitted = SessionAutoContinuationStatus.submitted(acceptedAt: 230000);
        final cubit = await loadedCubit();
        sessionEvents.add(
          SesoriSessionUpdated(
            info: testSession(id: sessionId).copyWith(
              autoContinuation: const SessionAutoContinuationView(
                enabled: true,
                availability: AutoContinuationAvailability.unavailable,
                status: submitted,
              ),
            ),
          ),
        );
        await awaitState(
          cubit: cubit,
          predicate: (state) => state.hydratedSession?.autoContinuation?.enabled ?? false,
          description: "enabled unavailable preference",
        );
        when(
          () => mockSessionRepository.setAutoContinuation(
            computer: any(named: "computer"),
            sessionId: sessionId,
            enabled: false,
          ),
        ).thenAnswer(
          (_) async => ApiResponse.success(
            testSession(id: sessionId).copyWith(
              autoContinuation: const SessionAutoContinuationView(
                enabled: false,
                availability: AutoContinuationAvailability.unavailable,
                status: submitted,
              ),
            ),
          ),
        );
        final notice = cubit.noticeStream.first;
        await cubit.setAutoContinuation(enabled: false);
        expect(cubit.state.hydratedSession?.autoContinuation?.enabled, isFalse);
        expect(await notice, isA<SessionDetailAutoContinuationAlreadySubmitted>());
      });

      test("settles an in-flight update safely after the screen closes", () async {
        final response = Completer<ApiResponse<Session>>();
        when(
          () => mockSessionRepository.setAutoContinuation(
            computer: any(named: "computer"),
            sessionId: sessionId,
            enabled: true,
          ),
        ).thenAnswer((_) => response.future);
        final cubit = await loadedCubit();
        final saving = cubit.setAutoContinuation(enabled: true);
        await cubit.close();
        response.complete(ApiResponse.success(testSession(id: sessionId).copyWith(autoContinuation: enabled)));
        await saving;
        expect(cubit.isClosed, isTrue);
      });
    });

    group("wake-ups", () {
      const wakeUp = SessionWakeUp(id: "w-1", nextDueAt: 220000, label: "Check CI", repeats: true, runsCommand: false);

      Future<SessionDetailCubit> loadedCubit() async {
        stubSessionRepositoryGetSession(
          repository: mockSessionRepository,
          sessionId: sessionId,
          session: testSession(id: sessionId).copyWith(wakeUps: const [wakeUp]),
        );
        final cubit = buildCubit();
        addTearDown(cubit.close);
        await awaitState(cubit: cubit, predicate: (state) => state is SessionDetailLoaded, description: "loaded");
        return cubit;
      }

      test("cancel applies the session the bridge answers with", () async {
        when(
          () => mockSessionRepository.cancelWakeUp(
            computer: any(named: "computer"),
            sessionId: sessionId,
            wakeUpId: "w-1",
          ),
        ).thenAnswer((_) async => ApiResponse.success(testSession(id: sessionId)));
        final cubit = await loadedCubit();
        expect(cubit.state.hydratedSession?.wakeUps, [wakeUp]);
        await cubit.cancelWakeUp(wakeUpId: "w-1");
        expect(cubit.state.hydratedSession?.wakeUps, isEmpty);
      });

      test("a failed cancel keeps the wake-up and says so", () async {
        when(
          () => mockSessionRepository.cancelWakeUp(
            computer: any(named: "computer"),
            sessionId: sessionId,
            wakeUpId: "w-1",
          ),
        ).thenAnswer((_) async => ApiResponse.error(ApiError.generic()));
        final cubit = await loadedCubit();
        final notice = cubit.noticeStream.first;
        await cubit.cancelWakeUp(wakeUpId: "w-1");
        expect(await notice, isA<SessionDetailWakeUpCancelFailed>());
        expect(cubit.state.hydratedSession?.wakeUps, [wakeUp]);
      });
    });

    group("background commands", () {
      const shell = ActiveSessionBackgroundCommand(id: "b1", command: "sleep 600", startedAt: 1000, stoppable: true);
      const other = ActiveSessionBackgroundCommand(id: "b2", command: "npm run dev", startedAt: 2000, stoppable: true);

      SessionActivityInfo activity(List<ActiveSessionBackgroundCommand> commands) => SessionActivityInfo(
        sending: null,
        backgroundTaskCount: commands.length,
        backgroundCommands: commands,
        isRunning: false,
        lastUserActivityAt: null,
        updatedAt: null,
      );

      Future<(SessionDetailCubit, MockSseEventTracker)> loadedCubit() async {
        final tracker = MockSseEventTracker();
        tracker.emitSessionActivity({
          "project-1": {
            sessionId: activity(const [shell, other]),
          },
        });
        final cubit = buildCubit(sseEventTracker: tracker);
        addTearDown(cubit.close);
        await awaitState(
          cubit: cubit,
          predicate: (state) => state is SessionDetailLoaded && state.backgroundCommands.length == 2,
          description: "loaded with two background commands",
        );
        return (cubit, tracker);
      }

      Set<String> stopping(SessionDetailCubit cubit) => switch (cubit.state) {
        SessionDetailLoaded(:final stoppingBackgroundCommandIds) => stoppingBackgroundCommandIds,
        final other => throw StateError("not loaded: $other"),
      };

      test("stop marks every command stopping until the bridge stops listing it", () async {
        when(
          () => mockSessionRepository.stopBackgroundCommand(
            computer: any(named: "computer"),
            sessionId: sessionId,
            commandId: any(named: "commandId"),
          ),
        ).thenAnswer((_) async => ApiResponse.success(const StopBackgroundCommandResponse.stopped()));
        final (cubit, tracker) = await loadedCubit();

        // "gone" stands for a frozen row's command that already ended.
        await cubit.stopBackgroundCommands(commandIds: const ["b1", "b2", "gone"]);
        expect(stopping(cubit), {"b1", "b2"});
        verify(
          () => mockSessionRepository.stopBackgroundCommand(
            computer: any(named: "computer"),
            sessionId: sessionId,
            commandId: "b1",
          ),
        ).called(1);
        verify(
          () => mockSessionRepository.stopBackgroundCommand(
            computer: any(named: "computer"),
            sessionId: sessionId,
            commandId: "b2",
          ),
        ).called(1);

        tracker.emitSessionActivity({
          "project-1": {
            sessionId: activity(const [other]),
          },
        });
        await awaitState(
          cubit: cubit,
          predicate: (state) => state is SessionDetailLoaded && state.backgroundCommands.length == 1,
          description: "one command left",
        );
        expect(stopping(cubit), {"b2"});
      });

      test("failed stops put Stop back and say why in one notice", () async {
        when(
          () => mockSessionRepository.stopBackgroundCommand(
            computer: any(named: "computer"),
            sessionId: sessionId,
            commandId: "b1",
          ),
        ).thenAnswer(
          (_) async => ApiResponse.success(
            const StopBackgroundCommandResponse.refused(reason: "Claude Code refused to stop this command."),
          ),
        );
        when(
          () => mockSessionRepository.stopBackgroundCommand(
            computer: any(named: "computer"),
            sessionId: sessionId,
            commandId: "b2",
          ),
        ).thenAnswer((_) async => ApiResponse.error(ApiError.generic()));
        final (cubit, _) = await loadedCubit();
        final notices = <SessionDetailNotice>[];
        final subscription = cubit.noticeStream.listen(notices.add);
        addTearDown(subscription.cancel);

        await cubit.stopBackgroundCommands(commandIds: const ["b1", "b2"]);
        await pumpEventQueue();

        expect(stopping(cubit), isEmpty);
        expect(notices, [
          isA<SessionDetailBackgroundCommandStopFailed>()
              .having((notice) => notice.count, "count", 2)
              .having((notice) => notice.reason, "reason", "Claude Code refused to stop this command."),
        ]);
      });
    });

    group("fast mode", () {
      const fastModel = AgentModel(providerID: "anthropic", modelID: "claude-3-5-sonnet", variant: "xhigh");
      // testSession's last update, which stands in for model activity because
      // the default transcript's assistant message carries no timestamps.
      final lastActivity = DateTime.fromMillisecondsSinceEpoch(1700000000000);

      setUp(() {
        when(
          () => mockSessionApi.listProviders(
            projectId: any(named: "projectId"),
            pluginId: any(named: "pluginId"),
          ),
        ).thenAnswer(
          (_) async => ApiResponse.success(
            _fastModeProviders(fastMode: const FastModeSupport.available(promptCacheTtlSeconds: 1800)),
          ),
        );
        stubSessionRepositoryGetSession(
          repository: mockSessionRepository,
          sessionId: sessionId,
          session: testSession(
            id: sessionId,
            promptDefaults: const SessionPromptDefaults(agent: null, model: fastModel, fastMode: true),
          ),
        );
      });

      Future<SessionDetailLoaded> loaded(SessionDetailCubit cubit) => awaitState(
        cubit: cubit,
        predicate: (state) => state is SessionDetailLoaded,
        description: "loaded",
      ).then((state) => state as SessionDetailLoaded);

      test("says so once for each prompt sent, and not for a refused empty one", () async {
        final cubit = buildCubit();
        addTearDown(cubit.close);
        await loaded(cubit);
        var sent = 0;
        final subscription = cubit.promptSentStream.listen((_) => sent++);
        addTearDown(subscription.cancel);

        await cubit.sendMessage(text: " ", command: null, inputMode: ComposerInputMode.typed, attachments: const []);
        await cubit.sendMessage(text: "go", command: null, inputMode: ComposerInputMode.typed, attachments: const []);
        await pumpEventQueue();

        expect(sent, 1);
      });

      test("reconciles fast mode from the prompt defaults and sends it with prompts", () async {
        final cubit = buildCubit();
        addTearDown(cubit.close);
        final state = await loaded(cubit);

        expect(state.fastMode, isTrue);
        expect(state.fastModeControl, FastModeControl.on);

        await cubit.sendMessage(text: "go", command: null, inputMode: ComposerInputMode.typed, attachments: const []);
        verify(
          () => mockSourceRepository.sendMessage(
            promptId: any(named: "promptId"),
            sessionId: sessionId,
            text: "go",
            attachments: any(named: "attachments"),
            agent: any(named: "agent"),
            model: any(named: "model"),
            variant: any(named: "variant"),
            fastMode: true,
            command: null,
            commandSource: any(named: "commandSource"),
            computer: any(named: "computer"),
          ),
        ).called(1);

        sessionEvents.add(
          const SesoriSessionPromptDefaultsChanged(
            sessionID: sessionId,
            promptDefaults: SessionPromptDefaults(agent: null, model: fastModel, fastMode: false),
          ),
        );
        await awaitState(
          cubit: cubit,
          predicate: (state) => state is SessionDetailLoaded && !state.fastMode,
          description: "fast mode reconciled off",
        );
        expect((cubit.state as SessionDetailLoaded).fastModeControl, FastModeControl.off);
      });

      test("sends fast mode off once the selected model's fast mode is unavailable", () async {
        when(
          () => mockSessionApi.listProviders(
            projectId: any(named: "projectId"),
            pluginId: any(named: "pluginId"),
          ),
        ).thenAnswer(
          (_) async => ApiResponse.success(
            _fastModeProviders(
              fastMode: const FastModeSupport.unavailable(reason: FastModeUnavailableReason.extraUsageDisabled),
            ),
          ),
        );
        final cubit = buildCubit();
        addTearDown(cubit.close);
        final state = await loaded(cubit);

        expect(state.fastModeControl, FastModeControl.unavailable);
        expect(
          cubit.fastModeToggleDecision(),
          isA<FastModeToggleUnavailable>().having(
            (decision) => decision.reason,
            "reason",
            FastModeUnavailableReason.extraUsageDisabled,
          ),
        );

        await cubit.sendMessage(text: "go", command: null, inputMode: ComposerInputMode.typed, attachments: const []);
        verify(
          () => mockSourceRepository.sendMessage(
            promptId: any(named: "promptId"),
            sessionId: sessionId,
            text: "go",
            attachments: any(named: "attachments"),
            agent: any(named: "agent"),
            model: any(named: "model"),
            variant: any(named: "variant"),
            fastMode: false,
            command: null,
            commandSource: any(named: "commandSource"),
            computer: any(named: "computer"),
          ),
        ).called(1);
      });

      test("confirms a switch only while the prompt cache is warm", () async {
        var now = lastActivity.add(const Duration(minutes: 10));
        final cubit = buildCubit(clock: _FixedClock(() => now));
        addTearDown(cubit.close);
        await loaded(cubit);

        expect(
          cubit.fastModeToggleDecision(),
          isA<FastModeToggleConfirmCacheReset>().having((decision) => decision.fastMode, "fastMode", isFalse),
        );

        now = lastActivity.add(const Duration(minutes: 30));
        expect(
          cubit.fastModeToggleDecision(),
          isA<FastModeToggleApply>().having((decision) => decision.fastMode, "fastMode", isFalse),
        );

        cubit.setFastMode(false);
        expect((cubit.state as SessionDetailLoaded).runsFastMode, isFalse);
      });
    });

    for (final initialBlocked in [true, false]) {
      test("harness gate blocks input and restores interaction (cold: $initialBlocked)", () async {
        PluginManagementLoadResult management({required bool blocked}) => managementFixture(
          pluginId: "plugin-1",
          setup: blocked ? PluginSetupState.authenticationRequired : PluginSetupState.ready,
          runtime: blocked ? PluginRuntimeState.blocked : PluginRuntimeState.dormant,
        );
        final snapshots = BehaviorSubject<PluginManagementLoadResult>.seeded(management(blocked: initialBlocked));
        addTearDown(snapshots.close);
        final service = MockPluginManagementService();
        when(() => service.snapshots).thenAnswer((_) => snapshots);
        when(service.refresh).thenAnswer((_) async {});
        stubSetupCheck(service: service, onCheck: () {});
        final cubit = buildCubit(pluginManagementService: service);
        addTearDown(cubit.close);
        await awaitState(
          cubit: cubit,
          predicate: (state) => state is SessionDetailLoaded && state.interaction.canInteract != initialBlocked,
          description: "initial harness state",
        );
        final before = cubit.state;
        if (initialBlocked) {
          // History comes from the bridge database, so a blocked harness still
          // shows the transcript; only interaction is refused.
          verify(
            () => mockSourceRepository.getMessages(
              computer: any(named: "computer"),
              sessionId: any(named: "sessionId"),
              limit: any(named: "limit"),
              before: any(named: "before"),
              storedOnly: any(named: "storedOnly"),
            ),
          ).called(greaterThanOrEqualTo(1));
        } else {
          when(
            () => mockSourceRepository.sendMessage(
              promptId: any(named: "promptId"),
              attachments: const [],
              sessionId: sessionId,
              text: any(named: "text"),
              agent: any(named: "agent"),
              model: any(named: "model"),
              variant: any(named: "variant"),
              fastMode: any(named: "fastMode"),
              command: null,
              commandSource: any(named: "commandSource"),
              computer: any(named: "computer"),
            ),
          ).thenAnswer((_) async => ApiResponse.error(ApiError.generic()));
          await cubit.sendMessage(
            text: "cancel locally",
            command: null,
            inputMode: ComposerInputMode.typed,
            attachments: const [],
          );
          expect(_failedOf(state: cubit.state as SessionDetailLoaded), isNotNull);
          final savedMetadata = await mockSessionRepository.getSession(sessionId: sessionId);
          final metadata = Completer<ApiResponse<Session>>();
          when(() => mockSessionRepository.getSession(sessionId: sessionId)).thenAnswer((_) => metadata.future);
          final reloading = cubit.reload();
          expect(cubit.state, isA<SessionDetailLoading>());
          snapshots.add(management(blocked: true));
          sessionEvents.add(const SesoriSessionStatus(sessionID: sessionId, status: SessionStatus.busy(since: null)));
          metadata.complete(savedMetadata);
          await reloading;
          when(() => mockSessionRepository.getSession(sessionId: sessionId)).thenAnswer((_) async => savedMetadata);
          await awaitState(
            cubit: cubit,
            predicate: (state) => state is SessionDetailLoaded && !state.interaction.canInteract,
            description: "live block",
          );
          expect((cubit.state as SessionDetailLoaded).messages, (before as SessionDetailLoaded).messages);
          // The buffered busy status still lands, but a harness that lost its
          // login runs no turn, so the session reads idle under the block.
          expect((cubit.state as SessionDetailLoaded).sessionStatus, const SessionStatus.idle());
          cubit.removeShownFailedSend();
          expect(_failedOf(state: cubit.state as SessionDetailLoaded), isNull);
          await cubit.cancelBridgeQueuedPrompt(promptId: "remote-prompt");
          verifyNever(
            () => mockSessionRepository.cancelQueuedPrompt(
              computer: any(named: "computer"),
              sessionId: sessionId,
              promptId: "remote-prompt",
            ),
          );
        }
        clearInteractions(mockSessionRepository);
        clearInteractions(mockPermissionRepository);
        clearInteractions(mockProductAnalyticsService);
        final blockedState = cubit.state;
        cubit.selectAgent("coder");
        expect(cubit.selectModel(providerID: "blocked-provider", modelID: "blocked-model", variant: null), isNull);
        cubit.stageCommand(testCommandInfo());
        cubit.clearStagedCommand();
        await cubit.loadOlderMessages();
        await cubit.sendMessage(
          text: "must not send",
          command: null,
          inputMode: ComposerInputMode.typed,
          attachments: const [],
        );
        expect(await cubit.abort(subAgents: SessionAbortSubAgentPolicy.stop), isA<SessionAbortFailed>());
        verifyNever(
          () => mockSessionRepository.abortSession(
            computer: any(named: "computer"),
            sessionId: sessionId,
            subAgents: SessionAbortSubAgentPolicy.stop,
          ),
        );
        expect(await cubit.replyToQuestion(requestId: "question", sessionId: sessionId, answers: const []), isFalse);
        expect(
          await cubit.replyToPermission(requestId: "permission", sessionId: sessionId, reply: PermissionReply.once),
          isFalse,
        );
        verifyNever(
          () => mockPermissionRepository.replyToPermission(
            computer: any(named: "computer"),
            requestId: any(named: "requestId"),
            sessionId: any(named: "sessionId"),
            reply: any(named: "reply"),
          ),
        );
        expect(await cubit.rejectQuestion("question"), isFalse);
        verifyNever(
          () => mockSessionRepository.rejectQuestion(
            computer: any(named: "computer"),
            requestId: any(named: "requestId"),
            sessionId: any(named: "sessionId"),
          ),
        );
        verifyNever(
          () => mockSessionRepository.sendMessage(
            promptId: any(named: "promptId"),
            attachments: any(named: "attachments"),
            sessionId: any(named: "sessionId"),
            text: any(named: "text"),
            agent: any(named: "agent"),
            model: any(named: "model"),
            variant: any(named: "variant"),
            fastMode: any(named: "fastMode"),
            command: any(named: "command"),
            commandSource: any(named: "commandSource"),
            computer: any(named: "computer"),
          ),
        );
        verifyNever(
          () => mockProductAnalyticsService.logEvent(
            event: any(named: "event"),
            occurredAtUtc: any(named: "occurredAtUtc"),
          ),
        );
        expect(cubit.state, same(blockedState));
        if (cubit.state case SessionDetailLoaded(:final queuedMessages)) expect(queuedMessages, isEmpty);
        if (!initialBlocked) {
          final saved = await mockSourceRepository.getMessages(
            computer: const OnlyComputer(bridgeId: "bridge-a"),
            sessionId: sessionId,
            limit: SessionDetailLoadService.initialPageSize,
            before: null,
            storedOnly: false,
          );
          when(
            () => mockSourceRepository.getMessages(
              computer: any(named: "computer"),
              sessionId: sessionId,
              limit: SessionDetailLoadService.initialPageSize,
              before: null,
              storedOnly: false,
            ),
          ).thenAnswer((_) async => ApiResponse.error(ApiError.generic()));
          snapshots.add(management(blocked: false));
          await awaitState(
            cubit: cubit,
            predicate: (state) =>
                state is SessionDetailLoaded &&
                state.interaction is SessionInteractionBlocked &&
                (state.interaction as SessionInteractionBlocked).reason ==
                    SessionInteractionBlockedReason.contentLoadFailed,
            description: "recovery refresh failure",
          );
          expect((cubit.state as SessionDetailLoaded).messages, (before as SessionDetailLoaded).messages);
          when(
            () => mockSourceRepository.getMessages(
              computer: any(named: "computer"),
              sessionId: sessionId,
              limit: SessionDetailLoadService.initialPageSize,
              before: null,
              storedOnly: false,
            ),
          ).thenAnswer((_) async => saved);
          await cubit.checkHarnessSetup();
        } else {
          snapshots.add(management(blocked: false));
        }
        await awaitState(
          cubit: cubit,
          predicate: (state) => state is SessionDetailLoaded && state.interaction.canInteract && !state.isRefreshing,
          description: "available without reopening",
        );
        expect((cubit.state as SessionDetailLoaded).interaction, isA<SessionInteractionAvailable>());
      });
    }

    test("recovered options replace the placeholder agent the blocked load showed", () async {
      // A blocked open with no options cache has no catalog to select from and
      // falls back to a placeholder name. Carrying that into the enabled
      // composer would arm the next prompt with an agent the plugin never
      // advertised.
      final snapshots = BehaviorSubject<PluginManagementLoadResult>.seeded(
        managementFixture(
          pluginId: "plugin-1",
          setup: PluginSetupState.authenticationRequired,
          runtime: PluginRuntimeState.blocked,
        ),
      );
      addTearDown(snapshots.close);
      final service = MockPluginManagementService();
      when(() => service.snapshots).thenAnswer((_) => snapshots);
      when(service.refresh).thenAnswer((_) async {});
      when(
        () => mockSessionRepository.loadSessionOptions(
          projectId: any(named: "projectId"),
          pluginId: any(named: "pluginId"),
          mode: SessionOptionsRequestMode.cacheOnly,
        ),
      ).thenAnswer((_) async => const SessionOptionsRepositoryCacheUnavailable());

      final cubit = buildCubit(pluginManagementService: service);
      addTearDown(cubit.close);
      await awaitState(
        cubit: cubit,
        predicate: (state) => state is SessionDetailLoaded && !state.interaction.canInteract,
        description: "blocked transcript",
      );
      expect((cubit.state as SessionDetailLoaded).availableAgents, isEmpty);

      snapshots.add(
        managementFixture(pluginId: "plugin-1", setup: PluginSetupState.ready, runtime: PluginRuntimeState.dormant),
      );
      await awaitState(
        cubit: cubit,
        predicate: (state) =>
            state is SessionDetailLoaded && state.interaction.canInteract && state.availableAgents.isNotEmpty,
        description: "recovered catalog",
      );
      final recovered = cubit.state as SessionDetailLoaded;
      expect(recovered.selectedAgent, testAgentInfo().name);
    });

    test("names the added account the session runs on as the harness snapshot lists it", () async {
      PluginManagementLoadResult management({required List<HarnessAccountSummary> accounts}) => managementFixture(
        pluginId: "plugin-1",
        setup: PluginSetupState.ready,
        runtime: PluginRuntimeState.dormant,
        accounts: accounts,
      );
      final snapshots = BehaviorSubject<PluginManagementLoadResult>.seeded(
        management(
          accounts: const [HarnessAccountSummary(id: "account-1", label: "Work", email: null)],
        ),
      );
      addTearDown(snapshots.close);
      final service = MockPluginManagementService();
      when(() => service.snapshots).thenAnswer((_) => snapshots);
      when(service.refresh).thenAnswer((_) async {});
      stubSessionRepositoryGetSession(
        repository: mockSessionRepository,
        sessionId: sessionId,
        session: testSession(id: sessionId).copyWith(accountId: "account-1"),
      );

      final cubit = buildCubit(pluginManagementService: service);
      addTearDown(cubit.close);
      await awaitState(
        cubit: cubit,
        predicate: (state) => state is SessionDetailLoaded && state.account?.label == "Work",
        description: "the account's label",
      );

      // A rename leaves the harness as usable as it was; only the label moves.
      snapshots.add(
        management(
          accounts: const [HarnessAccountSummary(id: "account-1", label: "Personal", email: null)],
        ),
      );
      await awaitState(
        cubit: cubit,
        predicate: (state) => state is SessionDetailLoaded && state.account?.label == "Personal",
        description: "the renamed account's label",
      );

      // A removed account leaves the session on the computer's own login.
      snapshots.add(management(accounts: const []));
      await awaitState(
        cubit: cubit,
        predicate: (state) => state is SessionDetailLoaded && state.account == null,
        description: "no account",
      );
    });

    test("Check setup completes only once the session it finds usable again can interact", () async {
      // Check setup shows that it is checking until this future completes, so it
      // must not complete while the notice still stands in the composer's place.
      final snapshots = BehaviorSubject<PluginManagementLoadResult>.seeded(
        managementFixture(
          pluginId: "plugin-1",
          setup: PluginSetupState.authenticationRequired,
          runtime: PluginRuntimeState.blocked,
        ),
      );
      addTearDown(snapshots.close);
      final service = MockPluginManagementService();
      when(() => service.snapshots).thenAnswer((_) => snapshots);
      // The page asks for a refresh as it opens, which reads the block the
      // bridge recorded; only the setup check after the login finds the
      // harness ready.
      var loggedIn = false;
      when(service.refresh).thenAnswer((_) async {});
      stubSetupCheck(
        service: service,
        onCheck: () {
          if (!loggedIn) return;
          snapshots.add(
            managementFixture(pluginId: "plugin-1", setup: PluginSetupState.ready, runtime: PluginRuntimeState.dormant),
          );
        },
      );

      final cubit = buildCubit(pluginManagementService: service);
      addTearDown(cubit.close);
      await awaitState(
        cubit: cubit,
        predicate: (state) => state is SessionDetailLoaded && !state.interaction.canInteract,
        description: "blocked transcript",
      );

      loggedIn = true;
      await cubit.checkHarnessSetup();

      // Check setup joined the refresh the snapshot started and queued another
      // behind it, which may already be running; the composer does not wait
      // for that one.
      expect(
        cubit.state,
        isA<SessionDetailLoaded>().having(
          (state) => state.interaction.canInteract,
          "interaction.canInteract",
          isTrue,
        ),
      );
    });

    group("Check setup on an unavailable harness", () {
      // A gateway that rejected the harness' credentials leaves setup
      // unavailable until it is inspected again; a status read alone keeps
      // reporting the block.
      PluginManagementLoadResult unavailable({required String hint}) => managementFixture(
        pluginId: "plugin-1",
        setup: PluginSetupState.unavailable,
        runtime: PluginRuntimeState.blocked,
        actionHint: hint,
      );
      const gatewayHint = "Check the gateway's credentials and configuration, then refresh setup.";

      Future<(SessionDetailCubit, MockPluginManagementService, BehaviorSubject<PluginManagementLoadResult>)>
      blockedSession() async {
        final snapshots = BehaviorSubject<PluginManagementLoadResult>.seeded(unavailable(hint: gatewayHint));
        addTearDown(snapshots.close);
        final service = MockPluginManagementService();
        when(() => service.snapshots).thenAnswer((_) => snapshots);
        when(service.refresh).thenAnswer((_) async {});
        final cubit = buildCubit(pluginManagementService: service);
        addTearDown(cubit.close);
        await awaitState(
          cubit: cubit,
          predicate: (state) => state is SessionDetailLoaded && !state.interaction.canInteract,
          description: "blocked transcript",
        );
        return (cubit, service, snapshots);
      }

      test("inspects the session's harness again and lets the session continue once it is ready", () async {
        final (cubit, service, snapshots) = await blockedSession();
        stubSetupCheck(
          service: service,
          onCheck: () => snapshots.add(
            managementFixture(pluginId: "plugin-1", setup: PluginSetupState.ready, runtime: PluginRuntimeState.dormant),
          ),
        );

        await cubit.checkHarnessSetup();

        verify(() => service.checkSetup(pluginId: "plugin-1")).called(1);
        expect(
          cubit.state,
          isA<SessionDetailLoaded>().having(
            (state) => state.interaction,
            "interaction",
            isA<SessionInteractionAvailable>(),
          ),
        );
      });

      test("shows the new hint when the harness is still blocked", () async {
        final (cubit, service, snapshots) = await blockedSession();
        const loginHint = "Log in from Sesori, or run `claude auth login` on this machine.";
        stubSetupCheck(
          service: service,
          onCheck: () => snapshots.add(unavailable(hint: loginHint)),
        );

        await cubit.checkHarnessSetup();

        expect(
          cubit.state,
          isA<SessionDetailLoaded>().having(
            (state) => state.interaction,
            "interaction",
            isA<SessionInteractionBlocked>()
                .having((blocked) => blocked.reason, "reason", SessionInteractionBlockedReason.unavailable)
                .having((blocked) => blocked.actionHint, "actionHint", loginHint),
          ),
        );
      });
    });

    // The bridge shuts the harness down on a gateway or login failure before
    // the turn reports idle, so only the block says the turn is over.
    test("a turn cut off by a harness block stops its Retrying row", () async {
      final snapshots = BehaviorSubject<PluginManagementLoadResult>.seeded(
        managementFixture(pluginId: "plugin-1", setup: PluginSetupState.ready, runtime: PluginRuntimeState.active),
      );
      addTearDown(snapshots.close);
      final service = MockPluginManagementService();
      when(() => service.snapshots).thenAnswer((_) => snapshots);
      when(service.refresh).thenAnswer((_) async {});
      final cubit = buildCubit(pluginManagementService: service);
      addTearDown(cubit.close);
      await _awaitLoaded(cubit);
      sessionEvents.add(
        const SesoriSessionStatus(
          sessionID: sessionId,
          status: SessionStatus.retry(attempt: 1, message: "authentication_failed", next: 0, since: null),
        ),
      );
      await awaitState(
        cubit: cubit,
        predicate: (state) => state is SessionDetailLoaded && state.sessionStatus is SessionStatusRetry,
        description: "retrying turn",
      );

      snapshots.add(
        managementFixture(
          pluginId: "plugin-1",
          setup: PluginSetupState.unavailable,
          runtime: PluginRuntimeState.stopping,
          actionHint: "Check the gateway's credentials and configuration, then refresh setup.",
        ),
      );
      await awaitState(
        cubit: cubit,
        predicate: (state) => state is SessionDetailLoaded && !state.interaction.canInteract,
        description: "blocked",
      );

      final state = cubit.state as SessionDetailLoaded;
      expect(state.sessionStatus, const SessionStatus.idle());
      expect(state.retryErrorMessage, isNull);

      // A retry the harness had in flight lands after the block.
      sessionEvents.add(
        const SesoriSessionStatus(
          sessionID: sessionId,
          status: SessionStatus.retry(attempt: 2, message: "authentication_failed", next: 0, since: null),
        ),
      );
      await pumpEventQueue();

      expect((cubit.state as SessionDetailLoaded).sessionStatus, const SessionStatus.idle());
    });

    test("Check setup joining a refresh in flight also waits for the one queued behind it", () async {
      final snapshots = BehaviorSubject<PluginManagementLoadResult>.seeded(
        managementFixture(
          pluginId: "plugin-1",
          setup: PluginSetupState.authenticationRequired,
          runtime: PluginRuntimeState.blocked,
        ),
      );
      addTearDown(snapshots.close);
      final service = MockPluginManagementService();
      when(() => service.snapshots).thenAnswer((_) => snapshots);
      when(service.refresh).thenAnswer((_) async {});
      stubSetupCheck(service: service, onCheck: () {});
      final cubit = buildCubit(pluginManagementService: service);
      addTearDown(cubit.close);
      await awaitState(
        cubit: cubit,
        predicate: (state) => state is SessionDetailLoaded && !state.interaction.canInteract,
        description: "blocked transcript",
      );
      final saved = await mockSourceRepository.getMessages(
        computer: const OnlyComputer(bridgeId: "bridge-a"),
        sessionId: sessionId,
        limit: SessionDetailLoadService.initialPageSize,
        before: null,
        storedOnly: false,
      );
      // The refresh the login starts fails when its answer comes; the one
      // queued behind it succeeds.
      final firstLoad = Completer<ApiResponse<MessageWithPartsResponse>>();
      var loads = 0;
      when(
        () => mockSourceRepository.getMessages(
          computer: any(named: "computer"),
          sessionId: sessionId,
          limit: SessionDetailLoadService.initialPageSize,
          before: null,
          storedOnly: false,
        ),
      ).thenAnswer((_) {
        loads++;
        return loads == 1 ? firstLoad.future : Future.value(saved);
      });

      snapshots.add(
        managementFixture(pluginId: "plugin-1", setup: PluginSetupState.ready, runtime: PluginRuntimeState.dormant),
      );
      await pumpEventQueue();
      expect(loads, 1);
      var rechecked = false;
      final recheck = cubit.checkHarnessSetup().then((_) => rechecked = true);
      await pumpEventQueue();
      expect(rechecked, isFalse);

      firstLoad.complete(ApiResponse.error(ApiError.generic()));
      await recheck;

      expect(loads, 2);
      expect(
        cubit.state,
        isA<SessionDetailLoaded>().having(
          (state) => state.interaction.canInteract,
          "interaction.canInteract",
          isTrue,
        ),
      );
    });

    for (final outcome in _ShellCheckSetup.values) {
      test("Check setup keeps the unavailable shell up until its reload answers (${outcome.name})", () async {
        // The notice stays where it is while Check setup reloads, rather than giving
        // way to the loading screen, and Check setup shows that it is checking until
        // the answer, whatever it is.
        final snapshots = BehaviorSubject<PluginManagementLoadResult>.seeded(
          managementFixture(
            pluginId: "plugin-1",
            setup: PluginSetupState.authenticationRequired,
            runtime: PluginRuntimeState.blocked,
          ),
        );
        addTearDown(snapshots.close);
        final service = MockPluginManagementService();
        when(() => service.snapshots).thenAnswer((_) => snapshots);
        var loggedIn = false;
        when(service.refresh).thenAnswer((_) async {});
        stubSetupCheck(
          service: service,
          onCheck: () {
            if (!loggedIn) return;
            snapshots.add(
              managementFixture(
                pluginId: "plugin-1",
                setup: PluginSetupState.ready,
                runtime: PluginRuntimeState.dormant,
              ),
            );
          },
        );
        const nothingStored = MessageWithPartsResponse(
          messages: [],
          nextCursor: null,
          userMessagesBefore: null,
          promptBefore: null,
          replayedPromptDefaults: null,
          awaitingHarnessSync: true,
          cannotContinueMessage: null,
        );
        // The first load finds nothing stored; the read Check setup starts answers
        // only when the test says so.
        final answer = Completer<ApiResponse<MessageWithPartsResponse>>();
        var reads = 0;
        when(
          () => mockSourceRepository.getMessages(
            computer: any(named: "computer"),
            sessionId: any(named: "sessionId"),
            limit: any(named: "limit"),
            before: any(named: "before"),
            storedOnly: any(named: "storedOnly"),
          ),
        ).thenAnswer((_) => ++reads == 1 ? Future.value(ApiResponse.success(nothingStored)) : answer.future);
        final cubit = buildCubit(pluginManagementService: service);
        addTearDown(cubit.close);
        await awaitState(
          cubit: cubit,
          predicate: (state) => state is SessionDetailHarnessUnavailable,
          description: "unavailable shell",
        );
        final states = <SessionDetailState>[];
        final subscription = cubit.stream.listen(states.add);
        addTearDown(subscription.cancel);

        loggedIn = outcome == _ShellCheckSetup.loads;
        var rechecked = false;
        final recheck = cubit.checkHarnessSetup().then((_) => rechecked = true);
        await pumpEventQueue();
        // One read, which the harness turning available joins.
        expect(reads, 2);
        expect(rechecked, isFalse);
        expect(cubit.state, isA<SessionDetailHarnessUnavailable>());

        if (outcome == _ShellCheckSetup.losesConnection) {
          const lost = ConnectionStatus.connectionLost(
            config: ServerConnectionConfig(relayUrl: "fake.example.com", authToken: null, bridgeId: null),
          );
          when(() => mockConnectionService.currentStatus).thenReturn(lost);
          connectionStatus.add(lost);
          await pumpEventQueue();
        }
        answer.complete(
          ApiResponse.success(switch (outcome) {
            _ShellCheckSetup.loads => MessageWithPartsResponse(
              messages: [testMessageWithParts()],
              nextCursor: null,
              userMessagesBefore: null,
              promptBefore: null,
              replayedPromptDefaults: null,
              cannotContinueMessage: null,
            ),
            _ShellCheckSetup.staysBlocked || _ShellCheckSetup.losesConnection => nothingStored,
          }),
        );
        await recheck;

        expect(states.whereType<SessionDetailLoading>(), isEmpty);
        expect(cubit.state, switch (outcome) {
          _ShellCheckSetup.loads => isA<SessionDetailLoaded>().having(
            (state) => state.interaction.canInteract,
            "interaction.canInteract",
            isTrue,
          ),
          _ShellCheckSetup.staysBlocked || _ShellCheckSetup.losesConnection => isA<SessionDetailHarnessUnavailable>(),
        });
      });
    }

    test("a Check setup whose metadata read fails drops the events buffered meanwhile", () async {
      // The failure replaces the shell, so what arrived during its reload is not
      // replayed onto the next successful load.
      final snapshots = BehaviorSubject<PluginManagementLoadResult>.seeded(
        managementFixture(
          pluginId: "plugin-1",
          setup: PluginSetupState.authenticationRequired,
          runtime: PluginRuntimeState.blocked,
        ),
      );
      addTearDown(snapshots.close);
      final service = MockPluginManagementService();
      when(() => service.snapshots).thenAnswer((_) => snapshots);
      when(service.refresh).thenAnswer((_) async {});
      stubSetupCheck(service: service, onCheck: () {});
      var reads = 0;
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
            messages: ++reads == 1 ? [] : [testMessageWithParts()],
            nextCursor: null,
            userMessagesBefore: null,
            promptBefore: null,
            replayedPromptDefaults: null,
            awaitingHarnessSync: reads == 1,
            cannotContinueMessage: null,
          ),
        ),
      );
      final cubit = buildCubit(pluginManagementService: service);
      addTearDown(cubit.close);
      await awaitState(
        cubit: cubit,
        predicate: (state) => state is SessionDetailHarnessUnavailable,
        description: "unavailable shell",
      );
      final saved = await mockSessionRepository.getSession(sessionId: sessionId);
      final metadata = Completer<ApiResponse<Session>>();
      when(() => mockSessionRepository.getSession(sessionId: sessionId)).thenAnswer((_) => metadata.future);

      final recheck = cubit.checkHarnessSetup();
      await pumpEventQueue();
      sessionEvents.add(const SesoriSessionStatus(sessionID: sessionId, status: SessionStatus.busy(since: null)));
      metadata.complete(ApiResponse.error(ApiError.generic()));
      await recheck;
      expect(cubit.state, isA<SessionDetailFailed>());

      when(() => mockSessionRepository.getSession(sessionId: sessionId)).thenAnswer((_) async => saved);
      await cubit.reload();
      expect(
        cubit.state,
        isA<SessionDetailLoaded>().having((state) => state.sessionStatus, "sessionStatus", const SessionStatus.idle()),
      );
    });

    test("a blocked session the bridge stored nothing for reports the block", () async {
      // The store-only read succeeds but has nothing to serve and says the
      // harness still owes it. An empty chat would claim the session has no
      // history; the truth is that reading it needs the harness enabled.
      final snapshots = BehaviorSubject<PluginManagementLoadResult>.seeded(
        managementFixture(
          pluginId: "plugin-1",
          setup: PluginSetupState.authenticationRequired,
          runtime: PluginRuntimeState.blocked,
        ),
      );
      addTearDown(snapshots.close);
      final service = MockPluginManagementService();
      when(() => service.snapshots).thenAnswer((_) => snapshots);
      when(service.refresh).thenAnswer((_) async {});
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
          const MessageWithPartsResponse(
            messages: <MessageWithParts>[],
            nextCursor: null,
            userMessagesBefore: null,
            promptBefore: null,
            replayedPromptDefaults: null,
            awaitingHarnessSync: true,
            cannotContinueMessage: null,
          ),
        ),
      );

      final cubit = buildCubit(pluginManagementService: service);
      addTearDown(cubit.close);
      await awaitState(
        cubit: cubit,
        predicate: (state) => state is SessionDetailHarnessUnavailable,
        description: "unavailable history",
      );
    });

    test("a blocked session serves the stored transcript the harness has not caught up with", () async {
      final snapshots = BehaviorSubject<PluginManagementLoadResult>.seeded(
        managementFixture(
          pluginId: "plugin-1",
          setup: PluginSetupState.authenticationRequired,
          runtime: PluginRuntimeState.blocked,
        ),
      );
      addTearDown(snapshots.close);
      final service = MockPluginManagementService();
      when(() => service.snapshots).thenAnswer((_) => snapshots);
      when(service.refresh).thenAnswer((_) async {});
      final stored = await mockSourceRepository.getMessages(
        computer: const OnlyComputer(bridgeId: "bridge-a"),
        sessionId: sessionId,
        limit: SessionDetailLoadService.initialPageSize,
        before: null,
        storedOnly: false,
      );
      when(
        () => mockSourceRepository.getMessages(
          computer: any(named: "computer"),
          sessionId: any(named: "sessionId"),
          limit: any(named: "limit"),
          before: any(named: "before"),
          storedOnly: true,
        ),
      ).thenAnswer(
        (_) async => switch (stored) {
          SuccessResponse(:final data) => ApiResponse.success(data.copyWith(awaitingHarnessSync: true)),
          ErrorResponse(:final error) => ApiResponse.error(error),
        },
      );

      final cubit = buildCubit(pluginManagementService: service);
      addTearDown(cubit.close);
      await awaitState(
        cubit: cubit,
        predicate: (state) => state is SessionDetailLoaded,
        description: "stored transcript",
      );
      final loaded = cubit.state as SessionDetailLoaded;
      expect(loaded.messages, isNotEmpty, reason: "a stale store still has history worth reading");
      expect(loaded.interaction, isA<SessionInteractionBlocked>());
    });

    test("a blocked session whose stored history cannot be served reports the block", () async {
      // Serving history can still need a harness-backed backfill when the bridge
      // has no complete snapshot, and that backfill is exactly what the block
      // prevents. The user must see the block, not a generic failure.
      final snapshots = BehaviorSubject<PluginManagementLoadResult>.seeded(
        managementFixture(
          pluginId: "plugin-1",
          setup: PluginSetupState.authenticationRequired,
          runtime: PluginRuntimeState.blocked,
        ),
      );
      addTearDown(snapshots.close);
      final service = MockPluginManagementService();
      when(() => service.snapshots).thenAnswer((_) => snapshots);
      when(service.refresh).thenAnswer((_) async {});
      when(
        () => mockSourceRepository.getMessages(
          computer: any(named: "computer"),
          sessionId: any(named: "sessionId"),
          limit: any(named: "limit"),
          before: any(named: "before"),
          storedOnly: any(named: "storedOnly"),
        ),
      ).thenAnswer((_) async => ApiResponse.error(ApiError.generic()));

      final cubit = buildCubit(pluginManagementService: service);
      addTearDown(cubit.close);
      await awaitState(
        cubit: cubit,
        predicate: (state) => state is SessionDetailHarnessUnavailable,
        description: "unavailable history",
      );
      final blocked = cubit.state as SessionDetailHarnessUnavailable;
      expect(blocked.interaction, isA<SessionInteractionBlocked>());
      expect(
        (blocked.interaction as SessionInteractionBlocked).reason,
        SessionInteractionBlockedReason.authenticationRequired,
      );

      // The shell still offers the session's actions, so a rename reaches it.
      sessionEvents.add(
        SesoriSessionUpdated(
          info: testSession(id: sessionId, title: "Renamed Session"),
        ),
      );
      await awaitState(
        cubit: cubit,
        predicate: (state) => state.hydratedSession?.title == "Renamed Session",
        description: "renamed unavailable session",
      );
      expect(cubit.state, isA<SessionDetailHarnessUnavailable>());
    });

    test("a block racing a reload keeps the rendered transcript instead of the unavailable shell", () async {
      final snapshots = BehaviorSubject<PluginManagementLoadResult>.seeded(
        managementFixture(pluginId: "plugin-1", setup: PluginSetupState.ready, runtime: PluginRuntimeState.dormant),
      );
      addTearDown(snapshots.close);
      final management = MockPluginManagementService();
      when(() => management.snapshots).thenAnswer((_) => snapshots);
      when(management.refresh).thenAnswer((_) async {});
      final cubit = buildCubit(pluginManagementService: management);
      addTearDown(cubit.close);
      await _awaitLoaded(cubit);
      final before = cubit.state as SessionDetailLoaded;

      // The block lands after metadata resolves, and the content request then
      // fails because serving it would need the backfill the block prevents.
      final metadata = Completer<ApiResponse<Session>>();
      final saved = await mockSessionRepository.getSession(sessionId: sessionId);
      when(() => mockSessionRepository.getSession(sessionId: sessionId)).thenAnswer((_) => metadata.future);
      when(
        () => mockSourceRepository.getMessages(
          computer: any(named: "computer"),
          sessionId: any(named: "sessionId"),
          limit: any(named: "limit"),
          before: any(named: "before"),
          storedOnly: any(named: "storedOnly"),
        ),
      ).thenAnswer((_) async => ApiResponse.error(ApiError.generic()));
      final reloading = cubit.reload();
      snapshots.add(
        managementFixture(
          pluginId: "plugin-1",
          setup: PluginSetupState.authenticationRequired,
          runtime: PluginRuntimeState.blocked,
        ),
      );
      metadata.complete(saved);
      await reloading;

      final after = cubit.state;
      expect(after, isA<SessionDetailLoaded>());
      expect((after as SessionDetailLoaded).messages, before.messages);
      expect(after.interaction.canInteract, isFalse);
    });

    test("reconnect keeps a loaded chat interactive until a confirmed harness block", () async {
      final connected = mockConnectionService.currentStatus;
      final snapshots = BehaviorSubject<PluginManagementLoadResult>.seeded(
        managementFixture(setup: PluginSetupState.ready, runtime: PluginRuntimeState.active, pluginId: "plugin-1"),
      );
      addTearDown(snapshots.close);
      final managementService = MockPluginManagementService();
      when(() => managementService.snapshots).thenAnswer((_) => snapshots);
      when(managementService.refresh).thenAnswer((_) async {});
      final cubit = buildCubit(pluginManagementService: managementService);
      addTearDown(cubit.close);
      await _awaitLoaded(cubit);
      final states = <SessionDetailState>[];
      final subscription = cubit.stream.listen(states.add);
      addTearDown(subscription.cancel);

      for (final status in [
        const ConnectionStatus.connectionLost(
          config: ServerConnectionConfig(relayUrl: "fake.example.com", authToken: null, bridgeId: null),
        ),
        const ConnectionStatus.reconnecting(
          config: ServerConnectionConfig(relayUrl: "fake.example.com", authToken: null, bridgeId: null),
        ),
        connected,
      ]) {
        when(() => mockConnectionService.currentStatus).thenReturn(status);
        connectionStatus.add(status);
        snapshots.add(const PluginManagementLoadResult.loading());
        await Future<void>.delayed(Duration.zero);
        await _awaitNotRefreshing(cubit);
        expect((cubit.state as SessionDetailLoaded).interaction.canInteract, isTrue);
      }
      expect(states, isNotEmpty);
      expect(
        states,
        everyElement(
          isA<SessionDetailLoaded>().having((state) => state.interaction.canInteract, "interactive", isTrue),
        ),
      );

      snapshots.add(
        managementFixture(setup: PluginSetupState.ready, runtime: PluginRuntimeState.disabled, pluginId: "plugin-1"),
      );
      await awaitState(
        cubit: cubit,
        predicate: (state) => state is SessionDetailLoaded && !state.interaction.canInteract,
        description: "confirmed disable after reconnect",
      );
      expect(
        (cubit.state as SessionDetailLoaded).interaction,
        isA<SessionInteractionBlocked>().having(
          (state) => state.reason,
          "reason",
          SessionInteractionBlockedReason.disabled,
        ),
      );
    });

    test("a relay reconnect refreshes the transcript once; the initial connect does not", () async {
      // The bridge drops SSE events it handed to a dying socket, so only this
      // refresh brings back the replies and tool states missed during the drop.
      final connected = mockConnectionService.currentStatus;
      Future<ApiResponse<MessageWithPartsResponse>> fetchTranscript() => mockSourceRepository.getMessages(
        computer: any(named: "computer"),
        sessionId: sessionId,
        limit: any(named: "limit"),
        before: any(named: "before"),
        storedOnly: any(named: "storedOnly"),
      );
      // The real status stream replays the current status to a new listener.
      connectionStatus.add(connected);
      final cubit = buildCubit();
      addTearDown(cubit.close);
      await _awaitLoaded(cubit);
      await _awaitNotRefreshing(cubit);
      verify(fetchTranscript).called(1);

      const reconnecting = ConnectionStatus.reconnecting(
        config: ServerConnectionConfig(relayUrl: "fake.example.com", authToken: null, bridgeId: null),
      );
      when(() => mockConnectionService.currentStatus).thenReturn(reconnecting);
      connectionStatus.add(reconnecting);
      await Future<void>.delayed(Duration.zero);
      when(() => mockConnectionService.currentStatus).thenReturn(connected);
      connectionStatus.add(connected);
      await untilCalled(fetchTranscript);
      await _awaitNotRefreshing(cubit);
      for (var turn = 0; turn < 5; turn++) {
        await Future<void>.delayed(Duration.zero);
      }

      verify(fetchTranscript).called(1);
      expect(cubit.state, isA<SessionDetailLoaded>().having((state) => state.messages, "messages", hasLength(1)));
    });

    test("metadata refresh failure preserves the loaded transcript and buffered events", () async {
      final cubit = buildCubit();
      addTearDown(cubit.close);
      await _awaitLoaded(cubit);
      final before = cubit.state as SessionDetailLoaded;
      final metadata = Completer<ApiResponse<Session>>();
      when(() => mockSessionRepository.getSession(sessionId: sessionId)).thenAnswer((_) => metadata.future);
      final reloading = cubit.reload();
      expect(cubit.state, isA<SessionDetailLoading>());
      sessionEvents.add(const SesoriSessionStatus(sessionID: sessionId, status: SessionStatus.busy(since: null)));
      metadata.complete(ApiResponse.error(ApiError.generic()));
      await reloading;
      final after = cubit.state as SessionDetailLoaded;
      expect(after.messages, before.messages);
      expect(after.interaction.canInteract, isTrue);
      expect(after.sessionStatus, const SessionStatus.busy(since: null));
    });

    blocTest<SessionDetailCubit, SessionDetailState>(
      "initial load success emits SessionDetailLoaded",
      build: buildCubit,
      expect: () => [
        isA<SessionDetailLoaded>(),
      ],
      verify: (_) {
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
        verify(() => mockSessionApi.listCommands(projectId: "project-1", pluginId: "plugin-1")).called(1);
        verify(() => mockSessionRepository.getSession(sessionId: sessionId)).called(1);
        verify(() => mockConnectionService.sessionEvents(sessionId)).called(1);
        verify(() => mockConnectionService.events).called(1);
      },
    );

    test("does not declare a covered route when its initial load completes", () async {
      final sessionViewingService = stubbedSessionViewingService();
      final cubit = buildCubit(sessionViewingService: sessionViewingService);
      cubit.setRouteVisible(isVisible: false);

      await _awaitLoaded(cubit);
      verifyNever(() => sessionViewingService.setViewingSession(any()));

      cubit.setRouteVisible(isVisible: true);
      verify(() => sessionViewingService.setViewingSession(sessionId)).called(1);
      await cubit.close();
    });

    blocTest<SessionDetailCubit, SessionDetailState>(
      "initial load failure emits SessionDetailFailed",
      build: () {
        when(
          () => mockSourceRepository.getMessages(
            computer: any(named: "computer"),
            sessionId: sessionId,
            limit: any(named: "limit"),
            before: any(named: "before"),
            storedOnly: any(named: "storedOnly"),
          ),
        ).thenAnswer((_) async => ApiResponse.error(ApiError.generic()));

        return buildCubit();
      },
      expect: () => [
        isA<SessionDetailFailed>(),
      ],
    );

    blocTest<SessionDetailCubit, SessionDetailState>(
      "reload re-fetches all initial data",
      build: buildCubit,
      act: (cubit) async {
        await _awaitLoaded(cubit);
        await cubit.reload();
      },
      expect: () => [
        isA<SessionDetailLoaded>(),
        isA<SessionDetailLoading>(),
        isA<SessionDetailLoaded>(),
      ],
      verify: (_) {
        verify(
          () => mockSourceRepository.getMessages(
            computer: any(named: "computer"),
            sessionId: sessionId,
            limit: any(named: "limit"),
            before: any(named: "before"),
            storedOnly: any(named: "storedOnly"),
          ),
        ).called(2);
        verify(() => mockSourceRepository.getPendingQuestions(sessionId: sessionId)).called(2);
        verify(
          () => mockSourceRepository.getChildren(
            computer: any(named: "computer"),
            sessionId: sessionId,
          ),
        ).called(2);
        verify(() => mockSourceRepository.getSessionStatuses(computer: const ConnectedComputer())).called(2);
        verify(
          () => mockSessionApi.listAgents(
            projectId: any(named: "projectId"),
            pluginId: "plugin-1",
          ),
        ).called(2);
        verify(
          () => mockSessionApi.listProviders(
            projectId: any(named: "projectId"),
            pluginId: "plugin-1",
          ),
        ).called(2);
        verify(() => mockSessionApi.listCommands(projectId: "project-1", pluginId: "plugin-1")).called(2);
        verify(() => mockSessionRepository.getSession(sessionId: sessionId)).called(2);
        verify(mockPluginRepository.listPlugins).called(2);
      },
    );

    blocTest<SessionDetailCubit, SessionDetailState>(
      "sendMessage when connected delegates to service with trimmed text",
      build: buildCubit,
      act: (cubit) async {
        await _awaitLoaded(cubit);
        await cubit.sendMessage(
          attachments: const [],
          text: "  hi  ",
          command: null,
          inputMode: ComposerInputMode.typed,
        );
      },
      expect: () => [
        isA<SessionDetailLoaded>(),
        _queuedSubmission("hi"),
        _sendingSubmission("hi"),
        _noPendingSubmission,
      ],
      verify: (_) {
        verify(
          () => mockSourceRepository.sendMessage(
            promptId: "prompt-1",
            attachments: const [],
            sessionId: sessionId,
            text: "hi",
            agent: "coder",
            model: const PromptModel(providerID: "anthropic", modelID: "claude-3-5-sonnet"),
            variant: const SessionVariant(id: "xhigh"),
            fastMode: false,
            command: null,
            commandSource: null,
            computer: any(named: "computer"),
          ),
        ).called(1);
        verify(
          () => mockProductAnalyticsService.logEvent(
            event: const ProductAnalyticsEvent.sessionMessageSent(
              submission: AnalyticsSubmission.text(inputMode: AnalyticsInputMode.typed),
              harness: AnalyticsHarness.other,
            ),
            occurredAtUtc: any(named: "occurredAtUtc"),
          ),
        ).called(1);
        // An accepted prompt earns no rating point; only its finished turn does.
        expect(feedbackPromptService.failedSessions, isEmpty);
      },
    );

    blocTest<SessionDetailCubit, SessionDetailState>(
      "sendMessage marks dictated text for the agent and the bubble",
      build: buildCubit,
      act: (cubit) async {
        await _awaitLoaded(cubit);
        await cubit.sendMessage(
          attachments: const [],
          text: "hi",
          command: null,
          inputMode: ComposerInputMode.voiceAssisted,
        );
      },
      expect: () => [
        isA<SessionDetailLoaded>(),
        _queuedSubmission(wrapDictatedText(text: "hi")),
        _sendingSubmission(wrapDictatedText(text: "hi")),
        _noPendingSubmission,
      ],
      verify: (_) {
        verify(
          () => mockSourceRepository.sendMessage(
            promptId: "prompt-1",
            attachments: const [],
            sessionId: sessionId,
            text: wrapDictatedText(text: "hi"),
            agent: "coder",
            model: const PromptModel(providerID: "anthropic", modelID: "claude-3-5-sonnet"),
            variant: const SessionVariant(id: "xhigh"),
            fastMode: false,
            command: null,
            commandSource: null,
            computer: any(named: "computer"),
          ),
        ).called(1);
      },
    );

    blocTest<SessionDetailCubit, SessionDetailState>(
      "sendMessage forwards attachments when the plugin declares support",
      build: () {
        _stubPromptAttachmentCapability(
          repository: mockPluginRepository,
          pluginId: "codex",
          supportsPromptAttachments: true,
          supportsFileUploads: false,
        );
        stubSessionRepositoryGetSession(
          repository: mockSessionRepository,
          sessionId: sessionId,
          session: testSession(id: sessionId, pluginId: "codex"),
        );
        return buildCubit();
      },
      act: (cubit) async {
        await _awaitLoaded(cubit);
        await cubit.sendMessage(
          text: "look at this",
          command: null,
          inputMode: ComposerInputMode.typed,
          attachments: [
            ComposerImageAttachment(
              mime: "image/png",
              bytes: Uint8List(4),
              filename: "shot.png",
            ),
          ],
        );
      },
      expect: () => [
        isA<SessionDetailLoaded>(),
        _queuedSubmission("look at this"),
        _sendingSubmission("look at this"),
        _noPendingSubmission,
      ],
      verify: (_) {
        verify(
          () => mockSourceRepository.sendMessage(
            promptId: any(named: "promptId"),
            sessionId: sessionId,
            text: "look at this",
            attachments: any(named: "attachments", that: hasLength(1)),
            agent: any(named: "agent"),
            model: any(named: "model"),
            variant: any(named: "variant"),
            fastMode: any(named: "fastMode"),
            command: null,
            commandSource: any(named: "commandSource"),
            computer: any(named: "computer"),
          ),
        ).called(1);
        // An inline image is not a saved file.
        verifyNever(
          () => mockProductAnalyticsService.logEvent(
            event: any(named: "event", that: isA<PromptFilesSentEvent>()),
            occurredAtUtc: any(named: "occurredAtUtc"),
          ),
        );
      },
    );

    blocTest<SessionDetailCubit, SessionDetailState>(
      "sendMessage refuses attachments when the plugin declares no support",
      build: () {
        _stubPromptAttachmentCapability(
          repository: mockPluginRepository,
          pluginId: "opencode",
          supportsPromptAttachments: false,
          supportsFileUploads: false,
        );
        stubSessionRepositoryGetSession(
          repository: mockSessionRepository,
          sessionId: sessionId,
          session: testSession(id: sessionId, pluginId: "opencode"),
        );
        return buildCubit();
      },
      act: (cubit) async {
        await _awaitLoaded(cubit);
        await cubit.sendMessage(
          text: "look at this",
          command: null,
          inputMode: ComposerInputMode.typed,
          attachments: [
            ComposerImageAttachment(
              mime: "image/png",
              bytes: Uint8List(4),
              filename: "shot.png",
            ),
          ],
        );
      },
      // Refused outright rather than sent with the images stripped: nothing
      // reaches the service and nothing is queued.
      expect: () => [
        isA<SessionDetailLoaded>().having((state) => state.queuedMessages, "queuedMessages", isEmpty),
      ],
      verify: (_) {
        verifyNever(
          () => mockSourceRepository.sendMessage(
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
        );
      },
    );

    for (final supportsFileUploads in [true, false]) {
      blocTest<SessionDetailCubit, SessionDetailState>(
        "sendMessage ${supportsFileUploads ? "forwards" : "refuses"} a file for a harness without images "
        "when the bridge ${supportsFileUploads ? "saves" : "doesn't save"} uploads",
        build: () {
          _stubPromptAttachmentCapability(
            repository: mockPluginRepository,
            pluginId: "grok",
            supportsPromptAttachments: false,
            supportsFileUploads: supportsFileUploads,
          );
          stubSessionRepositoryGetSession(
            repository: mockSessionRepository,
            sessionId: sessionId,
            session: testSession(id: sessionId, pluginId: "grok"),
          );
          return buildCubit();
        },
        act: (cubit) async {
          await _awaitLoaded(cubit);
          await cubit.sendMessage(
            text: "read this",
            command: null,
            inputMode: ComposerInputMode.typed,
            attachments: [
              ComposerFileAttachment(
                source: ComposerAttachmentSource.picker,
                bytes: Uint8List(4),
                filename: "report.pdf",
              ),
            ],
          );
        },
        verify: (_) {
          if (supportsFileUploads) {
            verify(
              () => mockSourceRepository.sendMessage(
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
            ).called(1);
            verifyInOrder([
              () => mockProductAnalyticsService.logEvent(
                event: const ProductAnalyticsEvent.sessionMessageSent(
                  submission: AnalyticsSubmission.text(inputMode: AnalyticsInputMode.typed),
                  harness: AnalyticsHarness.grokBuild,
                ),
                occurredAtUtc: any(named: "occurredAtUtc"),
              ),
              () => mockProductAnalyticsService.logEvent(
                event: const ProductAnalyticsEvent.promptFilesSent(
                  fileCount: AnalyticsFileCountBucket.one,
                  source: AnalyticsFileSource.picker,
                ),
                occurredAtUtc: any(named: "occurredAtUtc"),
              ),
            ]);
          } else {
            verifyNever(
              () => mockSourceRepository.sendMessage(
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
            );
          }
        },
      );
    }

    blocTest<SessionDetailCubit, SessionDetailState>(
      "sendMessage refuses a command carrying attachments instead of dropping them",
      build: buildCubit,
      act: (cubit) async {
        await _awaitLoaded(cubit);
        await cubit.sendMessage(
          text: "look at this",
          command: testCommandInfo(name: "review"),
          inputMode: ComposerInputMode.typed,
          attachments: [
            ComposerImageAttachment(
              mime: "image/png",
              bytes: Uint8List(4),
              filename: "shot.png",
            ),
          ],
        );
      },
      // The bridge's command paths carry only text, so the send is refused
      // outright rather than reaching the service with the images stripped.
      // Only the load state is emitted; nothing is sent and nothing is queued.
      expect: () => [
        isA<SessionDetailLoaded>().having((state) => state.queuedMessages, "queuedMessages", isEmpty),
      ],
      verify: (_) {
        verifyNever(
          () => mockSourceRepository.sendMessage(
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
        );
      },
    );

    for (final namesCommandInvocations in [true, false]) {
      test("a sent command's turn shape follows namesCommandInvocations=$namesCommandInvocations", () async {
        _stubPromptAttachmentCapability(
          repository: mockPluginRepository,
          pluginId: "plugin-1",
          supportsPromptAttachments: false,
          supportsFileUploads: false,
          namesCommandInvocations: namesCommandInvocations,
        );
        final cubit = buildCubit();
        addTearDown(cubit.close);
        await _awaitLoaded(cubit);
        final shapes = <InvocationPromptTurnShape>[];
        final subscription = cubit.stream.listen(
          (state) => shapes.addAll(state.promptTurnShapes.prompts.values),
        );
        addTearDown(subscription.cancel);

        await cubit.sendMessage(
          attachments: const [],
          text: " lib/main.dart ",
          command: testCommandInfo(name: "review"),
          inputMode: ComposerInputMode.typed,
        );

        // Only invocations are listed; a turn missing from the map is a bubble.
        expect(
          shapes.toSet(),
          namesCommandInvocations
              ? {
                  const PromptTurnShape.invocation(
                    name: "review",
                    source: CommandSource.command,
                    arguments: "lib/main.dart",
                  ),
                }
              : isEmpty,
        );
      });
    }

    blocTest<SessionDetailCubit, SessionDetailState>(
      "sendMessage with command when connected delegates to service",
      build: buildCubit,
      act: (cubit) async {
        await _awaitLoaded(cubit);
        await cubit.sendMessage(
          attachments: const [],
          text: "lib/main.dart",
          command: testCommandInfo(name: "review"),
          inputMode: ComposerInputMode.voiceAssisted,
        );
      },
      expect: () => [
        isA<SessionDetailLoaded>(),
        _queuedSubmission("/review lib/main.dart"),
        _sendingSubmission("/review lib/main.dart"),
        _noPendingSubmission,
      ],
      verify: (_) {
        verify(
          () => mockSourceRepository.sendMessage(
            promptId: "prompt-1",
            attachments: const [],
            sessionId: sessionId,
            text: "lib/main.dart",
            agent: "coder",
            model: const PromptModel(providerID: "anthropic", modelID: "claude-3-5-sonnet"),
            variant: const SessionVariant(id: "xhigh"),
            fastMode: false,
            command: "review",
            commandSource: CommandSource.command,
            computer: any(named: "computer"),
          ),
        ).called(1);
        verify(
          () => mockProductAnalyticsService.logEvent(
            event: const ProductAnalyticsEvent.sessionMessageSent(
              submission: AnalyticsSubmission.command(),
              harness: AnalyticsHarness.other,
            ),
            occurredAtUtc: any(named: "occurredAtUtc"),
          ),
        ).called(1);
      },
    );

    test("voice completion reports a content-free outcome", () async {
      final cubit = buildCubit();
      addTearDown(cubit.close);

      cubit.reportVoiceTranscriptionCompleted(
        finish: AnalyticsVoiceFinish.sent,
        mode: AnalyticsVoiceMode.afterRecording,
      );

      verify(
        () => mockProductAnalyticsService.logEvent(
          event: const ProductAnalyticsEvent.voiceTranscriptionCompleted(
            finish: AnalyticsVoiceFinish.sent,
            mode: AnalyticsVoiceMode.afterRecording,
          ),
          occurredAtUtc: any(named: "occurredAtUtc"),
        ),
      ).called(1);
    });

    blocTest<SessionDetailCubit, SessionDetailState>(
      "sendMessage sends immediately when session is busy but connected",
      build: buildCubit,
      act: (cubit) async {
        await _awaitLoaded(cubit);

        // Session becomes busy.
        sessionEvents.add(
          const SesoriSessionStatus(sessionID: sessionId, status: SessionStatus.busy(since: null)),
        );
        await awaitState(
          cubit: cubit,
          predicate: (state) =>
              state is SessionDetailLoaded && state.sessionStatus == const SessionStatus.busy(since: null),
          description: "busy session",
        );

        // Send message while busy — should send immediately (not queue).
        await cubit.sendMessage(
          attachments: const [],
          text: "hello",
          command: null,
          inputMode: ComposerInputMode.typed,
        );
      },
      expect: () => [
        isA<SessionDetailLoaded>(),
        // Session busy.
        isA<SessionDetailLoaded>().having(
          (state) => state.sessionStatus,
          "sessionStatus",
          const SessionStatus.busy(since: null),
        ),
        _queuedSubmission("hello"),
        _sendingSubmission("hello"),
        _noPendingSubmission,
      ],
      verify: (_) {
        verify(
          () => mockSourceRepository.sendMessage(
            promptId: "prompt-1",
            attachments: const [],
            sessionId: sessionId,
            text: "hello",
            agent: "coder",
            model: const PromptModel(providerID: "anthropic", modelID: "claude-3-5-sonnet"),
            variant: const SessionVariant(id: "xhigh"),
            fastMode: false,
            command: null,
            commandSource: null,
            computer: any(named: "computer"),
          ),
        ).called(1);
      },
    );

    blocTest<SessionDetailCubit, SessionDetailState>(
      "selectAgent applies an agent's declared model when the catalog offers it",
      build: () {
        when(
          () => mockSessionApi.listAgents(
            projectId: any(named: "projectId"),
            pluginId: any(named: "pluginId"),
          ),
        ).thenAnswer(
          (_) async => ApiResponse.success(
            Agents(
              agents: [
                testAgentInfo(),
                testAgentInfo().copyWith(
                  name: "reviewer",
                  description: "Reviews code",
                  model: const AgentModel(
                    providerID: "anthropic",
                    modelID: "claude-3-5-sonnet",
                    variant: null,
                  ),
                ),
              ],
            ),
          ),
        );
        return buildCubit();
      },
      act: (cubit) async {
        await _awaitLoaded(cubit);
        cubit.selectAgent("reviewer");
      },
      expect: () => [
        isA<SessionDetailLoaded>(),
        isA<SessionDetailLoaded>()
            .having(
              (state) => state.selectedAgent,
              "selectedAgent",
              "reviewer",
            )
            .having(
              (state) => state.selectedAgentModel,
              "selectedAgentModel",
              // The declared model carries no variant, so the catalog's own
              // first variant is resolved onto it.
              const AgentModel(
                providerID: "anthropic",
                modelID: "claude-3-5-sonnet",
                variant: "xhigh",
              ),
            ),
      ],
    );

    blocTest<SessionDetailCubit, SessionDetailState>(
      "selectAgent keeps the current model when the agent declares one the catalog omits",
      build: () {
        when(
          () => mockSessionApi.listAgents(
            projectId: any(named: "projectId"),
            pluginId: any(named: "pluginId"),
          ),
        ).thenAnswer(
          (_) async => ApiResponse.success(
            Agents(
              agents: [
                testAgentInfo(),
                testAgentInfo().copyWith(
                  name: "reviewer",
                  description: "Reviews code",
                  model: const AgentModel(providerID: "openai", modelID: "gpt-4.1", variant: null),
                ),
              ],
            ),
          ),
        );
        return buildCubit();
      },
      act: (cubit) async {
        await _awaitLoaded(cubit);
        cubit.selectAgent("reviewer");
      },
      expect: () => [
        isA<SessionDetailLoaded>(),
        isA<SessionDetailLoaded>()
            .having((state) => state.selectedAgent, "selectedAgent", "reviewer")
            // An agent may name a model from a provider this catalog does not
            // carry. Selecting it would put an unusable model in the composer,
            // so the one already on screen stays.
            .having(
              (state) => state.selectedAgentModel,
              "selectedAgentModel",
              const AgentModel(providerID: "anthropic", modelID: "claude-3-5-sonnet", variant: "xhigh"),
            ),
      ],
    );

    blocTest<SessionDetailCubit, SessionDetailState>(
      "selectModel updates selected provider and model",
      build: buildCubit,
      act: (cubit) async {
        await _awaitLoaded(cubit);
        cubit.selectModel(providerID: "openai", modelID: "gpt-4.1", variant: null);
      },
      expect: () => [
        isA<SessionDetailLoaded>(),
        isA<SessionDetailLoaded>().having(
          (state) => state.selectedAgentModel,
          "selectedAgentModel",
          const AgentModel(providerID: "openai", modelID: "gpt-4.1", variant: null),
        ),
      ],
    );

    blocTest<SessionDetailCubit, SessionDetailState>(
      "selectModel switches the current model to another level",
      build: () {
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
                  id: "openai",
                  name: "OpenAI",
                  defaultModelID: "gpt-4",
                  models: {
                    "gpt-4": ProviderModel(
                      fastMode: null,
                      id: "gpt-4",
                      providerID: "openai",
                      name: "GPT-4",
                      variants: ["fast", "slow"],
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
        return buildCubit();
      },
      act: (cubit) async {
        await _awaitLoaded(cubit);
        cubit.selectModel(
          providerID: "openai",
          modelID: "gpt-4",
          variant: const SessionVariant(id: "slow"),
        );
      },
      expect: () => [
        isA<SessionDetailLoaded>().having(
          (state) => state.selectedAgentModel?.variant,
          "initial variant",
          "fast",
        ),
        isA<SessionDetailLoaded>().having(
          (state) => state.selectedAgentModel?.variant,
          "variant",
          "slow",
        ),
      ],
    );

    blocTest<SessionDetailCubit, SessionDetailState>(
      "selectModel switches model and variant in one emit, keeping the previous variant when the picked one is not offered",
      build: () {
        ProviderModel model({required String id, required List<String> variants}) => ProviderModel(
          fastMode: null,
          id: id,
          providerID: "openai",
          name: id,
          variants: variants,
          defaultVariant: null,
          family: null,
          releaseDate: null,
        );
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
                ProviderInfo(
                  id: "openai",
                  name: "OpenAI",
                  defaultModelID: "gpt-4",
                  models: {
                    "gpt-4": model(id: "gpt-4", variants: ["high", "medium", "low"]),
                    "gpt-5": model(id: "gpt-5", variants: ["low", "medium", "high"]),
                  },
                ),
              ],
            ),
          ),
        );
        return buildCubit();
      },
      act: (cubit) async {
        await _awaitLoaded(cubit);
        cubit.selectModel(
          providerID: "openai",
          modelID: "gpt-5",
          variant: const SessionVariant(id: "low"),
        );
        // gpt-4 offers no xhigh, so it keeps gpt-5's low rather than its own default.
        cubit.selectModel(
          providerID: "openai",
          modelID: "gpt-4",
          variant: const SessionVariant(id: "xhigh"),
        );
      },
      expect: () => [
        isA<SessionDetailLoaded>().having(
          (state) => state.selectedAgentModel,
          "initial model",
          const AgentModel(providerID: "openai", modelID: "gpt-4", variant: "high"),
        ),
        isA<SessionDetailLoaded>().having(
          (state) => state.selectedAgentModel,
          "picked model and variant",
          const AgentModel(providerID: "openai", modelID: "gpt-5", variant: "low"),
        ),
        isA<SessionDetailLoaded>().having(
          (state) => state.selectedAgentModel,
          "previous variant kept",
          const AgentModel(providerID: "openai", modelID: "gpt-4", variant: "low"),
        ),
      ],
    );

    blocTest<SessionDetailCubit, SessionDetailState>(
      "selectModel falls back to an agent's declared variant when the previous one is not offered",
      build: () {
        ProviderModel model({required String id, required List<String> variants}) => ProviderModel(
          fastMode: null,
          id: id,
          providerID: "openai",
          name: id,
          variants: variants,
          defaultVariant: null,
          family: null,
          releaseDate: null,
        );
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
                ProviderInfo(
                  id: "openai",
                  name: "OpenAI",
                  defaultModelID: "gpt-4",
                  models: {
                    "gpt-4": model(id: "gpt-4", variants: ["high", "medium", "low"]),
                    "gpt-5": model(id: "gpt-5", variants: ["low", "medium"]),
                  },
                ),
              ],
            ),
          ),
        );
        when(
          () => mockSessionApi.listAgents(
            projectId: any(named: "projectId"),
            pluginId: any(named: "pluginId"),
          ),
        ).thenAnswer(
          (_) async => ApiResponse.success(
            Agents(
              agents: [
                testAgentInfo(),
                testAgentInfo().copyWith(
                  name: "reviewer",
                  description: "Reviews code",
                  model: const AgentModel(providerID: "openai", modelID: "gpt-5", variant: "medium"),
                ),
              ],
            ),
          ),
        );
        return buildCubit();
      },
      act: (cubit) async {
        await _awaitLoaded(cubit);
        // gpt-5 offers no high, so the reviewer agent's declared medium wins
        // over gpt-5's own default (low). The cubit returns what it applied.
        expect(
          cubit.selectModel(providerID: "openai", modelID: "gpt-5", variant: null),
          const AgentModel(providerID: "openai", modelID: "gpt-5", variant: "medium"),
        );
      },
      expect: () => [
        isA<SessionDetailLoaded>().having(
          (state) => state.selectedAgentModel,
          "initial model",
          const AgentModel(providerID: "openai", modelID: "gpt-4", variant: "high"),
        ),
        isA<SessionDetailLoaded>().having(
          (state) => state.selectedAgentModel,
          "agent's declared variant kept",
          const AgentModel(providerID: "openai", modelID: "gpt-5", variant: "medium"),
        ),
      ],
    );

    blocTest<SessionDetailCubit, SessionDetailState>(
      "abort delegates to service.abortSession",
      build: buildCubit,
      act: (cubit) async {
        await _awaitLoaded(cubit);
        await cubit.abort(subAgents: SessionAbortSubAgentPolicy.stop);
      },
      expect: () => [
        isA<SessionDetailLoaded>(),
      ],
      verify: (_) {
        verify(
          () => mockSourceRepository.abortSession(
            computer: any(named: "computer"),
            sessionId: sessionId,
            subAgents: any(named: "subAgents"),
          ),
        ).called(1);
      },
    );

    test("abort refuses every scope after archiving while stop confirmation is pending", () async {
      const rejection = SessionAbortRejection(runningSubAgentCount: 2, mainAgentRunning: true);
      when(
        () => mockSessionRepository.abortSession(
          computer: any(named: "computer"),
          sessionId: sessionId,
          subAgents: SessionAbortSubAgentPolicy.confirm,
        ),
      ).thenThrow(SessionAbortRejectedException(rejection: rejection, innerError: StateError("409")));
      final cubit = buildCubit();
      addTearDown(cubit.close);
      await _awaitLoaded(cubit);

      expect(await cubit.abort(subAgents: SessionAbortSubAgentPolicy.confirm), isA<SessionAbortRejected>());
      clearInteractions(mockSessionRepository);
      clearInteractions(mockProductAnalyticsService);

      // Another surface archives the session while the scope dialog is open.
      sessionEvents.add(
        SesoriSessionUpdated(
          info: testSession(id: sessionId, archivedAt: DateTime.utc(2026)),
        ),
      );
      await awaitState(
        cubit: cubit,
        predicate: (state) => state is SessionDetailLoaded && state.isArchived,
        description: "session archived during stop confirmation",
      );
      final archivedState = cubit.state;
      expect((archivedState as SessionDetailLoaded).interaction.canInteract, isTrue);

      for (final policy in SessionAbortSubAgentPolicy.values) {
        expect(await cubit.abort(subAgents: policy), isA<SessionAbortFailed>());
      }

      expect(cubit.state, same(archivedState));
      verifyNever(
        () => mockSessionRepository.abortSession(
          computer: any(named: "computer"),
          sessionId: any(named: "sessionId"),
          subAgents: any(named: "subAgents"),
        ),
      );
      verifyNever(
        () => mockProductAnalyticsService.logEvent(
          event: const ProductAnalyticsEvent.sessionAbortSucceeded(),
          occurredAtUtc: any(named: "occurredAtUtc"),
        ),
      );
    });

    test("abort skips legacy descendant fanout after bridge acknowledgment", () async {
      const childId = "child-1";
      when(
        () => mockSourceRepository.getChildren(
          computer: any(named: "computer"),
          sessionId: sessionId,
        ),
      ).thenAnswer(
        (_) async => ApiResponse.success(
          SessionListResponse(
            items: [testSession(id: childId, parentID: sessionId)],
          ),
        ),
      );
      when(() => mockSourceRepository.getSessionStatuses(computer: const ConnectedComputer())).thenAnswer(
        (_) async => ApiResponse.success(
          const SessionStatusResponse(statuses: {childId: SessionStatus.busy(since: null)}),
        ),
      );
      when(
        () => mockSourceRepository.abortSession(
          computer: any(named: "computer"),
          sessionId: sessionId,
          subAgents: SessionAbortSubAgentPolicy.stop,
        ),
      ).thenAnswer((_) async => ApiResponse.success(true));
      final cubit = buildCubit();
      await _awaitLoaded(cubit);

      final outcome = await cubit.abort(subAgents: SessionAbortSubAgentPolicy.stop);

      expect(outcome, isA<SessionAbortAccepted>());
      verifyNever(
        () => mockSourceRepository.abortSession(
          computer: any(named: "computer"),
          sessionId: childId,
          subAgents: SessionAbortSubAgentPolicy.stop,
        ),
      );
      await cubit.close();
    });

    test("fallback reads fresh repository state while detail reloads", () async {
      const childId = "child-1";
      when(
        () => mockSourceRepository.getChildren(
          computer: any(named: "computer"),
          sessionId: sessionId,
        ),
      ).thenAnswer(
        (_) async => ApiResponse.success(
          SessionListResponse(
            items: [testSession(id: childId, parentID: sessionId)],
          ),
        ),
      );
      when(() => mockSourceRepository.getSessionStatuses(computer: const ConnectedComputer())).thenAnswer(
        (_) async => ApiResponse.success(
          const SessionStatusResponse(statuses: {childId: SessionStatus.busy(since: null)}),
        ),
      );
      final rootAbort = Completer<ApiResponse<bool>>();
      when(
        () => mockSourceRepository.abortSession(
          computer: any(named: "computer"),
          sessionId: sessionId,
          subAgents: SessionAbortSubAgentPolicy.stop,
        ),
      ).thenAnswer((_) => rootAbort.future);
      final cubit = buildCubit();
      await _awaitLoaded(cubit);
      final aborting = cubit.abort(subAgents: SessionAbortSubAgentPolicy.stop);
      await Future<void>.delayed(Duration.zero);

      final reloadMessages = Completer<ApiResponse<MessageWithPartsResponse>>();
      when(
        () => mockSourceRepository.getMessages(
          computer: any(named: "computer"),
          sessionId: sessionId,
          limit: any(named: "limit"),
          before: any(named: "before"),
          storedOnly: any(named: "storedOnly"),
        ),
      ).thenAnswer((_) => reloadMessages.future);
      final reloading = cubit.reload();
      await Future<void>.delayed(Duration.zero);
      expect(cubit.state, isA<SessionDetailLoading>());

      rootAbort.complete(ApiResponse.success(false));
      expect(await aborting, isA<SessionAbortAccepted>());
      verify(
        () => mockSourceRepository.abortSession(
          computer: any(named: "computer"),
          sessionId: childId,
          subAgents: SessionAbortSubAgentPolicy.stop,
        ),
      ).called(1);

      reloadMessages.complete(
        ApiResponse.success(
          MessageWithPartsResponse(
            messages: [testMessageWithParts()],
            nextCursor: null,
            userMessagesBefore: null,
            promptBefore: null,
            replayedPromptDefaults: null,
            cannotContinueMessage: null,
          ),
        ),
      );
      await reloading;
      await cubit.close();
    });

    blocTest<SessionDetailCubit, SessionDetailState>(
      "replyToQuestion optimistically removes pending question and calls API",
      build: () {
        when(() => mockSourceRepository.getPendingQuestions(sessionId: sessionId)).thenAnswer(
          (_) async => ApiResponse.success(PendingQuestionResponse(data: [testPendingQuestion()])),
        );

        return buildCubit();
      },
      act: (cubit) async {
        await _awaitLoaded(cubit);
        await cubit.replyToQuestion(
          requestId: "question-1",
          sessionId: sessionId,
          answers: const [
            ReplyAnswer(values: ["Yes"]),
          ],
        );
      },
      expect: () => [
        isA<SessionDetailLoaded>().having((state) => state.pendingQuestions.length, "pendingCount", 1),
        isA<SessionDetailLoaded>().having((state) => state.pendingQuestions, "pendingQuestions", isEmpty),
      ],
      verify: (_) {
        verify(
          () => mockSourceRepository.replyToQuestion(
            computer: any(named: "computer"),
            requestId: "question-1",
            sessionId: sessionId,
            answers: const [
              ReplyAnswer(values: ["Yes"]),
            ],
          ),
        ).called(1);
        verify(
          () => mockNotificationCanceller.cancelForSession(sessionId: sessionId),
        ).called(1);
      },
    );

    blocTest<SessionDetailCubit, SessionDetailState>(
      "rejectQuestion optimistically removes pending question and calls API",
      build: () {
        when(() => mockSourceRepository.getPendingQuestions(sessionId: sessionId)).thenAnswer(
          (_) async => ApiResponse.success(PendingQuestionResponse(data: [testPendingQuestion()])),
        );

        return buildCubit();
      },
      act: (cubit) async {
        await _awaitLoaded(cubit);
        await cubit.rejectQuestion("question-1");
      },
      expect: () => [
        isA<SessionDetailLoaded>().having((state) => state.pendingQuestions.length, "pendingCount", 1),
        isA<SessionDetailLoaded>().having((state) => state.pendingQuestions, "pendingQuestions", isEmpty),
      ],
      verify: (_) {
        verify(
          () => mockSourceRepository.rejectQuestion(
            computer: any(named: "computer"),
            requestId: "question-1",
            sessionId: sessionId,
          ),
        ).called(1);
        verify(
          () => mockNotificationCanceller.cancelForSession(sessionId: sessionId),
        ).called(1);
      },
    );

    blocTest<SessionDetailCubit, SessionDetailState>(
      "clearNotifications dismisses all notifications for the session",
      build: buildCubit,
      act: (cubit) async {
        await _awaitLoaded(cubit);
        cubit.clearNotifications();
      },
      expect: () => [
        isA<SessionDetailLoaded>(),
      ],
      verify: (_) {
        verify(
          () => mockNotificationCanceller.cancelForSession(sessionId: sessionId),
        ).called(1);
      },
    );

    test("clearNotifications is a no-op when the shell has no notification integration", () async {
      final cubit = SessionDetailCubit(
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
        lifecycleSource: MockLifecycleSource(),
        composerDraftRepository: inMemoryComposerDraftRepository(),
        productAnalyticsService: mockProductAnalyticsService,
        feedbackPromptService: FakeFeedbackPromptService(),
        sessionId: sessionId,
        projectId: "project-1",
        notificationCanceller: null,
        failureReporter: mockFailureReporter,
        bridgeSettingsService: stubbedBridgeSettingsService(),
        sseEventTracker: MockSseEventTracker(),
        fileReferenceOpenService: MockFileReferenceOpenService(),
        composerRestore: MockMessageComposerRestoreService(),
        agentsService: stubbedSesoriAgentsService(),
        sessionLaunchService: inMemorySessionLaunchService(launchRepository: inMemorySessionLaunchRepository()),
      );
      addTearDown(cubit.close);
      await _awaitLoaded(cubit);

      expect(cubit.clearNotifications, returnsNormally);
    });

    test("uncovering a loaded route restores it as the viewed session", () async {
      final sessionViewingService = stubbedSessionViewingService();
      final cubit = buildCubit(sessionViewingService: sessionViewingService);
      addTearDown(cubit.close);
      await _awaitLoaded(cubit);
      cubit.setRouteVisible(isVisible: false);
      clearInteractions(sessionViewingService);

      cubit.setRouteVisible(isVisible: true);

      verify(() => sessionViewingService.setViewingSession(sessionId)).called(1);
    });

    blocTest<SessionDetailCubit, SessionDetailState>(
      "SSE message.updated adds message to state",
      build: () {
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
              messages: <MessageWithParts>[],
              nextCursor: null,
              userMessagesBefore: null,
              promptBefore: null,
              replayedPromptDefaults: null,
              cannotContinueMessage: null,
            ),
          ),
        );

        return buildCubit();
      },
      act: (cubit) async {
        await _awaitLoaded(cubit);
        const message = Message.user(
          invocation: null,
          handoff: null,
          promptId: null,
          id: "msg-new",
          sessionID: sessionId,
          agent: null,
          time: null,
        );
        sessionEvents.add(const SesoriMessageUpdated(info: message));
      },
      expect: () => [
        isA<SessionDetailLoaded>().having((state) => state.messages.length, "messagesLength", 0),
        isA<SessionDetailLoaded>()
            .having((state) => state.messages.length, "messagesLength", 1)
            .having((state) => state.messages.first.info.id, "messageId", "msg-new"),
      ],
    );

    blocTest<SessionDetailCubit, SessionDetailState>(
      "SSE session.status updates session status",
      build: buildCubit,
      act: (cubit) async {
        await _awaitLoaded(cubit);
        sessionEvents.add(
          const SesoriSessionStatus(
            sessionID: sessionId,
            status: SessionStatus.busy(since: null),
          ),
        );
      },
      expect: () => [
        isA<SessionDetailLoaded>(),
        isA<SessionDetailLoaded>().having(
          (state) => state.sessionStatus,
          "sessionStatus",
          const SessionStatus.busy(since: null),
        ),
      ],
    );

    blocTest<SessionDetailCubit, SessionDetailState>(
      "SSE question.asked adds pending question",
      build: buildCubit,
      act: (cubit) async {
        await _awaitLoaded(cubit);
        sessionEvents.add(testSseQuestionAsked());
      },
      expect: () => [
        isA<SessionDetailLoaded>().having((state) => state.pendingQuestions, "pendingQuestions", isEmpty),
        isA<SessionDetailLoaded>()
            .having((state) => state.pendingQuestions.length, "pendingCount", 1)
            .having((state) => state.pendingQuestions.first.id, "questionId", "question-1"),
      ],
    );

    blocTest<SessionDetailCubit, SessionDetailState>(
      "SSE question.resolved removes pending question",
      build: () {
        when(() => mockSourceRepository.getPendingQuestions(sessionId: sessionId)).thenAnswer(
          (_) async => ApiResponse.success(PendingQuestionResponse(data: [testPendingQuestion()])),
        );

        return buildCubit();
      },
      act: (cubit) async {
        await _awaitLoaded(cubit);
        sessionEvents.add(
          const SesoriQuestionReplied(
            requestID: "question-1",
            sessionID: sessionId,
            displaySessionId: null,
          ),
        );
      },
      expect: () => [
        isA<SessionDetailLoaded>().having((state) => state.pendingQuestions.length, "pendingCount", 1),
        isA<SessionDetailLoaded>().having((state) => state.pendingQuestions, "pendingQuestions", isEmpty),
      ],
    );

    blocTest<SessionDetailCubit, SessionDetailState>(
      "SSE session.updated updates title and the hydrated session",
      build: buildCubit,
      act: (cubit) async {
        await _awaitLoaded(cubit);
        sessionEvents.add(
          SesoriSessionUpdated(
            info: testSession(
              id: sessionId,
              title: "Renamed Session",
            ),
          ),
        );
      },
      expect: () => [
        isA<SessionDetailLoaded>().having((state) => state.session.id, "hydrated session", sessionId),
        isA<SessionDetailLoaded>()
            .having((state) => state.sessionTitle, "sessionTitle", "Renamed Session")
            .having((state) => state.session.title, "hydrated session title", "Renamed Session"),
      ],
    );

    blocTest<SessionDetailCubit, SessionDetailState>(
      "children are sorted most-recent-first on initial load",
      build: () {
        final oldChild = testSession(id: "child-old", parentID: sessionId, updatedAt: 1000);
        final midChild = testSession(id: "child-mid", parentID: sessionId, updatedAt: 2000);
        final newChild = testSession(id: "child-new", parentID: sessionId, updatedAt: 3000);

        // Service returns children in ASC order (oldest first).
        when(
          () => mockSourceRepository.getChildren(
            computer: any(named: "computer"),
            sessionId: sessionId,
          ),
        ).thenAnswer((_) async => ApiResponse.success(SessionListResponse(items: [oldChild, midChild, newChild])));

        return buildCubit();
      },
      expect: () => [
        isA<SessionDetailLoaded>().having(
          (state) => state.children.map((c) => c.id).toList(),
          "children ids (DESC)",
          ["child-new", "child-mid", "child-old"],
        ),
      ],
    );

    blocTest<SessionDetailCubit, SessionDetailState>(
      "new child session via SSE is inserted in sorted order",
      build: () {
        final existingChild = testSession(id: "child-1", parentID: sessionId, updatedAt: 1000);

        when(
          () => mockSourceRepository.getChildren(
            computer: any(named: "computer"),
            sessionId: sessionId,
          ),
        ).thenAnswer((_) async => ApiResponse.success(SessionListResponse(items: [existingChild])));

        return buildCubit();
      },
      act: (cubit) async {
        await _awaitLoaded(cubit);

        // A newer child session arrives via global SSE event.
        final newerChild = testSession(id: "child-2", parentID: sessionId, updatedAt: 5000);
        globalEvents.add(SseEvent(data: SesoriSessionCreated(info: newerChild)));
        await awaitState(
          cubit: cubit,
          predicate: (state) => state is SessionDetailLoaded && state.children.first.id == "child-2",
          description: "new child inserted first",
        );
      },
      expect: () => [
        // Initial load with one child.
        isA<SessionDetailLoaded>().having(
          (state) => state.children.map((c) => c.id).toList(),
          "children ids",
          ["child-1"],
        ),
        // After SSE event, newer child sorted first.
        isA<SessionDetailLoaded>().having(
          (state) => state.children.map((c) => c.id).toList(),
          "children ids (DESC)",
          ["child-2", "child-1"],
        ),
      ],
    );

    blocTest<SessionDetailCubit, SessionDetailState>(
      "silent refresh re-sorts children by updated descending",
      build: () {
        final oldChild = testSession(id: "child-old", parentID: sessionId, updatedAt: 1000);
        final newChild = testSession(id: "child-new", parentID: sessionId, updatedAt: 3000);

        // Initial load returns sorted newest-first.
        when(
          () => mockSourceRepository.getChildren(
            computer: any(named: "computer"),
            sessionId: sessionId,
          ),
        ).thenAnswer(
          (_) async => ApiResponse.success(SessionListResponse(items: [newChild, oldChild])),
        );

        return buildCubit();
      },
      act: (cubit) async {
        await _awaitLoaded(cubit);

        // Silent refresh returns children in oldest-first API order.
        final oldChild = testSession(id: "child-old", parentID: sessionId, updatedAt: 1000);
        final newChild = testSession(id: "child-new", parentID: sessionId, updatedAt: 3000);
        when(
          () => mockSourceRepository.getChildren(
            computer: any(named: "computer"),
            sessionId: sessionId,
          ),
        ).thenAnswer(
          (_) async => ApiResponse.success(SessionListResponse(items: [oldChild, newChild])),
        );

        connectionStatus.add(
          ConnectionStatus.connected(
            config: const ServerConnectionConfig(relayUrl: "fake.example.com", authToken: null, bridgeId: null),
            health: testHealthResponse(),
          ),
        );
        sessionEvents.add(
          const SesoriCommandExecuted(
            name: "refresh",
            sessionID: sessionId,
            arguments: "",
            messageID: "refresh-message",
          ),
        );
        await awaitState(
          cubit: cubit,
          predicate: (state) => state is SessionDetailLoaded && state.isRefreshing,
          description: "silent refresh started",
        );
        await _awaitNotRefreshing(cubit);
      },
      expect: () => [
        // Initial load: newest first.
        isA<SessionDetailLoaded>().having(
          (state) => state.children.map((c) => c.id).toList(),
          "children ids (DESC)",
          ["child-new", "child-old"],
        ),
        // Refresh in progress.
        isA<SessionDetailLoaded>().having(
          (state) => state.isRefreshing,
          "isRefreshing",
          isTrue,
        ),
        // After silent refresh: still newest first.
        isA<SessionDetailLoaded>().having(
          (state) => state.children.map((c) => c.id).toList(),
          "children ids after refresh (DESC)",
          ["child-new", "child-old"],
        ),
      ],
    );

    test("slow silent refresh preserves model selection changed while refresh is in flight", () async {
      var getMessagesCallCount = 0;
      final slowRefreshStarted = Completer<void>();
      final completeSlowRefresh = Completer<void>();

      when(
        () => mockSessionRepository.getMessages(
          computer: any(named: "computer"),
          sessionId: any(named: "sessionId"),
          limit: any(named: "limit"),
          before: any(named: "before"),
          storedOnly: any(named: "storedOnly"),
        ),
      ).thenAnswer((_) {
        getMessagesCallCount += 1;
        if (getMessagesCallCount == 2) {
          slowRefreshStarted.complete();
          return completeSlowRefresh.future.then(
            (_) => ApiResponse.success(
              MessageWithPartsResponse(
                messages: [testMessageWithParts()],
                nextCursor: null,
                userMessagesBefore: null,
                promptBefore: null,
                replayedPromptDefaults: null,
                cannotContinueMessage: null,
              ),
            ),
          );
        }

        return Future<ApiResponse<MessageWithPartsResponse>>.value(
          ApiResponse.success(
            MessageWithPartsResponse(
              messages: [testMessageWithParts()],
              nextCursor: null,
              userMessagesBefore: null,
              promptBefore: null,
              replayedPromptDefaults: null,
              cannotContinueMessage: null,
            ),
          ),
        );
      });

      final cubit = buildCubit();
      addTearDown(cubit.close);
      await _awaitLoaded(cubit);

      connectionStatus.add(
        ConnectionStatus.connected(
          config: const ServerConnectionConfig(relayUrl: "fake.example.com", authToken: null, bridgeId: null),
          health: testHealthResponse(),
        ),
      );
      sessionEvents.add(
        const SesoriCommandExecuted(
          name: "refresh",
          sessionID: sessionId,
          arguments: "",
          messageID: "refresh-message",
        ),
      );
      await slowRefreshStarted.future;

      cubit.selectModel(providerID: "openai", modelID: "gpt-4.1", variant: null);
      expect(
        (cubit.state as SessionDetailLoaded).selectedAgentModel,
        const AgentModel(providerID: "openai", modelID: "gpt-4.1", variant: null),
      );

      completeSlowRefresh.complete();
      await _awaitNotRefreshing(cubit);

      expect(
        (cubit.state as SessionDetailLoaded).selectedAgentModel,
        const AgentModel(providerID: "openai", modelID: "gpt-4.1", variant: null),
      );
    });

    test("session.history-refreshed refetches the open page and appends the re-read turns", () async {
      var getMessagesCallCount = 0;
      when(
        () => mockSessionRepository.getMessages(
          computer: any(named: "computer"),
          sessionId: any(named: "sessionId"),
          limit: any(named: "limit"),
          before: any(named: "before"),
          storedOnly: any(named: "storedOnly"),
        ),
      ).thenAnswer((_) async {
        getMessagesCallCount += 1;
        return ApiResponse.success(
          MessageWithPartsResponse(
            messages: [
              testMessageWithParts(id: "stored"),
              if (getMessagesCallCount > 1) testMessageWithParts(id: "outside"),
            ],
            nextCursor: null,
            userMessagesBefore: null,
            promptBefore: null,
            replayedPromptDefaults: null,
            cannotContinueMessage: null,
          ),
        );
      });

      final cubit = buildCubit();
      addTearDown(cubit.close);
      await _awaitLoaded(cubit);
      connectionStatus.add(
        ConnectionStatus.connected(
          config: const ServerConnectionConfig(relayUrl: "fake.example.com", authToken: null, bridgeId: null),
          health: testHealthResponse(),
        ),
      );

      sessionEvents.add(const SesoriSessionHistoryRefreshed(sessionID: sessionId));
      await awaitState(
        cubit: cubit,
        predicate: (state) => state is SessionDetailLoaded && state.isRefreshing,
        description: "silent refresh started",
      );
      await _awaitNotRefreshing(cubit);

      expect(
        (cubit.state as SessionDetailLoaded).messages.map((message) => message.info.id),
        ["stored", "outside"],
      );
    });

    // A short transcript pages back on its own to fill the viewport, so an
    // older page alone says nothing about where the reader is. The message list
    // freezes what a reader scrolled away from the newest message sees.
    test("session.history-refreshed appends the re-read turns after an older page was loaded", () async {
      var newestPageReads = 0;
      when(
        () => mockSessionRepository.getMessages(
          computer: any(named: "computer"),
          sessionId: any(named: "sessionId"),
          limit: any(named: "limit"),
          before: any(named: "before"),
          storedOnly: any(named: "storedOnly"),
        ),
      ).thenAnswer((invocation) async {
        final isOlderPage = invocation.namedArguments[#before] != null;
        if (!isOlderPage) newestPageReads += 1;
        return ApiResponse.success(
          MessageWithPartsResponse(
            messages: [
              testMessageWithParts(id: isOlderPage ? "older" : "newest"),
              if (!isOlderPage && newestPageReads > 1) testMessageWithParts(id: "outside"),
            ],
            nextCursor: isOlderPage ? null : 5,
            userMessagesBefore: null,
            promptBefore: null,
            replayedPromptDefaults: null,
            cannotContinueMessage: null,
          ),
        );
      });
      when(
        () => mockSessionRepository.getPromptIndex(
          computer: any(named: "computer"),
          sessionId: any(named: "sessionId"),
        ),
      ).thenAnswer((_) async => const SessionPromptIndexUnsupported());

      final cubit = buildCubit();
      addTearDown(cubit.close);
      await _awaitLoaded(cubit);
      connectionStatus.add(
        ConnectionStatus.connected(
          config: const ServerConnectionConfig(relayUrl: "fake.example.com", authToken: null, bridgeId: null),
          health: testHealthResponse(),
        ),
      );
      await cubit.loadOlderMessages();
      expect((cubit.state as SessionDetailLoaded).messages.map((message) => message.info.id), ["older", "newest"]);

      sessionEvents.add(const SesoriSessionHistoryRefreshed(sessionID: sessionId));
      await awaitState(
        cubit: cubit,
        predicate: (state) => state is SessionDetailLoaded && state.isRefreshing,
        description: "silent refresh started",
      );
      await _awaitNotRefreshing(cubit);

      expect(newestPageReads, 2);
      expect((cubit.state as SessionDetailLoaded).messages.map((message) => message.info.id), contains("outside"));
    });

    blocTest<SessionDetailCubit, SessionDetailState>(
      "session.updated SSE re-sorts children by updated descending",
      build: () {
        final oldChild = testSession(id: "child-old", parentID: sessionId, updatedAt: 1000);
        final newChild = testSession(id: "child-new", parentID: sessionId, updatedAt: 3000);

        when(
          () => mockSourceRepository.getChildren(
            computer: any(named: "computer"),
            sessionId: sessionId,
          ),
        ).thenAnswer(
          (_) async => ApiResponse.success(SessionListResponse(items: [newChild, oldChild])),
        );

        return buildCubit();
      },
      act: (cubit) async {
        await _awaitLoaded(cubit);

        // Old child gets a newer updated timestamp.
        final updatedOldChild = testSession(id: "child-old", parentID: sessionId, updatedAt: 5000);
        globalEvents.add(SseEvent(data: SesoriSessionUpdated(info: updatedOldChild)));
        await awaitState(
          cubit: cubit,
          predicate: (state) => state is SessionDetailLoaded && state.children.first.id == "child-old",
          description: "updated child re-sorted first",
        );
      },
      expect: () => [
        // Initial load: newest first.
        isA<SessionDetailLoaded>().having(
          (state) => state.children.map((c) => c.id).toList(),
          "children ids (DESC)",
          ["child-new", "child-old"],
        ),
        // After update: re-sorted so child-old (now 5000) comes first.
        isA<SessionDetailLoaded>().having(
          (state) => state.children.map((c) => c.id).toList(),
          "children ids after update (DESC)",
          ["child-old", "child-new"],
        ),
      ],
    );

    blocTest<SessionDetailCubit, SessionDetailState>(
      "close disposes event subscriptions",
      build: buildCubit,
      act: (cubit) async {
        await _awaitLoaded(cubit);
        await cubit.close();
      },
      expect: () => [
        isA<SessionDetailLoaded>(),
      ],
      verify: (_) {
        expect(sessionEvents.hasListener, isFalse);
        expect(globalEvents.hasListener, isFalse);
        expect(connectionStatus.hasListener, isFalse);
      },
    );

    blocTest<SessionDetailCubit, SessionDetailState>(
      "sendMessage queues when connection is lost",
      build: buildCubit,
      act: (cubit) async {
        await _awaitLoaded(cubit);
        when(() => mockConnectionService.currentStatus).thenReturn(
          const ConnectionStatus.connectionLost(
            config: ServerConnectionConfig(relayUrl: "fake.example.com", authToken: null, bridgeId: null),
          ),
        );
        await cubit.sendMessage(
          attachments: const [],
          text: "hello",
          command: null,
          inputMode: ComposerInputMode.typed,
        );
      },

      expect: () => [
        isA<SessionDetailLoaded>(),
        isA<SessionDetailLoaded>().having(
          (state) => state.queuedMessages.map((message) => message.displayText).toList(),
          "queuedMessages",
          ["hello"],
        ),
      ],
      verify: (_) {
        verifyNever(
          () => mockSourceRepository.sendMessage(
            promptId: any(named: "promptId"),
            attachments: const [],
            sessionId: any(named: "sessionId"),
            text: any(named: "text"),
            agent: any(named: "agent"),
            model: any(named: "model"),
            variant: any(named: "variant"),
            fastMode: any(named: "fastMode"),
            command: null,
            commandSource: any(named: "commandSource"),
            computer: any(named: "computer"),
          ),
        );
      },
    );

    blocTest<SessionDetailCubit, SessionDetailState>(
      "sendMessage queues when reconnecting",
      build: buildCubit,
      act: (cubit) async {
        await _awaitLoaded(cubit);
        when(() => mockConnectionService.currentStatus).thenReturn(
          const ConnectionStatus.reconnecting(
            config: ServerConnectionConfig(relayUrl: "fake.example.com", authToken: null, bridgeId: null),
          ),
        );
        await cubit.sendMessage(
          attachments: const [],
          text: "hello",
          command: null,
          inputMode: ComposerInputMode.typed,
        );
      },

      expect: () => [
        isA<SessionDetailLoaded>(),
        isA<SessionDetailLoaded>().having(
          (state) => state.queuedMessages.map((message) => message.displayText).toList(),
          "queuedMessages",
          ["hello"],
        ),
      ],
      verify: (_) {
        verifyNever(
          () => mockSourceRepository.sendMessage(
            promptId: any(named: "promptId"),
            attachments: const [],
            sessionId: any(named: "sessionId"),
            text: any(named: "text"),
            agent: any(named: "agent"),
            model: any(named: "model"),
            variant: any(named: "variant"),
            fastMode: any(named: "fastMode"),
            command: null,
            commandSource: any(named: "commandSource"),
            computer: any(named: "computer"),
          ),
        );
      },
    );

    for (final (label, error, failure) in [
      (
        "a bridge rejection",
        ApiError.nonSuccessCode(errorCode: 400, rawErrorString: null),
        const PromptSendFailure.rejected(reason: null),
      ),
      (
        "a refusal with a reason",
        ApiError.nonSuccessCode(
          errorCode: 409,
          rawErrorString: jsonEncode(
            const SendPromptErrorResponse(
              code: SendPromptErrorCode.refused,
              message: "Claude Code is still running in this folder from before Sesori restarted, and it couldn't be stopped.",
              refusalReason: null,
            ).toJson(),
          ),
        ),
        const PromptSendFailure.rejected(
          reason:
              "Claude Code is still running in this folder from before Sesori restarted, and it couldn't be stopped.",
        ),
      ),
      (
        "a lost response",
        ApiError.dartHttpClient(Exception("timed out")),
        const PromptSendFailure.uncertain(mayHaveArrived: false),
      ),
    ]) {
      test("$label marks the failed send ${failure.runtimeType}", () async {
        when(
          () => mockSourceRepository.sendMessage(
            promptId: any(named: "promptId"),
            attachments: const [],
            sessionId: any(named: "sessionId"),
            text: any(named: "text"),
            agent: any(named: "agent"),
            model: any(named: "model"),
            variant: any(named: "variant"),
            fastMode: any(named: "fastMode"),
            command: null,
            commandSource: any(named: "commandSource"),
            computer: any(named: "computer"),
          ),
        ).thenAnswer((_) async => ApiResponse.error(error));
        final cubit = buildCubit();
        addTearDown(cubit.close);
        await _awaitLoaded(cubit);

        await cubit.sendMessage(
          attachments: const [],
          text: "hello",
          command: null,
          inputMode: ComposerInputMode.typed,
        );

        final localSend = (cubit.state as SessionDetailLoaded).localSend;
        expect(
          localSend,
          isA<LocalSendFailed>()
              .having((phase) => phase.failure, "failure", failure)
              .having((phase) => phase.submission.displayText, "kept text", "hello"),
        );
        expect(feedbackPromptService.failedSessions, [sessionId]);
      });
    }

    test("Retry resends a failed send under its prompt id, then drains what waited behind it", () async {
      final sentPromptIds = <String>[];
      final sentTexts = <String>[];
      when(
        () => mockSourceRepository.sendMessage(
          promptId: any(named: "promptId"),
          attachments: const [],
          sessionId: any(named: "sessionId"),
          text: any(named: "text"),
          agent: any(named: "agent"),
          model: any(named: "model"),
          variant: any(named: "variant"),
          fastMode: any(named: "fastMode"),
          command: null,
          commandSource: any(named: "commandSource"),
          computer: any(named: "computer"),
        ),
      ).thenAnswer((invocation) async {
        sentPromptIds.add(invocation.namedArguments[#promptId] as String);
        sentTexts.add(invocation.namedArguments[#text] as String);
        return sentPromptIds.length == 1 ? ApiResponse.error(ApiError.generic()) : ApiResponse.success(null);
      });
      final cubit = buildCubit();
      addTearDown(cubit.close);
      await _awaitLoaded(cubit);

      await cubit.sendMessage(attachments: const [], text: "first", command: null, inputMode: ComposerInputMode.typed);
      await cubit.sendMessage(attachments: const [], text: "second", command: null, inputMode: ComposerInputMode.typed);

      final failed = cubit.state as SessionDetailLoaded;
      expect(_failedOf(state: failed)?.displayText, "first");
      expect(failed.queuedMessages.map((message) => message.displayText), ["second"]);
      expect(sentTexts, ["first"]);

      cubit.retryShownFailedSend();
      await awaitState(
        cubit: cubit,
        predicate: (state) => state is SessionDetailLoaded && sentTexts.length == 3 && _sendingOf(state: state) == null,
        description: "retry and the waiting send accepted",
      );

      expect(sentTexts, ["first", "first", "second"]);
      expect(sentPromptIds[1], sentPromptIds[0]);
      expect(_failedOf(state: cubit.state as SessionDetailLoaded), isNull);
    });

    blocTest<SessionDetailCubit, SessionDetailState>(
      "a failed send with files reports nothing",
      build: () {
        _stubPromptAttachmentCapability(
          repository: mockPluginRepository,
          pluginId: "grok",
          supportsPromptAttachments: false,
          supportsFileUploads: true,
        );
        stubSessionRepositoryGetSession(
          repository: mockSessionRepository,
          sessionId: sessionId,
          session: testSession(id: sessionId, pluginId: "grok"),
        );
        when(
          () => mockSourceRepository.sendMessage(
            promptId: any(named: "promptId"),
            attachments: any(named: "attachments"),
            sessionId: any(named: "sessionId"),
            text: any(named: "text"),
            agent: any(named: "agent"),
            model: any(named: "model"),
            variant: any(named: "variant"),
            fastMode: any(named: "fastMode"),
            command: null,
            commandSource: any(named: "commandSource"),
            computer: any(named: "computer"),
          ),
        ).thenAnswer((_) async => ApiResponse.error(ApiError.generic()));
        return buildCubit();
      },
      act: (cubit) async {
        await _awaitLoaded(cubit);
        await cubit.sendMessage(
          text: "read this",
          command: null,
          inputMode: ComposerInputMode.typed,
          attachments: [
            ComposerFileAttachment(bytes: Uint8List(4), filename: "report.pdf", source: ComposerAttachmentSource.drop),
          ],
        );
      },
      verify: (_) {
        verify(
          () => mockSourceRepository.sendMessage(
            promptId: any(named: "promptId"),
            attachments: any(named: "attachments", that: hasLength(1)),
            sessionId: any(named: "sessionId"),
            text: any(named: "text"),
            agent: any(named: "agent"),
            model: any(named: "model"),
            variant: any(named: "variant"),
            fastMode: any(named: "fastMode"),
            command: null,
            commandSource: any(named: "commandSource"),
            computer: any(named: "computer"),
          ),
        ).called(1);
        verifyNever(
          () => mockProductAnalyticsService.logEvent(
            event: any(named: "event"),
            occurredAtUtc: any(named: "occurredAtUtc"),
          ),
        );
      },
    );

    blocTest<SessionDetailCubit, SessionDetailState>(
      "sendMessage holds a failed send for Retry",
      build: () {
        when(
          () => mockSourceRepository.sendMessage(
            promptId: any(named: "promptId"),
            attachments: const [],
            sessionId: any(named: "sessionId"),
            text: any(named: "text"),
            agent: any(named: "agent"),
            model: any(named: "model"),
            variant: any(named: "variant"),
            fastMode: any(named: "fastMode"),
            command: null,
            commandSource: any(named: "commandSource"),
            computer: any(named: "computer"),
          ),
        ).thenAnswer((_) async => ApiResponse.error(ApiError.generic()));

        return buildCubit();
      },
      act: (cubit) async {
        await _awaitLoaded(cubit);
        await cubit.sendMessage(
          attachments: const [],
          text: "hello",
          command: null,
          inputMode: ComposerInputMode.typed,
        );
      },
      expect: () => [
        isA<SessionDetailLoaded>(),
        _queuedSubmission("hello"),
        _sendingSubmission("hello"),
        // The failure on the same connection is held for Retry.
        _failedSubmission("hello"),
      ],
      verify: (_) {
        verify(
          () => mockSourceRepository.sendMessage(
            promptId: "prompt-1",
            attachments: const [],
            sessionId: sessionId,
            text: "hello",
            agent: "coder",
            model: const PromptModel(providerID: "anthropic", modelID: "claude-3-5-sonnet"),
            variant: const SessionVariant(id: "xhigh"),
            fastMode: false,
            command: null,
            commandSource: null,
            computer: any(named: "computer"),
          ),
        ).called(1);
        verifyNever(
          () => mockProductAnalyticsService.logEvent(
            event: any(named: "event"),
            occurredAtUtc: any(named: "occurredAtUtc"),
          ),
        );
      },
    );

    blocTest<SessionDetailCubit, SessionDetailState>(
      "session becoming idle does not drain queue when disconnected",
      build: () {
        // Start with a busy session so the idle SSE event produces a real state
        // transition (idle vs busy), allowing the test to verify the queue is
        // NOT drained even when the session becomes idle while disconnected.
        when(
          () => mockSourceRepository.getSessionStatuses(computer: const ConnectedComputer()),
        ).thenAnswer(
          (_) async => ApiResponse.success(
            const SessionStatusResponse(statuses: {sessionId: SessionStatus.busy(since: null)}),
          ),
        );
        return buildCubit();
      },
      act: (cubit) async {
        await _awaitLoaded(cubit);

        // Connection drops.
        when(() => mockConnectionService.currentStatus).thenReturn(
          const ConnectionStatus.connectionLost(
            config: ServerConnectionConfig(relayUrl: "fake.example.com", authToken: null, bridgeId: null),
          ),
        );

        // Send message while disconnected — queued.
        await cubit.sendMessage(
          attachments: const [],
          text: "queued msg",
          command: null,
          inputMode: ComposerInputMode.typed,
        );

        // Session becomes idle — but connection is lost, so queue stays.
        sessionEvents.add(
          const SesoriSessionStatus(sessionID: sessionId, status: SessionStatus.idle()),
        );
        await awaitState(
          cubit: cubit,
          predicate: (state) => state is SessionDetailLoaded && state.sessionStatus == const SessionStatus.idle(),
          description: "idle session",
        );
      },
      expect: () => [
        // Initial load.
        isA<SessionDetailLoaded>(),
        // Message queued.
        isA<SessionDetailLoaded>().having(
          (state) => state.queuedMessages.map((message) => message.displayText).toList(),
          "queuedMessages",
          ["queued msg"],
        ),
        // Session idle — queue NOT drained because disconnected.
        isA<SessionDetailLoaded>()
            .having((state) => state.sessionStatus, "sessionStatus", const SessionStatus.idle())
            .having(
              (state) => state.queuedMessages.map((message) => message.displayText).toList(),
              "queuedMessages",
              ["queued msg"],
            ),
      ],
      verify: (_) {
        verifyNever(
          () => mockSourceRepository.sendMessage(
            promptId: any(named: "promptId"),
            attachments: const [],
            sessionId: any(named: "sessionId"),
            text: any(named: "text"),
            agent: any(named: "agent"),
            model: any(named: "model"),
            variant: any(named: "variant"),
            fastMode: any(named: "fastMode"),
            command: null,
            commandSource: any(named: "commandSource"),
            computer: any(named: "computer"),
          ),
        );
      },
    );

    blocTest<SessionDetailCubit, SessionDetailState>(
      "connection restored drains queued messages",
      build: buildCubit,
      act: (cubit) async {
        await _awaitLoaded(cubit);

        // Simulate disconnection.
        when(() => mockConnectionService.currentStatus).thenReturn(
          const ConnectionStatus.connectionLost(
            config: ServerConnectionConfig(relayUrl: "fake.example.com", authToken: null, bridgeId: null),
          ),
        );

        // Send message — queued because disconnected.
        await cubit.sendMessage(
          attachments: const [],
          text: "retry me",
          command: null,
          inputMode: ComposerInputMode.voiceAssisted,
        );

        // Simulate reconnection.
        when(() => mockConnectionService.currentStatus).thenReturn(
          ConnectionStatus.connected(
            config: const ServerConnectionConfig(relayUrl: "fake.example.com", authToken: null, bridgeId: null),
            health: testHealthResponse(),
          ),
        );
        connectionStatus.add(
          ConnectionStatus.connected(
            config: const ServerConnectionConfig(relayUrl: "fake.example.com", authToken: null, bridgeId: null),
            health: testHealthResponse(),
          ),
        );
        await _awaitQueuedMessages(cubit, isEmpty);
      },
      expect: () => [
        // Initial load.
        isA<SessionDetailLoaded>(),
        // Message queued.
        isA<SessionDetailLoaded>().having(
          (state) => state.queuedMessages.map((message) => message.displayText).toList(),
          "queuedMessages",
          [wrapDictatedText(text: "retry me")],
        ),
        _sendingSubmission(wrapDictatedText(text: "retry me")),
        _noPendingSubmission,
      ],
      verify: (_) {
        verify(
          () => mockSourceRepository.sendMessage(
            promptId: "prompt-1",
            attachments: const [],
            sessionId: sessionId,
            text: wrapDictatedText(text: "retry me"),
            agent: "coder",
            model: const PromptModel(providerID: "anthropic", modelID: "claude-3-5-sonnet"),
            variant: const SessionVariant(id: "xhigh"),
            fastMode: false,
            command: null,
            commandSource: null,
            computer: any(named: "computer"),
          ),
        ).called(1);
        verify(
          () => mockProductAnalyticsService.logEvent(
            event: const ProductAnalyticsEvent.sessionMessageSent(
              submission: AnalyticsSubmission.text(inputMode: AnalyticsInputMode.voiceAssisted),
              harness: AnalyticsHarness.other,
            ),
            occurredAtUtc: any(named: "occurredAtUtc"),
          ),
        ).called(1);
      },
    );

    test("whitespace-only command is queued and drained as a normal prompt", () async {
      final cubit = buildCubit();
      addTearDown(cubit.close);
      await _awaitLoaded(cubit);

      when(() => mockConnectionService.currentStatus).thenReturn(
        const ConnectionStatus.connectionLost(
          config: ServerConnectionConfig(relayUrl: "fake.example.com", authToken: null, bridgeId: null),
        ),
      );

      await cubit.sendMessage(
        attachments: const [],
        text: "hello",
        command: testCommandInfo(name: "   "),
        inputMode: ComposerInputMode.typed,
      );

      expect(
        (cubit.state as SessionDetailLoaded).queuedMessages.map((message) => message.displayText).toList(),
        equals(["hello"]),
      );

      when(() => mockConnectionService.currentStatus).thenReturn(
        ConnectionStatus.connected(
          config: const ServerConnectionConfig(relayUrl: "fake.example.com", authToken: null, bridgeId: null),
          health: testHealthResponse(),
        ),
      );
      connectionStatus.add(
        ConnectionStatus.connected(
          config: const ServerConnectionConfig(relayUrl: "fake.example.com", authToken: null, bridgeId: null),
          health: testHealthResponse(),
        ),
      );
      await _awaitQueuedMessages(cubit, isEmpty);
      await pumpEventQueue();

      verify(
        () => mockSourceRepository.sendMessage(
          promptId: "prompt-1",
          attachments: const [],
          sessionId: sessionId,
          text: "hello",
          agent: "coder",
          model: const PromptModel(providerID: "anthropic", modelID: "claude-3-5-sonnet"),
          variant: const SessionVariant(id: "xhigh"),
          fastMode: false,
          command: null,
          commandSource: null,
          computer: any(named: "computer"),
        ),
      ).called(1);
    });

    test("slow silent refresh does not restore a queued command after it drains", () async {
      var getMessagesCallCount = 0;
      final slowRefreshStarted = Completer<void>();
      final completeSlowRefresh = Completer<void>();

      when(
        () => mockSessionRepository.getMessages(
          computer: any(named: "computer"),
          sessionId: any(named: "sessionId"),
          limit: any(named: "limit"),
          before: any(named: "before"),
          storedOnly: any(named: "storedOnly"),
        ),
      ).thenAnswer((_) {
        getMessagesCallCount += 1;
        if (getMessagesCallCount == 2) {
          slowRefreshStarted.complete();
          return completeSlowRefresh.future.then(
            (_) => ApiResponse.success(
              MessageWithPartsResponse(
                messages: [testMessageWithParts()],
                nextCursor: null,
                userMessagesBefore: null,
                promptBefore: null,
                replayedPromptDefaults: null,
                cannotContinueMessage: null,
              ),
            ),
          );
        }

        return Future<ApiResponse<MessageWithPartsResponse>>.value(
          ApiResponse.success(
            MessageWithPartsResponse(
              messages: [testMessageWithParts()],
              nextCursor: null,
              userMessagesBefore: null,
              promptBefore: null,
              replayedPromptDefaults: null,
              cannotContinueMessage: null,
            ),
          ),
        );
      });

      final cubit = buildCubit();
      addTearDown(cubit.close);
      await _awaitLoaded(cubit);

      final connected = ConnectionStatus.connected(
        config: const ServerConnectionConfig(relayUrl: "fake.example.com", authToken: null, bridgeId: null),
        health: testHealthResponse(),
      );
      connectionStatus.add(connected);
      await Future<void>.delayed(Duration.zero);

      when(() => mockConnectionService.currentStatus).thenReturn(
        const ConnectionStatus.connectionLost(
          config: ServerConnectionConfig(relayUrl: "fake.example.com", authToken: null, bridgeId: null),
        ),
      );
      await cubit.sendMessage(
        attachments: const [],
        text: "lib/main.dart",
        command: testCommandInfo(name: "review"),
        inputMode: ComposerInputMode.typed,
      );
      expect(
        (cubit.state as SessionDetailLoaded).queuedMessages.map((message) => message.displayText).toList(),
        equals(["/review lib/main.dart"]),
      );

      when(() => mockConnectionService.currentStatus).thenReturn(connected);
      sessionEvents.add(
        const SesoriCommandExecuted(
          name: "refresh",
          sessionID: sessionId,
          arguments: "",
          messageID: "refresh-message",
        ),
      );
      await slowRefreshStarted.future;

      connectionStatus.add(connected);
      await _awaitQueuedMessages(cubit, isEmpty);

      completeSlowRefresh.complete();
      await _awaitNotRefreshing(cubit);

      expect((cubit.state as SessionDetailLoaded).queuedMessages, isEmpty);
      verify(
        () => mockSourceRepository.sendMessage(
          promptId: "prompt-1",
          attachments: const [],
          sessionId: sessionId,
          text: "lib/main.dart",
          agent: "coder",
          model: const PromptModel(providerID: "anthropic", modelID: "claude-3-5-sonnet"),
          variant: const SessionVariant(id: "xhigh"),
          fastMode: false,
          command: "review",
          commandSource: CommandSource.command,
          computer: any(named: "computer"),
        ),
      ).called(1);
    });

    test("connected send while queued drain is in flight stays queued until earlier work finishes", () async {
      final firstSendStarted = Completer<void>();
      final allowFirstSendToComplete = Completer<void>();
      final sentTexts = <String>[];

      when(
        () => mockSourceRepository.sendMessage(
          promptId: any(named: "promptId"),
          attachments: const [],
          sessionId: any(named: "sessionId"),
          text: any(named: "text"),
          agent: any(named: "agent"),
          model: any(named: "model"),
          variant: any(named: "variant"),
          fastMode: any(named: "fastMode"),
          command: any(named: "command"),
          commandSource: any(named: "commandSource"),
          computer: any(named: "computer"),
        ),
      ).thenAnswer((invocation) async {
        final text = invocation.namedArguments[#text] as String;
        sentTexts.add(text);
        if (text == "first") {
          firstSendStarted.complete();
          await allowFirstSendToComplete.future;
        }
        return ApiResponse<void>.success(null);
      });

      final cubit = buildCubit();
      addTearDown(cubit.close);
      await _awaitLoaded(cubit);

      when(() => mockConnectionService.currentStatus).thenReturn(
        const ConnectionStatus.connectionLost(
          config: ServerConnectionConfig(relayUrl: "fake.example.com", authToken: null, bridgeId: null),
        ),
      );
      await cubit.sendMessage(
        attachments: const [],
        text: "first",
        command: null,
        inputMode: ComposerInputMode.typed,
      );

      when(() => mockConnectionService.currentStatus).thenReturn(
        ConnectionStatus.connected(
          config: const ServerConnectionConfig(relayUrl: "fake.example.com", authToken: null, bridgeId: null),
          health: testHealthResponse(),
        ),
      );
      connectionStatus.add(
        ConnectionStatus.connected(
          config: const ServerConnectionConfig(relayUrl: "fake.example.com", authToken: null, bridgeId: null),
          health: testHealthResponse(),
        ),
      );

      await firstSendStarted.future;
      await cubit.sendMessage(
        attachments: const [],
        text: "second",
        command: null,
        inputMode: ComposerInputMode.typed,
      );

      expect(sentTexts, equals(["first"]));
      expect(
        (cubit.state as SessionDetailLoaded).queuedMessages.map((message) => message.displayText).toList(),
        equals(["second"]),
      );

      allowFirstSendToComplete.complete();
      await _awaitQueuedMessages(cubit, isEmpty);
      await pumpEventQueue();

      expect(sentTexts, equals(["first", "second"]));
      expect((cubit.state as SessionDetailLoaded).queuedMessages, isEmpty);
    });

    test("a queued prompt keeps the agent and model selected when it was submitted", () async {
      final firstSendStarted = Completer<void>();
      final allowFirstSendToComplete = Completer<void>();

      when(
        () => mockSessionApi.listAgents(
          projectId: any(named: "projectId"),
          pluginId: any(named: "pluginId"),
        ),
      ).thenAnswer(
        (_) async => ApiResponse.success(
          Agents(
            agents: [
              testAgentInfo(),
              testAgentInfo().copyWith(
                name: "reviewer",
                model: const AgentModel(providerID: "openai", modelID: "gpt-4.1", variant: "fast"),
              ),
            ],
          ),
        ),
      );
      when(
        () => mockSourceRepository.sendMessage(
          promptId: any(named: "promptId"),
          attachments: const [],
          sessionId: any(named: "sessionId"),
          text: any(named: "text"),
          agent: any(named: "agent"),
          model: any(named: "model"),
          variant: any(named: "variant"),
          fastMode: any(named: "fastMode"),
          command: any(named: "command"),
          commandSource: any(named: "commandSource"),
          computer: any(named: "computer"),
        ),
      ).thenAnswer((invocation) async {
        if (invocation.namedArguments[#text] == "first") {
          firstSendStarted.complete();
          await allowFirstSendToComplete.future;
        }
        return ApiResponse<void>.success(null);
      });

      final cubit = buildCubit();
      addTearDown(cubit.close);
      await _awaitLoaded(cubit);

      unawaited(
        cubit.sendMessage(
          attachments: const [],
          text: "first",
          command: null,
          inputMode: ComposerInputMode.typed,
        ),
      );
      await firstSendStarted.future;
      await cubit.sendMessage(
        attachments: const [],
        text: "second",
        command: null,
        inputMode: ComposerInputMode.typed,
      );
      cubit.selectAgent("reviewer");

      allowFirstSendToComplete.complete();
      await _awaitQueuedMessages(cubit, isEmpty);
      await pumpEventQueue();

      verify(
        () => mockSourceRepository.sendMessage(
          promptId: "prompt-1",
          attachments: const [],
          sessionId: sessionId,
          text: "second",
          agent: "coder",
          model: const PromptModel(providerID: "anthropic", modelID: "claude-3-5-sonnet"),
          variant: const SessionVariant(id: "xhigh"),
          fastMode: false,
          command: null,
          commandSource: null,
          computer: any(named: "computer"),
        ),
      ).called(1);
    });

    test("a waiting message stays with its computer, and goes out once that one is back", () async {
      ConnectionStatus on(String bridgeId) => ConnectionStatus.connected(
        config: ServerConnectionConfig(relayUrl: "fake.example.com", authToken: null, bridgeId: bridgeId),
        health: testHealthResponse(),
      );
      void move(ConnectionStatus status) {
        when(() => mockConnectionService.currentStatus).thenReturn(status);
        connectionStatus.add(status);
      }

      final sentFor = <String?>[];
      when(
        () => mockSourceRepository.sendMessage(
          computer: any(named: "computer"),
          promptId: any(named: "promptId"),
          attachments: any(named: "attachments"),
          sessionId: any(named: "sessionId"),
          text: any(named: "text"),
          agent: any(named: "agent"),
          model: any(named: "model"),
          variant: any(named: "variant"),
          fastMode: any(named: "fastMode"),
          command: any(named: "command"),
          commandSource: any(named: "commandSource"),
        ),
      ).thenAnswer((call) async {
        final computer = call.namedArguments[#computer];
        if (computer is OnlyComputer) sentFor.add(computer.bridgeId);
        return ApiResponse.success(null);
      });
      move(on("a"));
      final cubit = buildCubit();
      addTearDown(cubit.close);
      await _awaitLoaded(cubit);
      move(
        const ConnectionStatus.connectionLost(
          config: ServerConnectionConfig(relayUrl: "fake.example.com", authToken: null, bridgeId: "a"),
        ),
      );
      await cubit.sendMessage(
        attachments: const [],
        text: "fixture",
        command: null,
        inputMode: ComposerInputMode.typed,
      );

      // Another computer does not know the chat.
      final found = await mockSessionRepository.getSession(sessionId: sessionId);
      when(
        () => mockSessionRepository.getSession(sessionId: sessionId),
      ).thenAnswer((_) async => ApiResponse.error(ApiError.generic()));
      move(on("b"));
      await pumpEventQueue();
      expect(sentFor, isEmpty);
      final waiting = cubit.state;
      expect(waiting is SessionDetailLoaded && waiting.queuedMessages.isNotEmpty, isTrue);

      when(() => mockSessionRepository.getSession(sessionId: sessionId)).thenAnswer((_) async => found);
      move(on("a"));
      await _awaitQueuedMessages(cubit, isEmpty);
      await pumpEventQueue();
      expect(sentFor, ["a"]);

      // The same computer, registered again under a new id.
      move(on("a2"));
      mockConnectionService.emitDataMayBeStale();
      await pumpEventQueue();
      expect(cubit.computer.bridgeId, "a2");
    });

    blocTest<SessionDetailCubit, SessionDetailState>(
      "multiple queued messages drain sequentially on reconnection",
      build: buildCubit,
      act: (cubit) async {
        await _awaitLoaded(cubit);

        // Simulate disconnection.
        when(() => mockConnectionService.currentStatus).thenReturn(
          const ConnectionStatus.connectionLost(
            config: ServerConnectionConfig(relayUrl: "fake.example.com", authToken: null, bridgeId: null),
          ),
        );

        // Queue two messages while disconnected.
        await cubit.sendMessage(
          attachments: const [],
          text: "first",
          command: null,
          inputMode: ComposerInputMode.typed,
        );
        await cubit.sendMessage(
          attachments: const [],
          text: "second",
          command: null,
          inputMode: ComposerInputMode.typed,
        );

        // Simulate reconnection.
        when(() => mockConnectionService.currentStatus).thenReturn(
          ConnectionStatus.connected(
            config: const ServerConnectionConfig(relayUrl: "fake.example.com", authToken: null, bridgeId: null),
            health: testHealthResponse(),
          ),
        );
        connectionStatus.add(
          ConnectionStatus.connected(
            config: const ServerConnectionConfig(relayUrl: "fake.example.com", authToken: null, bridgeId: null),
            health: testHealthResponse(),
          ),
        );

        // Wait for both messages to drain via self-chaining.
        await _awaitQueuedMessages(cubit, isEmpty);
      },
      verify: (_) {
        verify(
          () => mockSourceRepository.sendMessage(
            promptId: any(named: "promptId"),
            attachments: const [],
            sessionId: sessionId,
            text: "first",
            agent: any(named: "agent"),
            model: any(named: "model"),
            variant: any(named: "variant"),
            fastMode: any(named: "fastMode"),
            command: null,
            commandSource: any(named: "commandSource"),
            computer: any(named: "computer"),
          ),
        ).called(1);
        verify(
          () => mockSourceRepository.sendMessage(
            promptId: any(named: "promptId"),
            attachments: const [],
            sessionId: sessionId,
            text: "second",
            agent: any(named: "agent"),
            model: any(named: "model"),
            variant: any(named: "variant"),
            fastMode: any(named: "fastMode"),
            command: null,
            commandSource: any(named: "commandSource"),
            computer: any(named: "computer"),
          ),
        ).called(1);
      },
    );

    blocTest<SessionDetailCubit, SessionDetailState>(
      "a queued message that fails after reconnect is held for Retry",
      build: () {
        // Make sendMessage always fail — it is only called during drain,
        // not during initial load, so this is safe.
        when(
          () => mockSourceRepository.sendMessage(
            promptId: any(named: "promptId"),
            attachments: const [],
            sessionId: any(named: "sessionId"),
            text: any(named: "text"),
            agent: any(named: "agent"),
            model: any(named: "model"),
            variant: any(named: "variant"),
            fastMode: any(named: "fastMode"),
            command: null,
            commandSource: any(named: "commandSource"),
            computer: any(named: "computer"),
          ),
        ).thenAnswer((_) async => ApiResponse.error(ApiError.generic()));

        return buildCubit();
      },
      act: (cubit) async {
        await _awaitLoaded(cubit);

        // Simulate disconnection.
        when(() => mockConnectionService.currentStatus).thenReturn(
          const ConnectionStatus.connectionLost(
            config: ServerConnectionConfig(relayUrl: "fake.example.com", authToken: null, bridgeId: null),
          ),
        );

        // Queue a message.
        await cubit.sendMessage(
          attachments: const [],
          text: "will fail",
          command: null,
          inputMode: ComposerInputMode.typed,
        );

        // Simulate reconnection — triggers drain, but send will fail.
        when(() => mockConnectionService.currentStatus).thenReturn(
          ConnectionStatus.connected(
            config: const ServerConnectionConfig(relayUrl: "fake.example.com", authToken: null, bridgeId: null),
            health: testHealthResponse(),
          ),
        );
        connectionStatus.add(
          ConnectionStatus.connected(
            config: const ServerConnectionConfig(relayUrl: "fake.example.com", authToken: null, bridgeId: null),
            health: testHealthResponse(),
          ),
        );
        await awaitState(
          cubit: cubit,
          predicate: (state) =>
              state is SessionDetailLoaded &&
              _failedOf(state: state)?.displayText == "will fail" &&
              _sendingOf(state: state) == null,
          description: "failed queued message held",
        );
      },
      expect: () => [
        // Initial load.
        isA<SessionDetailLoaded>(),
        // Message queued.
        isA<SessionDetailLoaded>().having(
          (state) => state.queuedMessages.map((message) => message.displayText).toList(),
          "queuedMessages",
          ["will fail"],
        ),
        _sendingSubmission("will fail"),
        // Held after the failure on the reconnected connection.
        _failedSubmission("will fail"),
      ],
      verify: (_) {
        verify(
          () => mockSourceRepository.sendMessage(
            promptId: any(named: "promptId"),
            attachments: const [],
            sessionId: sessionId,
            text: "will fail",
            agent: any(named: "agent"),
            model: any(named: "model"),
            variant: any(named: "variant"),
            fastMode: any(named: "fastMode"),
            command: null,
            commandSource: any(named: "commandSource"),
            computer: any(named: "computer"),
          ),
        ).called(1);
      },
    );

    group("interrupted turn", () {
      const prompt = MessageWithParts(
        info: Message.user(
          invocation: null,
          handoff: null,
          id: "prompt",
          sessionID: sessionId,
          agent: null,
          time: null,
          promptId: null,
        ),
        parts: [MessagePart.text(id: "prompt-text", sessionID: sessionId, messageID: "prompt", text: "Build it")],
      );
      const error = MessageWithParts(
        info: Message.error(
          id: "error",
          sessionID: sessionId,
          agent: null,
          modelID: null,
          providerID: null,
          errorName: "api_error",
          errorMessage: "API Error: Connection closed mid-response.",
          time: null,
        ),
        parts: [],
      );
      SessionInterruption interruption({required bool unacknowledged}) =>
          SessionInterruption(afterMessageId: "prompt", unacknowledged: unacknowledged);

      void stubTranscript({
        required SessionInterruption? cutOff,
        List<MessageWithParts> later = const [],
      }) {
        stubSessionRepositoryGetSession(
          repository: mockSessionRepository,
          sessionId: sessionId,
          session: testSession(id: sessionId).copyWith(interruption: cutOff),
        );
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
              messages: [prompt, ...later],
              nextCursor: null,
              userMessagesBefore: null,
              promptBefore: null,
              replayedPromptDefaults: null,
              awaitingHarnessSync: false,
              cannotContinueMessage: null,
            ),
          ),
        );
      }

      dynamic continueSend({String text = SessionDetailCubit.continueInterruptedTurnPrompt}) =>
          mockSourceRepository.sendMessage(
            promptId: any(named: "promptId"),
            sessionId: sessionId,
            text: text,
            attachments: any(named: "attachments"),
            agent: any(named: "agent"),
            model: any(named: "model"),
            variant: any(named: "variant"),
            fastMode: any(named: "fastMode"),
            command: null,
            commandSource: any(named: "commandSource"),
            computer: any(named: "computer"),
          );

      test("a turn cut off before any reply ends under its prompt and Continue sends the prompt", () async {
        stubTranscript(cutOff: interruption(unacknowledged: false));
        final cubit = buildCubit();
        addTearDown(cubit.close);
        final state = await awaitState(
          cubit: cubit,
          predicate: (state) => state is SessionDetailLoaded,
          description: "loaded",
        );

        expect(
          (state as SessionDetailLoaded).interruptedTurn,
          const InterruptedTurnView.shown(
            afterMessageId: "prompt",
            lineAfterMessageId: "prompt",
            supersededStoppedIds: <String>{},
            continueRefusal: null,
          ),
        );
        expect(await cubit.continueTurn(afterMessageId: "prompt"), isNull);
        verify(continueSend).called(1);
      });

      test("Continue under a failed turn sends its prompt once, however often it is tapped", () async {
        stubTranscript(
          cutOff: null,
          later: [error],
        );
        final cubit = buildCubit();
        addTearDown(cubit.close);
        await _awaitLoaded(cubit);

        final answers = await Future.wait([
          for (var tap = 0; tap < 2; tap++) cubit.continueTurn(afterMessageId: "error"),
        ]);
        expect(answers, [null, TurnContinueRefusal.promptPending]);
        verify(() => continueSend(text: "Continue where you stopped.")).called(1);
      });

      test("a stale Continue of an earlier turn never continues the newer failed one", () async {
        stubTranscript(
          cutOff: interruption(unacknowledged: false),
          later: [
            const MessageWithParts(
              info: Message.user(
                invocation: null,
                handoff: null,
                id: "later-prompt",
                sessionID: sessionId,
                agent: null,
                time: null,
                promptId: null,
              ),
              parts: [
                MessagePart.text(id: "later-text", sessionID: sessionId, messageID: "later-prompt", text: "Go on"),
              ],
            ),
            error,
          ],
        );
        final cubit = buildCubit();
        addTearDown(cubit.close);
        await _awaitLoaded(cubit);

        expect(await cubit.continueTurn(afterMessageId: "prompt"), TurnContinueRefusal.laterTurn);
        expect(await cubit.continueTurn(afterMessageId: "older-error"), TurnContinueRefusal.noTurnToContinue);
        verifyNever(continueSend);
        verifyNever(() => continueSend(text: SessionDetailCubit.continueFailedTurnPrompt));

        expect(await cubit.continueTurn(afterMessageId: "error"), isNull);
        verify(() => continueSend(text: SessionDetailCubit.continueFailedTurnPrompt)).called(1);
      });

      test("Continue sends nothing without an interrupted turn", () async {
        stubTranscript(cutOff: null);
        final cubit = buildCubit();
        addTearDown(cubit.close);
        await _awaitLoaded(cubit);

        expect(await cubit.continueTurn(afterMessageId: "prompt"), TurnContinueRefusal.noTurnToContinue);
        verifyNever(continueSend);
      });

      test("an interruption arriving while the session is open declares the view again", () async {
        stubTranscript(cutOff: null);
        final viewingService = stubbedSessionViewingService();
        final cubit = buildCubit(sessionViewingService: viewingService);
        addTearDown(cubit.close);
        await _awaitLoaded(cubit);
        clearInteractions(viewingService);

        final unacknowledged = testSession(id: sessionId).copyWith(interruption: interruption(unacknowledged: true));
        sessionEvents.add(SesoriSessionUpdated(info: unacknowledged));
        await awaitState(
          cubit: cubit,
          predicate: (state) => state is SessionDetailLoaded && state.session.interruption != null,
          description: "interruption arrived",
        );
        verify(() => viewingService.setViewingSession(sessionId)).called(1);

        // Another update of the same interruption, and its acknowledgement,
        // declare nothing more.
        sessionEvents
          ..add(SesoriSessionUpdated(info: unacknowledged.copyWith(title: "Renamed")))
          ..add(
            SesoriSessionUpdated(
              info: unacknowledged.copyWith(title: "Renamed", interruption: interruption(unacknowledged: false)),
            ),
          );
        await awaitState(
          cubit: cubit,
          predicate: (state) => state is SessionDetailLoaded && !(state.session.interruption?.unacknowledged ?? true),
          description: "interruption acknowledged",
        );
        verifyNever(() => viewingService.setViewingSession(any()));
      });
    });

    group("viewing declaration", () {
      test("declares the view once the transcript loads and clears it on close", () async {
        final viewingService = stubbedSessionViewingService();
        final cubit = buildCubit(sessionViewingService: viewingService);
        await _awaitLoaded(cubit);

        verify(() => viewingService.setViewingSession(sessionId)).called(1);

        await cubit.close();
        verify(() => viewingService.clearViewingSession(sessionId)).called(1);
      });

      test("a failed load never declares the view", () async {
        when(
          () => mockSourceRepository.getMessages(
            computer: any(named: "computer"),
            sessionId: sessionId,
            limit: any(named: "limit"),
            before: any(named: "before"),
            storedOnly: any(named: "storedOnly"),
          ),
        ).thenAnswer((_) async => ApiResponse.error(ApiError.generic()));
        final viewingService = stubbedSessionViewingService();
        final cubit = buildCubit(sessionViewingService: viewingService);
        addTearDown(cubit.close);
        await awaitState(
          cubit: cubit,
          predicate: (state) => state is SessionDetailFailed,
          description: "failed session load",
        );

        verifyNever(() => viewingService.setViewingSession(any()));
      });

      test("a stale reconnect refreshes AND re-asserts the view", () async {
        final viewingService = stubbedSessionViewingService();
        when(() => mockConnectionService.currentStatus).thenReturn(
          const ConnectionStatus.connectionLost(
            config: ServerConnectionConfig(relayUrl: "fake.example.com", authToken: null, bridgeId: null),
          ),
        );
        final cubit = buildCubit(sessionViewingService: viewingService);
        addTearDown(cubit.close);
        await Future<void>.delayed(Duration.zero);
        clearInteractions(viewingService);
        final viewReasserted = Completer<void>();
        when(() => viewingService.setViewingSession(sessionId)).thenAnswer((_) {
          viewReasserted.complete();
        });

        // Stale signal arrives while disconnected — the refresh is deferred.
        mockConnectionService.emitDataMayBeStale();
        final staleSignalDelivered = Future<void>.delayed(Duration.zero);
        await staleSignalDelivered;
        verifyNever(() => viewingService.setViewingSession(any()));

        // Reconnect: the bridge released this connection's view on the drop,
        // so the deferred refresh must re-declare it once it renders.
        when(() => mockConnectionService.currentStatus).thenReturn(
          const ConnectionStatus.connected(
            config: ServerConnectionConfig(relayUrl: "fake.example.com", authToken: null, bridgeId: null),
            health: HealthResponse(healthy: true, version: "1", filesystemAccessDegraded: false),
          ),
        );
        connectionStatus.add(
          ConnectionStatus.connected(
            config: const ServerConnectionConfig(relayUrl: "fake.example.com", authToken: null, bridgeId: null),
            health: testHealthResponse(),
          ),
        );
        await viewReasserted.future;

        verify(() => viewingService.setViewingSession(sessionId)).called(1);
      });

      test("a blocked chat still re-asserts the view its resume released", () async {
        // The blocked transcript stays on screen, so its refresh being a no-op
        // must not leave the chat undeclared and marking its own updates unread.
        final viewingService = stubbedSessionViewingService();
        final lifecycle = MockLifecycleSource();
        final snapshots = BehaviorSubject<PluginManagementLoadResult>.seeded(
          managementFixture(pluginId: "plugin-1", setup: PluginSetupState.ready, runtime: PluginRuntimeState.dormant),
        );
        addTearDown(snapshots.close);
        final management = MockPluginManagementService();
        when(() => management.snapshots).thenAnswer((_) => snapshots);
        when(management.refresh).thenAnswer((_) async {});
        when(() => mockConnectionService.currentStatus).thenReturn(
          const ConnectionStatus.connected(
            config: ServerConnectionConfig(relayUrl: "fake.example.com", authToken: null, bridgeId: null),
            health: HealthResponse(healthy: true, version: "1", filesystemAccessDegraded: false),
          ),
        );
        final cubit = buildCubit(
          sessionViewingService: viewingService,
          lifecycleSource: lifecycle,
          pluginManagementService: management,
        );
        addTearDown(cubit.close);
        await _awaitLoaded(cubit);

        snapshots.add(
          managementFixture(
            pluginId: "plugin-1",
            setup: PluginSetupState.authenticationRequired,
            runtime: PluginRuntimeState.blocked,
          ),
        );
        await awaitState(
          cubit: cubit,
          predicate: (state) => state is SessionDetailLoaded && !state.interaction.canInteract,
          description: "blocked while loaded",
        );
        clearInteractions(viewingService);

        // Backgrounding released the bridge-side view; the resume refresh has
        // nothing to fetch while blocked, but must still re-declare it.
        lifecycle.emitState(LifecycleState.paused);
        lifecycle.emitState(LifecycleState.resumed);
        // The blocked refresh never sets isRefreshing, so let it settle instead.
        for (var turn = 0; turn < 5; turn++) {
          await Future<void>.delayed(Duration.zero);
        }

        verify(() => viewingService.setViewingSession(sessionId)).called(1);
      });

      test("resume refreshes and re-asserts the view only after the refresh renders", () async {
        final viewingService = stubbedSessionViewingService();
        final lifecycle = MockLifecycleSource();
        when(() => mockConnectionService.currentStatus).thenReturn(
          const ConnectionStatus.connected(
            config: ServerConnectionConfig(relayUrl: "fake.example.com", authToken: null, bridgeId: null),
            health: HealthResponse(healthy: true, version: "1", filesystemAccessDegraded: false),
          ),
        );
        final cubit = buildCubit(sessionViewingService: viewingService, lifecycleSource: lifecycle);
        addTearDown(cubit.close);
        await _awaitLoaded(cubit);
        clearInteractions(viewingService);

        lifecycle.emitState(LifecycleState.paused);
        lifecycle.emitState(LifecycleState.resumed);
        await awaitState(
          cubit: cubit,
          predicate: (state) => state is SessionDetailLoaded && state.isRefreshing,
          description: "resume refresh started",
        );
        await _awaitNotRefreshing(cubit);

        // The post-resume silent refresh completed and re-declared the view.
        verify(() => viewingService.setViewingSession(sessionId)).called(1);
        verify(
          () => mockSourceRepository.getMessages(
            computer: any(named: "computer"),
            sessionId: sessionId,
            limit: any(named: "limit"),
            before: any(named: "before"),
            storedOnly: any(named: "storedOnly"),
          ),
        ).called(greaterThanOrEqualTo(1));
      });
    });
  });
}

Matcher _queuedSubmission(String text) => isA<SessionDetailLoaded>()
    .having(
      (state) => state.queuedMessages.map((message) => message.displayText).toList(),
      "queuedMessages",
      [text],
    )
    .having((state) => _sendingOf(state: state), "sendingSubmission", isNull);

Matcher _sendingSubmission(String text) => isA<SessionDetailLoaded>()
    .having((state) => state.queuedMessages, "queuedMessages", isEmpty)
    .having((state) => _sendingOf(state: state)?.displayText, "sendingSubmission", text);

Matcher _failedSubmission(String text) => isA<SessionDetailLoaded>()
    .having((state) => state.queuedMessages, "queuedMessages", isEmpty)
    .having((state) => _sendingOf(state: state), "sendingSubmission", isNull)
    .having((state) => _failedOf(state: state)?.displayText, "failedSubmission", text);

final Matcher _noPendingSubmission = isA<SessionDetailLoaded>()
    .having((state) => state.queuedMessages, "queuedMessages", isEmpty)
    .having((state) => _sendingOf(state: state), "sendingSubmission", isNull);

void _stubPromptAttachmentCapability({
  required MockPluginRepository repository,
  required String pluginId,
  required bool supportsPromptAttachments,
  required bool supportsFileUploads,
  bool namesCommandInvocations = false,
}) {
  when(() => repository.listPlugins()).thenAnswer(
    (_) async => ApiResponse.success(
      PluginDiscoverySnapshot(
        bridgeId: "bridge-test",
        supportsSessionOptions: true,
        supportsFileUploads: supportsFileUploads,
        supportsSideQuestions: false,
        plugins: [
          PluginMetadata(
            id: pluginId,
            displayName: "Test Plugin",
            isDefault: true,
            state: PluginLifecycleState.ready,
            actionHint: null,
            failureBlock: null,
            mcpScopes: null,
            supportsPromptAttachments: supportsPromptAttachments,
            failureReason: null,
            namesCommandInvocations: namesCommandInvocations,
          ),
        ],
      ),
    ),
  );
}

Future<void> _awaitLoaded(SessionDetailCubit cubit) async {
  await awaitState(
    cubit: cubit,
    predicate: (state) => state is SessionDetailLoaded,
    description: "SessionDetailLoaded",
  );
}

Future<void> _awaitQueuedMessages(SessionDetailCubit cubit, Matcher matcher) async {
  await awaitState(
    cubit: cubit,
    predicate: (state) => state is SessionDetailLoaded && matcher.matches(state.queuedMessages, <Object, Object>{}),
    description: "queued messages matching $matcher",
  );
}

Future<void> _awaitNotRefreshing(SessionDetailCubit cubit) async {
  await awaitState(
    cubit: cubit,
    predicate: (state) => state is SessionDetailLoaded && !state.isRefreshing,
    description: "non-refreshing SessionDetailLoaded",
  );
}

/// How the reload a Check setup starts from the unavailable shell resolves.
enum _ShellCheckSetup() {
  loads,
  staysBlocked,
  losesConnection,
}

final class _FixedClock(final DateTime Function() _now) implements ClockProvider {
  @override
  DateTime call() => _now();
}

ProviderListResponse _fastModeProviders({required FastModeSupport fastMode}) => ProviderListResponse(
  connectedOnly: false,
  items: [
    ProviderInfo(
      id: "anthropic",
      name: "Anthropic",
      defaultModelID: "claude-3-5-sonnet",
      models: {
        "claude-3-5-sonnet": ProviderModel(
          fastMode: fastMode,
          id: "claude-3-5-sonnet",
          providerID: "anthropic",
          name: "Claude 3.5 Sonnet",
          variants: const ["xhigh"],
          defaultVariant: null,
          family: null,
          releaseDate: null,
        ),
      },
    ),
  ],
);

void _stubAllDefaults(
  MockSessionRepository sourceRepository,
  MockSessionRepository promptSourceRepository,
  MockConnectionService connectionService, {
  required MockSessionApi optionsApi,
  required String sessionId,
  required MockNotificationCanceller notificationCanceller,
  required BehaviorSubject<SesoriSessionEvent> sessionEvents,
  required BehaviorSubject<SseEvent> globalEvents,
  required BehaviorSubject<ConnectionStatus> connectionStatus,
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
          messages: [testMessageWithParts()],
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
    (_) => Future<ApiResponse<Agents>>.value(
      ApiResponse.success(Agents(agents: [testAgentInfo()])),
    ),
  );
  when(
    () => optionsApi.listProviders(
      projectId: any(named: "projectId"),
      pluginId: any(named: "pluginId"),
    ),
  ).thenAnswer(
    (_) => Future<ApiResponse<ProviderListResponse>>.value(
      ApiResponse.success(testProviderListResponse()),
    ),
  );
  when(
    () => optionsApi.listCommands(
      projectId: any(named: "projectId"),
      pluginId: any(named: "pluginId"),
    ),
  ).thenAnswer(
    (_) => Future<ApiResponse<CommandListResponse>>.value(
      ApiResponse.success(const CommandListResponse(items: <CommandInfo>[])),
    ),
  );

  when(
    () => connectionService.sessionEvents(sessionId),
  ).thenAnswer((_) => sessionEvents.stream);
  when(
    () => connectionService.events,
  ).thenAnswer((_) => globalEvents.stream);
  when(
    () => connectionService.currentStatus,
  ).thenReturn(
    ConnectionStatus.connected(
      config: const ServerConnectionConfig(relayUrl: "fake.example.com", authToken: null, bridgeId: null),
      health: testHealthResponse(),
    ),
  );
  when(
    () => connectionService.status,
  ).thenAnswer((_) => connectionStatus);

  when(
    () => notificationCanceller.cancelForSession(
      sessionId: any(named: "sessionId"),
    ),
  ).thenAnswer((_) async {});

  when(
    () => promptSourceRepository.sendMessage(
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
  ).thenAnswer((_) async => ApiResponse<void>.success(null));
  when(
    () => sourceRepository.abortSession(
      computer: any(named: "computer"),
      sessionId: any(named: "sessionId"),
      subAgents: any(named: "subAgents"),
    ),
  ).thenAnswer((_) async => ApiResponse.success(false));
  when(
    () => sourceRepository.replyToQuestion(
      computer: any(named: "computer"),
      requestId: any(named: "requestId"),
      sessionId: any(named: "sessionId"),
      answers: any(named: "answers"),
    ),
  ).thenAnswer((_) async => ApiResponse<void>.success(null));
  when(
    () => sourceRepository.rejectQuestion(
      computer: any(named: "computer"),
      requestId: any(named: "requestId"),
      sessionId: any(named: "sessionId"),
    ),
  ).thenAnswer((_) async => ApiResponse<void>.success(null));
}

QueuedSessionSubmission? _sendingOf({required SessionDetailLoaded state}) => switch (state.localSend) {
  LocalSendSending(:final submission) => submission,
  LocalSendIdle() || LocalSendFailed() => null,
};

QueuedSessionSubmission? _failedOf({required SessionDetailLoaded state}) => switch (state.localSend) {
  LocalSendFailed(:final submission) => submission,
  LocalSendIdle() || LocalSendSending() => null,
};
