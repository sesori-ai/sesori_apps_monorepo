import "dart:async";

import "package:sesori_bridge/src/api/database/daos/accepted_prompts_dao.dart";
import "package:sesori_bridge/src/api/database/daos/scheduled_task_dao.dart";
import "package:sesori_bridge/src/api/database/daos/session_dao.dart";
import "package:sesori_bridge/src/api/database/database.dart";
import "package:sesori_bridge/src/api/database/tables/session_table.dart";
import "package:sesori_bridge/src/repositories/accepted_prompts_repository.dart";
import "package:sesori_bridge/src/repositories/external_action_repository.dart";
import "package:sesori_bridge/src/repositories/form_repository.dart";
import "package:sesori_bridge/src/repositories/mappers/deliverable_prompt_part_mapper.dart";
import "package:sesori_bridge/src/repositories/mappers/plugin_command_mapper.dart";
import "package:sesori_bridge/src/repositories/mappers/plugin_message_mapper.dart";
import "package:sesori_bridge/src/repositories/mappers/plugin_session_status_mapper.dart";
import "package:sesori_bridge/src/repositories/mappers/plugin_to_shared_mapping.dart";
import "package:sesori_bridge/src/repositories/mappers/stored_session_mapper.dart";
import "package:sesori_bridge/src/repositories/models/deliverable_prompt_part.dart";
import "package:sesori_bridge/src/repositories/models/prompt_acceptance.dart";
import "package:sesori_bridge/src/repositories/models/session_abort_result.dart";
import "package:sesori_bridge/src/repositories/models/session_compaction_result.dart";
import "package:sesori_bridge/src/repositories/models/session_operation.dart";
import "package:sesori_bridge/src/repositories/models/session_page_cursor.dart";
import "package:sesori_bridge/src/repositories/models/session_quietness.dart";
import "package:sesori_bridge/src/repositories/models/session_readiness.dart";
import "package:sesori_bridge/src/repositories/models/side_question_ask_result.dart";
import "package:sesori_bridge/src/repositories/models/stored_session.dart";
import "package:sesori_bridge/src/repositories/pending_interaction_support.dart";
import "package:sesori_bridge/src/repositories/scheduled_task_repository.dart";
import "package:sesori_bridge/src/repositories/session_repository.dart";
import "package:sesori_bridge/src/repositories/session_unseen_calculator.dart";
import "package:sesori_bridge/src/repositories/session_unseen_repository.dart";
import "package:sesori_bridge/src/repositories/trackers/prompt_stamp.dart";
import "package:sesori_bridge/src/routing/request_handler.dart";
import "package:sesori_bridge/src/runtime/plugin_runtime.dart" show HarnessSessionHistoryStore;
import "package:sesori_bridge/src/services/archived_session_validator.dart";
import "package:sesori_bridge/src/services/pending_interaction_service.dart";
import "package:sesori_bridge/src/services/scheduled_task_agent_service.dart";
import "package:sesori_bridge/src/services/session_operation_dispatcher.dart";
import "package:sesori_bridge/src/services/session_prompt_service.dart";
import "package:sesori_bridge/src/services/session_unseen_service.dart";
import "package:sesori_bridge/src/services/session_view_tracker.dart";
import "package:sesori_plugin_interface/sesori_plugin_interface.dart";
import "package:sesori_shared/sesori_shared.dart" as shared show PermissionReply;
import "package:sesori_shared/sesori_shared.dart" hide PermissionReply;
import "package:test/test.dart" show addTearDown;

import "../../helpers/fake_filesystem_api.dart";
import "../../helpers/fake_git_cli_api.dart";
import "../../helpers/fake_left_behind_processes.dart";
import "../../helpers/fake_session_options_service.dart";
import "../../helpers/fake_waiting_prompts.dart";
import "../../helpers/fakes/fake_bridge_plugin.dart";
import "../../helpers/plugin_runtime_test_support.dart";
import "../../helpers/sesori_roster_test_support.dart";
import "../../helpers/session_continuation_test_support.dart";
import "../../helpers/test_chat_history.dart";
import "../../helpers/test_database.dart";

export "../../helpers/fakes/fake_bridge_plugin.dart";
export "../../helpers/fakes/fake_repository_fakes.dart";

/// Builds a real [SessionPromptService] on [repository] for handler tests.
SessionPromptService buildTestSessionPromptService(
  SessionRepository repository, {
  required FakeLeftBehindProcesses leftBehind,
}) {
  final database = createTestDatabase();
  addTearDown(database.close);
  final dispatcher = SessionOperationDispatcher(sessionRepository: repository);
  final service = SessionPromptService(
    waitingPrompts: createTestWaitingPromptService(sessions: repository),
    leftBehindProcesses: leftBehind,
    sesoriAgents: const FakeSesoriAgents(),
    continuations: const EmptySessionContinuations(),
    mutations: const UnusedContinuationMutations(),
    views: const PassThroughSessionViews(),
    sessionRepository: repository,
    acceptedPromptsRepository: AcceptedPromptsRepository(dao: AcceptedPromptsDao(database: database)),
    dispatcher: dispatcher,
    archivedSessionValidator: ArchivedSessionValidator(sessionRepository: repository),
    sessionOptionsService: FakeSessionOptionsService(),
    promptPartDelivery: testPromptPartDeliveryService(uploadsRoot: "/uploads"),
    chatHistory: createTestChatHistory().service,
    scheduledTasks: ScheduledTaskRepository(dao: ScheduledTaskDao(database: database)),
  );
  addTearDown(dispatcher.dispose);
  addTearDown(service.dispose);
  return service;
}

