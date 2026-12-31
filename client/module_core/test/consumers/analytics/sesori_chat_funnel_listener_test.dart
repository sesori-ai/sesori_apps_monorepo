import "dart:async";

import "package:mocktail/mocktail.dart";
import "package:rxdart/rxdart.dart";
import "package:sesori_dart_core/src/capabilities/server_connection/models/connection_status.dart";
import "package:sesori_dart_core/src/capabilities/server_connection/models/sse_event.dart";
import "package:sesori_dart_core/src/capabilities/server_connection/server_connection_config.dart";
import "package:sesori_dart_core/src/consumers/analytics/sesori_chat_funnel_listener.dart";
import "package:sesori_dart_core/src/cubits/session_detail/session_detail_cubit.dart";
import "package:sesori_dart_core/src/cubits/session_detail/session_detail_state.dart";
import "package:sesori_dart_core/src/foundation/models/product_analytics/attribution_event.dart";
import "package:sesori_dart_core/src/foundation/models/product_analytics/product_analytics_event.dart";
import "package:sesori_dart_core/src/foundation/models/side_question_availability.dart";
import "package:sesori_dart_core/src/repositories/attribution_repository.dart";
import "package:sesori_dart_core/src/repositories/models/analytics_delivery_result.dart";
import "package:sesori_dart_core/src/repositories/sesori_funnel_store.dart";
import "package:sesori_dart_core/src/repositories/session_repository.dart";
import "package:sesori_dart_core/src/services/models/product_analytics_state.dart";
import "package:sesori_dart_core/src/services/models/sesori_computer_state.dart";
import "package:sesori_dart_core/src/services/product_analytics_service.dart";
import "package:sesori_dart_core/src/services/queued_prompt_take_back_service.dart";
import "package:sesori_dart_core/src/services/sesori_funnel_analytics_service.dart";
import "package:sesori_dart_core/src/services/sesori_profile_service.dart";
import "package:sesori_dart_core/src/services/session_abort_service.dart";
import "package:sesori_dart_core/src/services/session_approval_service.dart";
import "package:sesori_dart_core/src/services/session_auto_continuation_service.dart";
import "package:sesori_dart_core/src/services/session_detail_load_service.dart";
import "package:sesori_dart_core/src/services/session_interaction_calculator.dart";
import "package:sesori_shared/sesori_shared.dart";
import "package:test/test.dart";

import "../../helpers/test_helpers.dart";

const _sessionId = "sesori-chat";
const _promptId = "sent-from-here";

class _MockProductAnalyticsService() extends Mock implements ProductAnalyticsService;

class _MockSesoriProfileService() extends Mock implements SesoriProfileService;

class _MockFunnelSessionRepository() extends Mock implements SessionRepository;

class _FakeAttributionRepository() extends Fake implements AttributionRepository {
  final List<AttributionEvent> events = [];

  @override
  bool get isReady => true;

  @override
  Future<AnalyticsDeliveryResult> logEvent({required AttributionEvent event}) async {
    events.add(event);
    return AnalyticsDeliveryResult.acceptedBySdk;
  }
}

class _FakeStore() extends Fake implements SesoriFunnelStore {
  final Set<SesoriFunnelMilestone> reported = {};

  @override
  Future<bool> isReported({required SesoriFunnelMilestone milestone}) async => reported.contains(milestone);

  @override
  Future<void> markReported({required SesoriFunnelMilestone milestone}) async => reported.add(milestone);

  @override
  Future<Set<String>> sentChatPromptIds() async => {_promptId};
}

/// A reconnect mid-turn: the prompt this installation sent, and the start of
/// Sesori's reply, as Claude Code sends it, with no completion time.
final _partialTurn = [_prompt, _replyStart];

/// The prompt this installation sent, not yet answered.
final _promptOnly = [_prompt];

const _prompt = MessageWithParts(
  info: Message.user(
    id: "u",
    sessionID: _sessionId,
    agent: null,
    time: null,
    promptId: _promptId,
    invocation: null,
    handoff: null,
  ),
  parts: [MessagePart.text(id: "up", sessionID: _sessionId, messageID: "u", text: "Hi")],
);

const _replyStart = MessageWithParts(
  info: Message.assistant(
    id: "a",
    sessionID: _sessionId,
    agent: null,
    modelID: null,
    providerID: null,
    sender: MessageSender.agent,
    time: MessageTime(created: 1, completed: null),
    notice: null,
  ),
  parts: [MessagePart.text(id: "ap", sessionID: _sessionId, messageID: "a", text: "Let me")],
);