/// Builds a real [SessionUnseenService] backed by [db] for handler/router tests.
SessionUnseenService buildTestSessionUnseenService(AppDatabase db, BridgePluginApi plugin) {
  const calculator = SessionUnseenCalculator();
  return SessionUnseenService(
    unseenRepository: SessionUnseenRepository(
      sessionDao: db.sessionDao,
      calculator: calculator,
    ),
    projectRepository: singlePluginProjectRepository(
      gitCliApi: FakeGitCliApi(),
      projectsDao: db.projectsDao,
      sessionDao: db.sessionDao,
      unseenCalculator: calculator,
      filesystemApi: FakeFilesystemApi(),
    ),
    viewTracker: SessionViewTracker(),
    mutations: const UnusedContinuationMutations(),
    now: () => DateTime.now().millisecondsSinceEpoch,
  );
}

({PendingInteractionService service, SessionOperationDispatcher dispatcher}) buildTestPendingInteractionService({
  required AppDatabase database,
  required BridgePluginApi plugin,
}) {
  final sessionRepository = singlePluginSessionRepository(
    plugin: plugin,
    sessionDao: database.sessionDao,
    projectsDao: database.projectsDao,
    unseenCalculator: const SessionUnseenCalculator(),
  );
  final dispatcher = SessionOperationDispatcher(sessionRepository: sessionRepository);
  return (
    dispatcher: dispatcher,
    service: PendingInteractionService(
      formRepository: FormRepository(
        runtime: createTestPluginRuntime(plugins: [plugin]),
        pendingSupport: PendingInteractionSupport(sessionDao: database.sessionDao),
      ),
      externalActionRepository: ExternalActionRepository(
        runtime: createTestPluginRuntime(plugins: [plugin]),
        pendingSupport: PendingInteractionSupport(sessionDao: database.sessionDao),
      ),
      permissionRepository: singlePluginPermissionRepository(
        plugin: plugin,
        sessionDao: database.sessionDao,
      ),
      questionRepository: singlePluginQuestionRepository(
        plugin: plugin,
        sessionDao: database.sessionDao,
      ),
      dispatcher: dispatcher,
      archivedSessionValidator: ArchivedSessionValidator(sessionRepository: sessionRepository),
    ),
  );
}

/// Convenience factory for [RelayRequest] instances in tests.
RelayRequest makeRequest(
  String method,
  String path, {
  Map<String, String> headers = const {},
  String? body,
}) => RelayMessage.request(
  id: "test-id",
  method: method,
  path: path,
  headers: headers,
  body: body,
) as RelayRequest;

extension RequestHandlerTestMatching on RequestHandlerBase {
  bool canHandle(RelayRequest request) {
    final method = HttpMethod.parseExternal(rawMethod: request.method);
    if (method == null) return false;
    return matches(requestMethod: method, target: Uri.parse(request.path));
  }

  RequestTargetParams extractParams(RelayRequest request) => extractTargetParams(target: Uri.parse(request.path));

  Future<RelayResponse> routeForTest(RelayRequest request) async {
    final targetParams = extractTargetParams(target: Uri.parse(request.path));
    return await routeInternal(request: request, targetParams: targetParams);
  }
}

/// Hand-written fake [SessionDao] for testing.
class FakeSessionDao() {
  final Map<String, SessionDto> _sessions = {};

  /// Set up a session in the fake database.
  void setSession(SessionDto session) {
    _sessions[session.sessionId] = session;
  }

  Future<Map<String, SessionDto>> getSessionsByIds({required List<String> sessionIds}) async {
    final result = <String, SessionDto>{};
    for (final id in sessionIds) {
      if (_sessions[id] case final session?) {
        result[id] = session;
      }
    }
    return result;
  }

  Future<void> insertSession({
    required String sessionId,
    required String backendSessionId,
    required String projectId,
    required bool isDedicated,
    required int createdAt,
    required String? worktreePath,
    required String? baseBranch,
    required String? baseCommit,
    required String? lastAgent,
    required AgentModel? lastAgentModel,
    required String pluginId,
  }) async {
    _sessions[sessionId] = SessionDto(
      accountId: null,
      fastMode: false,
      sessionId: sessionId,
      backendSessionId: backendSessionId,
      projectId: projectId,
      parentSessionId: null,
      directory: worktreePath ?? projectId,
      worktreePath: worktreePath,
      branchName: null,
      isDedicated: isDedicated,
      archivedAt: null,
      baseBranch: baseBranch,
      baseCommit: baseCommit,
      lastAgent: lastAgent,
      lastAgentModel: lastAgentModel,
      createdAt: createdAt,
      updatedAt: createdAt,
      projectionUpdatedAt: createdAt,
      lastActivityAt: null,
      lastSeenAt: null,
      lastUserMessageAt: null,
      pluginId: pluginId,
      title: null,
      catalogTitle: null,
      approvalOverride: null,
      pinOrder: null,
      forkedFromSessionId: null,
      forkedFromTitle: null,
      scheduledTaskId: null,
    );
  }

  Future<SessionDto?> getSession({required String sessionId}) async => _sessions[sessionId];

  Future<void> setArchived({
    required String sessionId,
    required int archivedAt,
    required int updatedAt,
    required int projectionUpdatedAt,
  }) async {
    if (_sessions[sessionId] case final session?) {
      _sessions[sessionId] = session.copyWith(archivedAt: archivedAt);
    }
  }

  Future<void> deleteSession({required String sessionId}) async {
    _sessions.remove(sessionId);
  }
}

DeletedSessionSubtree _deletedSession(String sessionId) => (
  session: _deletedSessionInfo(sessionId),
  sessionIds: [sessionId],
  projectId: "project-1",
  worktreePath: null,
  workEnded: Future.value(),
);

Session _deletedSessionInfo(String sessionId) => Session(
  approvalOverride: null,
  autoContinuation: null,
  branchName: null,
  id: sessionId,
  pluginId: "fake",
  projectID: "",
  directory: "",
  parentID: null,
  title: null,
  time: null,
  promptDefaults: null,
  lastUserActivityAt: null,
  pinOrder: null,
  scheduledTask: null,
  interruption: null,
  forkedFrom: null,
  accountId: null,
);

Future<void> recordSessionBinding({
  required AppDatabase database,
  required String sessionId,
  required String backendSessionId,
  required String pluginId,
  required String projectId,
  required String? parentSessionId,
}) async {
  await database.projectsDao.insertProjectsIfMissing(projectIds: [projectId]);
  if (parentSessionId == null) {
    await database.sessionDao.insertSession(
      fastMode: false,
      sessionId: sessionId,
      backendSessionId: backendSessionId,
      projectId: projectId,
      isDedicated: false,
      createdAt: 1,
      worktreePath: null,
      baseBranch: null,
      baseCommit: null,
      lastAgent: null,
      lastAgentModel: null,
      pluginId: pluginId,
    );
    return;
  }
  await database.sessionDao.insertObservedChild(
    sessionId: sessionId,
    backendSessionId: backendSessionId,
    projectId: projectId,
    parentSessionId: parentSessionId,
    directory: projectId,
    catalogTitle: null,
    archivedAt: null,
    createdAt: 1,
    updatedAt: 1,
    projectionUpdatedAt: 1,
    pluginId: pluginId,
  );
}

Session _sharedSessionFromPlugin(PluginSession session, String pluginId) {
  return Session(
    approvalOverride: null,
    autoContinuation: null,
    branchName: null,
    id: session.id,
    pluginId: pluginId,
    projectID: session.projectID,
    directory: session.directory,
    parentID: session.parentID,
    title: session.title,
    time: switch (session.time) {
      PluginSessionTime(:final created, :final updated, :final archived) => SessionTime(
        created: created,
        updated: updated,
        archived: archived,
      ),
      null => null,
    },
    promptDefaults: null,
    lastUserActivityAt: null,
    pinOrder: null,
    scheduledTask: null,
    interruption: null,
    forkedFrom: null,
    accountId: null,
  );
}