void main() {
  setUpAll(() {
    registerAllFallbackValues();
    registerFallbackValue(NotificationCategory.aiInteraction);
    registerFallbackValue(PermissionReply.once);
    registerFallbackValue(
      const ProductAnalyticsEvent.sesoriFunnelStep(milestone: SesoriFunnelMilestone.firstMessageSent),
    );
    registerFallbackValue(DateTime.utc(2026));
  });

  const firstReply = ProductAnalyticsEvent.sesoriFunnelStep(milestone: SesoriFunnelMilestone.firstReplyReceived);

  test("counts no reply on a reconnect whose status read failed, and one once the chat goes idle", () async {
    final harness = await _Harness.load(messages: _partialTurn, statuses: null);
    // The page shows an unknown status as idle, which says nothing about the turn.
    expect(harness.loaded.sessionStatus, isNull);
    expect(harness.loaded.shownSessionStatus, isA<SessionStatusIdle>());
    expect(harness.logged, isEmpty);
    expect(harness.attribution.events, isEmpty);

    await harness.liveStatus(const SessionStatus.idle());
    expect(harness.logged, [firstReply]);
    expect(harness.attribution.events, [AttributionEvent.sesoriFirstReply]);
  });

  test("keeps a live busy status over a refresh whose idle read came first", () async {
    final harness = await _Harness.load(messages: _promptOnly, statuses: const {});
    final refresh = harness.startRefresh();
    await harness.liveStatus(const SessionStatus.busy(since: null));
    refresh.complete(_Harness.loadedResult(messages: _partialTurn, statuses: const {}));
    await pumpEventQueue();
    expect(harness.loaded.sessionStatus, isA<SessionStatusBusy>());
    expect(harness.logged, isEmpty);
    expect(harness.attribution.events, isEmpty);

    await harness.liveStatus(const SessionStatus.idle());
    expect(harness.logged, [firstReply]);
    expect(harness.attribution.events, [AttributionEvent.sesoriFirstReply]);
  });

  test("keeps a live idle status over a refresh whose read failed, and counts the reply it brings", () async {
    final harness = await _Harness.load(messages: _promptOnly, statuses: null);
    final refresh = harness.startRefresh();
    await harness.liveStatus(const SessionStatus.idle());
    expect(harness.logged, isEmpty);

    refresh.complete(_Harness.loadedResult(messages: _partialTurn, statuses: null));
    await pumpEventQueue();
    expect(harness.loaded.sessionStatus, isA<SessionStatusIdle>());
    expect(harness.logged, [firstReply]);
    expect(harness.attribution.events, [AttributionEvent.sesoriFirstReply]);
  });
}