/// Test-friendly [SessionRepository] that delegates to a [FakeBridgePlugin]
/// and [FakeSessionDao], so handler tests can configure plugin/DAO behaviour
/// without needing real implementations.
class FakeSessionRepository({
  required final FakeBridgePlugin _plugin,
  FakeSessionDao? sessionDao,
  final AppDatabase? _persistenceDatabase,
}) implements SessionRepository {
  @override
  Future<List<PluginRestartWork>> restartImpacts() async => const [];

  @override
  Set<String> get activePluginIds => const {};

  @override
  Future<Map<String, List<String?>>> commandsAStopEnds({required String pluginId}) async => const {};

  @override
  Future<List<StoppedSubAgent>> stoppedSubAgents({
    required String pluginId,
    required Set<String> sessionIds,
  }) async => const [];

  @override
  bool mayHavePrompt({required String sessionId, required String promptId}) => false;

  @override
  Future<List<HarnessSessionHistoryStore>> sessionHistoryStores() async => const [];

  @override
  Future<List<String>> getRecentRootDirectories({required Set<String> excludedSessionIds, required int limit}) =>
      throw UnimplementedError("No handler lists the first run's folders");

  @override
  AutoContinuationAvailability quotaReportingAvailability({required String pluginId}) =>
      AutoContinuationAvailability.unavailable;

  @override
  bool inlineImagesSupported({required String pluginId}) => true;

  @override
  Future<bool> historyConflatesModels({
    required String pluginId,
    required String modelId,
    required String otherModelId,
  }) => _plugin.historyConflatesModels(modelId: modelId, otherModelId: otherModelId);

  /// Whether the plugin declares Sesori's own tools.
  bool sesoriTools = false;

  @override
  bool sesoriToolsSupported({required String pluginId}) => sesoriTools;

  @override
  bool connectsSesoriToolsAtStart({required String pluginId}) => false;

  @override
  bool replaysHistoryDuringTurn({required String pluginId}) => true;

  @override
  Future<String?> historyMessageId({required String sessionId, required String promptId}) async => null;

  @override
  bool modelLimitCovers({required String pluginId, required String? limitedModel, required String? modelId}) => true;

  @override
  bool isPluginEligible({required String pluginId}) => eligiblePluginIds.contains(pluginId);

  @override
  Future<bool> inlineImagesSupportedForSession({required String sessionId}) async => true;

  @override
  Future<String> reserveSessionId() async => "ses_reserved";

  @override
  Future<SessionReadiness> getSessionReadiness({required String sessionId}) async => SessionReadiness.unavailable;

  /// What [compactSession] answers, and the sessions it was asked for.
  SessionCompactionResult compactionResult = SessionCompactionResult.unsupported;
  final List<String> compacted = [];

  @override
  Future<SessionCompactionResult> compactSession({required String sessionId, required String promptId}) async {
    compacted.add(sessionId);
    return compactionResult;
  }

  Duration? promptCacheLife;

  @override
  Future<Duration?> getPromptCacheLife({required String sessionId}) async => promptCacheLife;

  @override
  Stream<SessionBindingsCommitted> get bindingCommits => const Stream.empty();

  @override
  Future<List<QueuedSessionPrompt>> getQueuedPrompts({required String sessionId}) async =>
      (await _plugin.getQueuedPrompts(sessionId: sessionId)).toSharedQueuedPrompts();

  @override
  Future<SideQuestionAskResult> askSideQuestion({
    required String sessionId,
    required String question,
    required List<PluginSideExchange> history,
  }) async => const SideQuestionRefused(reason: SideQuestionRefusal.harnessUnsupported);

  @override
  Future<bool> cancelQueuedPrompt({required String sessionId, required String promptId}) =>
      _plugin.cancelQueuedPrompt(sessionId: sessionId, promptId: promptId);

  @override
  int captureProjectionTimestamp() => DateTime.now().millisecondsSinceEpoch;

  @override
  Future<Set<String>> getStoredSessionIdsForPlugin({required String pluginId}) async => const {};

  @override
  Future<void> dispose() async {}

  final FakeSessionDao _sessionDao = sessionDao ?? FakeSessionDao();
  int getSessionsCallCount = 0;
  ({String projectId, int? start, int? limit})? lastGetSessionsArgs;
  String? projectPathResult;
  Set<String> eligiblePluginIds = {"fake"};
  Object? publicationError;

  @override
  Future<SessionFamilyScope> resolveSessionFamily({
    required String sessionId,
    required SessionOperation operation,
  }) async => (rootSessionId: sessionId, pluginId: _plugin.id);

  @override
  Future<int?> readBackendActivity({required StoredSession session}) async => null;

  @override
  Future<({String? agent, AgentModel? model, bool Function() isCurrent})?> readBackendSelection({
    required String sessionId,
  }) async => null;

  @override
  Future<PluginSessionRelease> releaseSessionProcess({required String sessionId}) =>
      _plugin.releaseSession(sessionId: sessionId);

  @override
  Future<void> startSessionProcess({required String sessionId}) async {
    if (_plugin case final McpManagementPluginApi management) {
      await management.startSessionProcess(accountId: null, sessionId: sessionId);
    }
  }

  @override
  Future<SessionMessagesSnapshot> getSessionMessages({required String sessionId}) async {
    final pluginMessages = await _plugin.getSessionMessages(sessionId);
    return (
      messages: pluginMessages.toSharedMessageWithParts(sessionId: sessionId),
      promptDefaults: pluginMessages.latestPromptDefaults(),
    );
  }

  /// Recorded setSessionTitleIfStored calls (sessionId → title).
  final List<({String sessionId, String? title})> recordedTitles = [];

  @override
  Future<bool> setSessionTitleIfStored({required String sessionId, required String? title}) async {
    recordedTitles.add((sessionId: sessionId, title: title));
    return true;
  }

  @override
  Future<Session?> setApprovalOverride({
    required String sessionId,
    required SessionApprovalMode? approvalOverride,
  }) async => null;

  @override
  Future<Session?> setAccount({
    required String sessionId,
    required String? accountId,
    required Future<void> Function()? alongside,
  }) async => null;

  @override
  Future<Session?> setPinned({required String sessionId, required bool pinned}) async => null;

  @override
  Future<List<Session>?> movePin({required String sessionId, required String? afterSessionId}) async => null;

  @override
  Future<SessionApprovalMode?> resolveApprovalOverride({
    required String sessionId,
    required bool Function({required String sessionId}) alwaysYolo,
  }) async => null;

  @override
  Future<bool> hasYoloApprovalOverride() async => false;

  @override
  Future<Session?> setGeneratedSessionTitleIfAbsent({required String sessionId, required String title}) async {
    final stored = await _sessionDao.getSession(sessionId: sessionId);
    if (stored == null || stored.title != null) return null;
    return Session(
      approvalOverride: null,
      autoContinuation: null,
      branchName: stored.branchName,
      id: stored.sessionId,
      pluginId: stored.pluginId,
      projectID: stored.projectId,
      directory: stored.directory,
      parentID: stored.parentSessionId,
      title: title,
      time: SessionTime(created: stored.createdAt, updated: stored.updatedAt, archived: stored.archivedAt),
      promptDefaults: null,
      lastUserActivityAt: stored.lastUserMessageAt,
      pinOrder: null,
      scheduledTask: null,
      interruption: null,
      forkedFrom: null,
      accountId: null,
    );
  }

  @override
  Future<DeletedSessionSubtree> deleteSession({required String sessionId}) async => _deletedSession(sessionId);

  @override
  Future<bool> isSessionTombstoned({required String sessionId}) async => false;

  @override
  Future<bool> isBackendSessionTombstoned({required String pluginId, required String backendSessionId}) async => false;

  @override
  Future<List<String>> get persistedSessionCleanupPluginIds async => const [];

  @override
  Future<Set<String>> getTombstonedBackendSessionIdsForCleanup({required String pluginId}) async => const {};

  @override
  Future<void> deletePersistedSession({required String pluginId, required String backendSessionId}) async {}

  @override
  Future<List<ProjectActivitySummary>> getProjectActivitySummaries({bool includeArchived = false}) async => [
    for (final summary in _plugin.getActiveSessionsSummary())
      ProjectActivitySummary(
        id: summary.id,
        activeSessions: [
          for (final active in summary.activeSessions)
            ActiveSession(
              sending: null,
              id: active.id,
              mainAgentRunning: active.mainAgentRunning,
              awaitingInput: active.awaitingInput,
              isRetrying: active.isRetrying,
              childSessionIds: active.childSessionIds,
              lastUserActivityAt: null,
              updatedAt: null,
            ),
        ],
      ),
  ];

  @override
  Future<List<ProjectActivitySummary>> markAwaitingInput({
    required List<ProjectActivitySummary> projects,
    required Set<String> rootSessionIds,
  }) async => projects;

  @override
  Future<bool> isSessionRunning({required String sessionId}) async => false;

  @override
  Future<bool> sessionHasWork({required String sessionId}) async => false;

  /// What [stopBackgroundCommand] answers, and the commands it was asked to stop.
  StopBackgroundCommandResponse stopBackgroundCommandResponse = const StopBackgroundCommandResponse.stopped();
  final List<({String sessionId, String commandId})> stoppedBackgroundCommands = [];

  @override
  Future<StopBackgroundCommandResponse> stopBackgroundCommand({
    required String sessionId,
    required String commandId,
  }) async {
    stoppedBackgroundCommands.add((sessionId: sessionId, commandId: commandId));
    return stopBackgroundCommandResponse;
  }

  /// Quietness by session id; a session absent here reads as quiet.
  final Map<String, SessionQuietness> quietness = {};

  @override
  Future<SessionQuietness> getSessionQuietness({required String sessionId}) async =>
      quietness[sessionId] ?? SessionQuietness.quiet;

  /// Newest first, per task, for archiving old scheduled runs.
  final Map<String, List<String>> archivableScheduledRunSessionIds = {};

  @override
  Future<List<String>> listArchivableScheduledRunSessionIds({required String taskId}) async =>
      archivableScheduledRunSessionIds[taskId] ?? const [];

  @override
  Future<Session> createSession({
    required String reservedSessionId,
    required String pluginId,
    required String projectId,
    required String directory,
    required String? parentSessionId,
    required List<DeliverablePromptPart> parts,
    required String? userVisibleText,
    required SessionVariant? variant,
    required bool fastMode,
    required String? agent,
    required PromptModel? model,
    required bool isDedicated,
    required String? worktreePath,
    required String? baseBranch,
    required String? baseCommit,
    required String? lastAgent,
    required AgentModel? lastAgentModel,
    required ScheduledRunSessionLink? scheduledRun,
    required String? accountId,
    required Future<void> Function({required String sessionId})? completeInTransaction,
    required PluginPromptOrigin origin,
  }) async => const Session(
    approvalOverride: null,
    autoContinuation: null,
    branchName: null,
    id: "",
    pluginId: "fake",
    projectID: "",
    directory: "",
    parentID: null,
    title: null,
    time: null,
    promptDefaults: null,
    lastUserActivityAt: null,
    pinOrder: null,
    scheduledTask: null,
    interruption: null,
    forkedFrom: null,
    accountId: null,
  );

  SessionPage sessionPage = (
    items: const <Session>[],
    nextCursor: null,
    counts: const SessionPageCounts(all: 0, allFolded: 0, running: 0, unread: 0),
    runningIds: const <String>{},
  );
  ({
    SessionPageMode mode,
    bool pinnedFirst,
    String? projectId,
    String? query,
    SessionPageFilter filter,
    SessionPageCursor? cursor,
    int limit,
    Set<String> recurringTaskIds,
  })?
  lastSessionPageArgs;

  @override
  Future<SessionPage> getSessionPage({
    required SessionPageMode mode,
    required bool pinnedFirst,
    required String? projectId,
    required String? query,
    required SessionPageFilter filter,
    required SessionPageCursor? cursor,
    required int limit,
    required Set<String> recurringTaskIds,
  }) async {
    lastSessionPageArgs = (
      mode: mode,
      pinnedFirst: pinnedFirst,
      projectId: projectId,
      query: query,
      filter: filter,
      cursor: cursor,
      limit: limit,
      recurringTaskIds: recurringTaskIds,
    );
    return sessionPage;
  }

  @override
  Future<List<Session>> getSessionsForProject({
    required String projectId,
    required int? start,
    required int? limit,
  }) async {
    getSessionsCallCount++;
    lastGetSessionsArgs = (projectId: projectId, start: start, limit: limit);
    final pluginSessions = await _plugin.getSessions(projectId: projectId);
    final sessions = pluginSessions.map((session) => _sharedSessionFromPlugin(session, _plugin.id)).toList();
    final sessionIds = sessions.map((s) => s.id).toList();
    final dbSessions = await _sessionDao.getSessionsByIds(sessionIds: sessionIds);
    final mergedSessions = sessions.map((session) {
      final dbSession = dbSessions[session.id];
      if (dbSession != null) {
        final currentTime = session.time;
        final mergedTime = currentTime != null
            ? currentTime.copyWith(archived: dbSession.archivedAt)
            : SessionTime(created: 0, updated: 0, archived: dbSession.archivedAt);
        return session.copyWith(
          time: mergedTime,
          hasWorktree: dbSession.worktreePath != null,
        );
      }
      return session;
    }).toList();
    final database = _persistenceDatabase;
    if (database != null) {
      if (publicationError case final error?) throw error;
      await database.transaction(() async {
        await database.projectsDao.insertProjectsIfMissing(projectIds: [projectId]);
        await database.sessionDao.insertSessionsIfMissing(
          pluginId: _plugin.id,
          sessions: [
            for (final session in mergedSessions)
              (
                sessionId: session.id,
                backendSessionId: session.id,
                projectId: projectId,
                directory: session.directory,
                createdAt: session.time?.created ?? DateTime.now().millisecondsSinceEpoch,
                archivedAt: session.time?.archived,
              ),
          ],
        );
      });
    }
    return mergedSessions;
  }

  @override
  Future<List<Session>> getChildSessions({required String sessionId}) async {
    final pluginSessions = await _plugin.getChildSessions(sessionId);
    return pluginSessions.map((session) => _sharedSessionFromPlugin(session, _plugin.id)).toList();
  }

  @override
  Future<List<String>> getSessionSubtreeIds({required String sessionId}) async {
    final stored = await _sessionDao.getSession(sessionId: sessionId);
    return stored == null ? const [] : [sessionId];
  }

  @override
  Future<Set<String>> getExistingSessionIds({required Set<String> sessionIds}) async {
    final rows = await _sessionDao.getSessionsByIds(sessionIds: sessionIds.toList(growable: false));
    return rows.keys.toSet();
  }

  @override
  Future<Set<String>> getArchivedSessionIds({required Set<String> sessionIds}) async {
    final rows = await _sessionDao.getSessionsByIds(sessionIds: sessionIds.toList(growable: false));
    return {
      for (final entry in rows.entries)
        if (entry.value.archivedAt != null) entry.key,
    };
  }

  @override
  Future<Set<String>> getOtherActiveSessionIdsSharing({
    required String sessionId,
    required String projectId,
    required String worktreePath,
  }) async => const {};

  @override
  Future<bool> hasOtherSessionsNamingWorktree({
    required String sessionId,
    required String projectId,
    required String worktreePath,
  }) async => false;

  @override
  Future<void> recordWorktreeBranch({
    required String projectId,
    required String worktreePath,
    required String? branchName,
  }) async {}

  @override
  Future<String?> getProjectPath({required String projectId}) async => projectPathResult;

  @override
  Future<StoredSession?> getStoredSession({required String sessionId}) async {
    return (await _sessionDao.getSession(sessionId: sessionId))?.toStoredSession();
  }

  @override
  Future<String?> getSessionTitle({required String sessionId}) async {
    final row = await _sessionDao.getSession(sessionId: sessionId);
    return row?.title ?? row?.catalogTitle;
  }

  @override
  Future<StoredSession?> getStoredSessionByBackendId({
    required String pluginId,
    required String backendSessionId,
  }) async => null;

  @override
  Future<Map<String, String>> getSessionIdsByBackendIds({
    required String pluginId,
    required List<String> backendSessionIds,
  }) async => const {};

  @override
  Future<Session?> recordSessionCompletion({
    required String sessionId,
    required String pluginId,
    required int generation,
    required int completedAt,
  }) async => null;

  @override
  Future<StoredSession?> updateObservedSessionProjection({
    required String pluginId,
    required int generation,
    required Session observed,
    required bool updateCatalogTitle,
    required int projectionUpdatedAt,
  }) async => await getStoredSessionByBackendId(pluginId: pluginId, backendSessionId: observed.id);

  @override
  Future<StoredSession?> insertObservedChild({
    required String pluginId,
    required int generation,
    required Session observed,
    required StoredSession parent,
    required int projectionUpdatedAt,
  }) async => null;

  @override
  Future<StoredSession> requireStoredSession({
    required String sessionId,
    required SessionOperation operation,
  }) async {
    final stored = await getStoredSession(sessionId: sessionId);
    if (stored == null) {
      throw PluginOperationException.notFound(
        operation: operation.name,
        message: "session $sessionId was not found",
      );
    }
    return stored;
  }

  @override
  Future<StoredSession> requireRoutableStoredSession({
    required String sessionId,
    required SessionOperation operation,
  }) async {
    final stored = await requireStoredSession(sessionId: sessionId, operation: operation);
    await ensurePluginRoutable(pluginId: stored.pluginId, operation: operation);
    return stored;
  }

  @override
  Future<Session?> getCatalogSession({required String sessionId}) async => null;

  @override
  bool isPluginActive({required String pluginId}) => pluginId == _plugin.id;

  @override
  Future<Map<String, SessionStatus>> getPluginSessionStatuses({required String pluginId}) async =>
      (await getSessionStatuses()).statuses;

  @override
  Future<DateTime?> newestTurnFinishedAt({required String sessionId}) async => null;

  @override
  Future<SessionStatusResponse> getSessionStatuses() async {
    final statuses = await _plugin.getSessionStatuses();
    return SessionStatusResponse(
      statuses: {
        for (final entry in statuses.entries)
          if (await _sessionDao.getSession(sessionId: entry.key) case final stored?)
            stored.sessionId: entry.value.toSharedSessionStatus(),
      },
    );
  }

  @override
  Future<SessionStatus?> getSessionStatus({required String sessionId}) async {
    final stored = await _sessionDao.getSession(sessionId: sessionId);
    if (stored == null) return null;
    return (await _plugin.getSessionStatuses())[stored.backendSessionId]?.toSharedSessionStatus();
  }

  @override
  SessionStatus stampLiveStatus({required String sessionId, required SessionStatus status}) => status;

  @override
  void markSessionIdle({required String sessionId}) {}

  @override
  Message stampLiveMessage({required Message message}) => message;

  @override
  Message stampNotSentRequest({required Message message}) => message;

  @override
  void holdRequest({required String sessionId, required QueuedSessionPrompt request}) {}

  @override
  void listKeptPrompts({required String sessionId, required List<QueuedSessionPrompt> prompts}) {}

  @override
  void releaseRequest({required String sessionId}) {}

  @override
  void markHandoffNotSent({required String sessionId, required String promptId}) {}

  @override
  void markRequestNotSent({
    required String sessionId,
    required String messageId,
    required MessageHandoffNotSent notSent,
  }) {}

  @override
  List<QueuedSessionPrompt> stampQueuedPrompts({
    required String sessionId,
    required List<QueuedSessionPrompt> prompts,
  }) => prompts;

  @override
  Future<void> ensurePluginRoutable({required String pluginId, required SessionOperation operation}) async {
    if (pluginId == _plugin.id) return;
    throw PluginOperationException(
      operation: operation.name,
      statusCode: 503,
      message: "plugin $pluginId is not running",
    );
  }

  @override
  Future<void> archiveStoredSession({
    required String sessionId,
    required int archivedAt,
  }) async {}

  @override
  Future<SessionPromptDefaults?> updatePromptDefaults({
    required String sessionId,
    required String? agent,
    required AgentModel? agentModel,
  }) async => SessionPromptDefaults(agent: agent, model: agentModel);

  @override
  Future<void> updateRequestedPromptDefaults({
    required String sessionId,
    required String? agent,
    required AgentModel? agentModel,
    required bool fastMode,
  }) async {}

  @override
  Future<({String pluginId, String projectId})?> findSessionOptionsScope({required String sessionId}) async => null;

  @override
  Future<SessionAbortResult> abortSession({
    required String sessionId,
    required SessionAbortSubAgentPolicy subAgents,
    required bool subAgentsResumable,
    required bool useAtomicStop,
  }) async {
    final result = await _plugin.abortSession(
      sessionId: sessionId,
      subAgents: subAgents.toPlugin(),
      useAtomicStop: useAtomicStop,
      knownSubAgentSessionIds: const {},
    );
    return switch (result) {
      PluginAbortAccepted(:final workKept, :final subAgentsHandled) => SessionAborted(
        workKept: workKept,
        subAgentsHandled: subAgentsHandled,
      ),
      final PluginAbortRejectedSubAgentsRunning rejection => SessionAbortRejected(rejection: rejection.toShared()),
      PluginAbortNotPerformed(:final reason) => SessionAbortNotPerformed(
        refusal: SessionAbortNotPerformedRefusal(reason: reason.toShared()),
      ),
    };
  }

  @override
  Future<void> notifySessionArchived({required String sessionId}) async {}

  @override
  Future<PromptAcceptance> sendCommand({
    required String promptId,
    required String sessionId,
    required String command,
    required String arguments,
    required String? userVisibleArguments,
    required PluginPromptOrigin origin,
    required SessionVariant? variant,
    required bool fastMode,
    required String? agent,
    required PromptModel? model,
    required CommandSource? commandSource,
    required PluginPromptHold? hold,
  }) async {
    await _plugin.sendCommand(
      accountId: null,
      origin: origin,
      fastMode: fastMode,
      promptId: "prompt-1",
      sessionId: sessionId,
      command: command,
      arguments: arguments,
      userVisibleArguments: userVisibleArguments,
      variant: _toPluginVariant(variant),
      agent: agent,
      model: switch (model) {
        PromptModel(:final providerID, :final modelID) => (providerID: providerID, modelID: modelID),
        null => null,
      },
    );
    return const PromptAcceptance(reachesAgent: null);
  }

  @override
  Future<CommandListResponse> getCommands({required String? projectId, required String pluginId}) async {
    final normalizedProjectId = projectId?.trim();
    final commands = await _plugin.getCommands(
      projectId: normalizedProjectId == null || normalizedProjectId.isEmpty ? null : normalizedProjectId,
    );
    return CommandListResponse(
      items: commands.map((command) => command.toSharedCommandInfo()).toList(growable: false),
    );
  }

  @override
  Future<PromptAcceptance> sendPrompt({
    required String promptId,
    required String sessionId,
    required List<DeliverablePromptPart> parts,
    required SessionVariant? variant,
    required bool fastMode,
    required String? agent,
    required PromptModel? model,
    required BridgePromptMark? mark,
    required PluginPromptOrigin origin,
    required PluginPromptHold? hold,
  }) async {
    await _plugin.sendPrompt(
      accountId: null,
      origin: origin,
      fastMode: fastMode,
      promptId: "prompt-1",
      sessionId: sessionId,
      parts: parts.map((part) => part.toPlugin()).toList(growable: false),
      variant: _toPluginVariant(variant),
      agent: agent,
      model: switch (model) {
        PromptModel(:final providerID, :final modelID) => (providerID: providerID, modelID: modelID),
        null => null,
      },
    );
    return PromptAcceptance(
      reachesAgent: switch (origin) {
        PluginPromptOrigin.sesori => _plugin.sesoriPromptReachesAgent(sessionId: sessionId, promptId: "prompt-1"),
        PluginPromptOrigin.user => null,
      },
    );
  }

  PluginSessionVariant? _toPluginVariant(SessionVariant? variant) {
    return switch (variant) {
      SessionVariant(:final id) => PluginSessionVariant(id: id),
      null => null,
    };
  }

  @override
  Future<void> rewindAndSendPrompt({
    required String sessionId,
    required String beforeMessageId,
    required String promptId,
    required List<DeliverablePromptPart> parts,
    required SessionVariant? variant,
    required bool fastMode,
    required String? agent,
    required PromptModel? model,
  }) => throw UnimplementedError("FakeSessionRepository does not rewind sessions");

  @override
  Future<List<String>> replaceBackendSession({
    required String sessionId,
    required String promptId,
    required List<DeliverablePromptPart> parts,
    required String? userVisibleText,
    required SessionVariant? variant,
    required bool fastMode,
    required String? agent,
    required PromptModel? model,
  }) => throw UnimplementedError("FakeSessionRepository does not replace harness sessions");

  @override
  Future<Session> forkSession({
    required String originSessionId,
    required String? throughMessageId,
    required String? title,
    required String? forkedFromTitle,
  }) => throw UnimplementedError("FakeSessionRepository does not fork sessions");

  @override
  Future<void> renameSession({required String sessionId, required String title}) async {}

  @override
  Future<String> resolveProjectDirectory({required String projectId}) async => projectId;
}

/// A [ScheduledTaskAgentService] with no agent approvals, for handler tests
/// about plugin permissions.
class NoAgentApprovalsService() implements ScheduledTaskAgentService {
  @override
  List<PendingPermission> pendingPermissions({required String sessionId}) => const [];

  @override
  Future<AgentApprovalSettlement> settle({required String requestId, required shared.PermissionReply reply}) async =>
      const NotAgentApproval();

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