/// Sesori's chat page with its real cubit, funnel listener and funnel
/// service, over a load service the test answers.
class _Harness({
  required final SessionDetailCubit cubit,
  required final StreamController<SesoriSessionEvent> sessionEvents,
  required final MockSessionDetailLoadService loadService,
  required final List<ProductAnalyticsEvent> logged,
  required final _FakeAttributionRepository attribution,
}) {
  SessionDetailLoaded get loaded => switch (cubit.state) {
    final SessionDetailLoaded loaded => loaded,
    final other => throw StateError("Expected a loaded page, got $other"),
  };

  static SessionDetailLoadResult loadedResult({
    required List<MessageWithParts> messages,
    required Map<String, SessionStatus>? statuses,
  }) => SessionDetailLoadResult.loaded(
    snapshot: SessionDetailSnapshot(
      areOptionsStale: false,
      bridgeQueuedPrompts: const [],
      pluginId: "claude",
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
      statuses: statuses,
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
    ),
  );

  /// Opens the page on [messages], with [statuses] from its status read
  /// (null when the read failed).
  static Future<_Harness> load({
    required List<MessageWithParts> messages,
    required Map<String, SessionStatus>? statuses,
  }) async {
    // Funnel analytics, active, with Sesori's chat loaded.
    final analytics = _MockProductAnalyticsService();
    final profiles = _MockSesoriProfileService();
    final funnelSessions = _MockFunnelSessionRepository();
    final attribution = _FakeAttributionRepository();
    final logged = <ProductAnalyticsEvent>[];
    const active = ProductAnalyticsState(
      preference: ProductAnalyticsPreferenceUnknown(),
      synchronization: ProductAnalyticsSynchronized(),
      availability: ProductAnalyticsActive(),
    );
    const profile = SesoriProfileSummary(
      id: "work",
      name: "work",
      pluginId: "claude",
      openCount: 0,
      agentCount: 0,
      skillCount: 0,
      hasCompletedAgentWork: false,
      orchestrator: SesoriOrchestratorSummary(
        agentId: "sesori",
        projectId: "global",
        sessionNumber: 1,
        sessionId: _sessionId,
      ),
    );
    final computer = BehaviorSubject<SesoriComputerState>.seeded(
      const SesoriComputerState.ready(
        bridgeId: "laptop",
        sesori: SesoriState(profiles: [profile], eligibleHarnesses: []),
        openProfile: profile,
      ),
    );
    final analyticsState = BehaviorSubject<ProductAnalyticsState>.seeded(active);
    addTearDown(computer.close);
    addTearDown(analyticsState.close);
    when(() => profiles.computer).thenAnswer((_) => computer);
    when(() => funnelSessions.acceptedMessages).thenAnswer((_) => const Stream.empty());
    when(() => analytics.stateStream).thenAnswer((_) => analyticsState);
    when(() => analytics.state).thenReturn(active);
    when(
      () => analytics.logEvent(
        event: any(named: "event"),
        occurredAtUtc: any(named: "occurredAtUtc"),
      ),
    ).thenAnswer((invocation) async {
      logged.add(invocation.namedArguments[#event] as ProductAnalyticsEvent);
      return AnalyticsDeliveryResult.acceptedBySdk;
    });
    final funnel = SesoriFunnelAnalyticsService(
      attributionRepository: attribution,
      analyticsService: analytics,
      profileService: profiles,
      sessionRepository: funnelSessions,
      store: _FakeStore(),
    )..start();
    addTearDown(funnel.dispose);

    final loadService = MockSessionDetailLoadService();
    final sessionRepository = MockSessionRepository();
    final connectionService = MockConnectionService();
    final notificationCanceller = MockNotificationCanceller();
    final sessionEvents = StreamController<SesoriSessionEvent>.broadcast();
    final globalEvents = StreamController<SseEvent>.broadcast();
    final connectionStatus = BehaviorSubject<ConnectionStatus>.seeded(
      const ConnectionStatus.connected(
        config: ServerConnectionConfig(relayUrl: "relay.example.com", authToken: "token", bridgeId: null),
        health: HealthResponse(healthy: true, version: "0.1.200", filesystemAccessDegraded: false),
      ),
    );
    addTearDown(sessionEvents.close);
    addTearDown(globalEvents.close);
    addTearDown(connectionStatus.close);
    when(() => connectionService.sessionEvents(_sessionId)).thenAnswer((_) => sessionEvents.stream);
    when(() => connectionService.events).thenAnswer((_) => globalEvents.stream);
    when(() => connectionService.status).thenAnswer((_) => connectionStatus);
    when(() => connectionService.currentStatus).thenAnswer((_) => connectionStatus.value);
    when(
      () => notificationCanceller.cancelForSession(sessionId: any(named: "sessionId")),
    ).thenAnswer((_) async {});
    stubSessionRepositoryGetSession(repository: sessionRepository, sessionId: _sessionId);
    when(
      () => loadService.load(
        session: any(named: "session"),
        projectId: any(named: "projectId"),
      ),
    ).thenAnswer((_) async => loadedResult(messages: messages, statuses: statuses));
    final cubit = SessionDetailCubit(
      connectionService,
      pluginManagementService: stubbedPluginManagementService(),
      interactionCalculator: const SessionInteractionCalculator(),
      loadService: loadService,
      sessionAbortService: SessionAbortService(repository: sessionRepository),
      takeBackService: QueuedPromptTakeBackService(
        sessionRepository: sessionRepository,
        composerDraftRepository: inMemoryComposerDraftRepository(),
      ),
      autoContinuationService: SessionAutoContinuationService(repository: sessionRepository),
      approvalService: SessionApprovalService(repository: sessionRepository),
      promptDispatcher: sessionRepository,
      permissionRepository: MockPermissionRepository(),
      sessionViewingService: stubbedSessionViewingService(),
      lifecycleSource: FakeLifecycleSource(),
      composerDraftRepository: inMemoryComposerDraftRepository(),
      productAnalyticsService: stubbedProductAnalyticsService(),
      feedbackPromptService: FakeFeedbackPromptService(),
      sessionId: _sessionId,
      projectId: "global",
      notificationCanceller: notificationCanceller,
      failureReporter: MockFailureReporter(),
      bridgeSettingsService: stubbedBridgeSettingsService(),
      sseEventTracker: MockSseEventTracker(),
      fileReferenceOpenService: MockFileReferenceOpenService(),
      composerRestore: MockMessageComposerRestoreService(),
      agentsService: stubbedSesoriAgentsService(),
      sessionLaunchService: inMemorySessionLaunchService(launchRepository: inMemorySessionLaunchRepository()),
    );
    addTearDown(cubit.close);
    final listener = SesoriChatFunnelListener(sessionDetailCubit: cubit, funnelService: funnel);
    addTearDown(listener.dispose);

    await awaitState(
      cubit: cubit,
      predicate: (state) => state is SessionDetailLoaded,
      description: "SessionDetailLoaded",
    );
    await pumpEventQueue();
    return _Harness(
      cubit: cubit,
      sessionEvents: sessionEvents,
      loadService: loadService,
      logged: logged,
      attribution: attribution,
    );
  }

  /// Has the bridge refresh the history, and holds the refresh's read until
  /// the returned completer completes.
  Completer<SessionDetailLoadResult> startRefresh() {
    final read = Completer<SessionDetailLoadResult>();
    when(
      () => loadService.reload(
        session: any(named: "session"),
        projectId: any(named: "projectId"),
      ),
    ).thenAnswer((_) => read.future);
    sessionEvents.add(const SesoriSessionHistoryRefreshed(sessionID: _sessionId));
    return read;
  }

  Future<void> liveStatus(SessionStatus status) async {
    sessionEvents.add(SesoriSessionStatus(sessionID: _sessionId, status: status));
    await pumpEventQueue();
  }
}
