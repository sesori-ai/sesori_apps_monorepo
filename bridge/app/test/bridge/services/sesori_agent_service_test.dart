import "dart:async";
import "dart:convert";
import "dart:io";
import "dart:math";

import "package:clock/clock.dart";
import "package:fake_async/fake_async.dart";
import "package:path/path.dart" as p;
import "package:sesori_bridge/src/api/added_mcp_client.dart";
import "package:sesori_bridge/src/api/database/daos/accepted_prompts_dao.dart";
import "package:sesori_bridge/src/api/database/daos/harness_account_dao.dart";
import "package:sesori_bridge/src/api/database/daos/one_off_task_dao.dart";
import "package:sesori_bridge/src/api/database/daos/scheduled_task_dao.dart";
import "package:sesori_bridge/src/api/database/daos/sesori_duty_dao.dart";
import "package:sesori_bridge/src/api/database/daos/sesori_question_page_dao.dart";
import "package:sesori_bridge/src/api/database/daos/sesori_todo_dao.dart";
import "package:sesori_bridge/src/api/database/daos/sesori_tool_record_dao.dart";
import "package:sesori_bridge/src/api/database/database.dart";
import "package:sesori_bridge/src/api/filesystem_api.dart";
import "package:sesori_bridge/src/foundation/filesystem_permission_validator.dart";
import "package:sesori_bridge/src/foundation/gated_folders.dart";
import "package:sesori_bridge/src/listeners/secret_run_answer_listener.dart";
import "package:sesori_bridge/src/models/session_stop_source.dart";
import "package:sesori_bridge/src/repositories/accepted_prompts_repository.dart";
import "package:sesori_bridge/src/repositories/added_mcp_connection_repository.dart";
import "package:sesori_bridge/src/repositories/added_mcp_server_repository.dart";
import "package:sesori_bridge/src/repositories/duty_repository.dart";
import "package:sesori_bridge/src/repositories/duty_state_repository.dart";
import "package:sesori_bridge/src/repositories/filesystem_repository.dart";
import "package:sesori_bridge/src/repositories/harness_account_repository.dart";
import "package:sesori_bridge/src/repositories/harness_handoff_repository.dart";
import "package:sesori_bridge/src/repositories/home_folder_access_repository.dart";
import "package:sesori_bridge/src/repositories/inbox_relay_repository.dart";
import "package:sesori_bridge/src/repositories/known_project_folder_repository.dart";
import "package:sesori_bridge/src/repositories/learning_repository.dart";
import "package:sesori_bridge/src/repositories/mappers/plugin_to_shared_mapping.dart";
import "package:sesori_bridge/src/repositories/models/added_mcp_server.dart";
import "package:sesori_bridge/src/repositories/models/agent_outage.dart";
import "package:sesori_bridge/src/repositories/models/approval_answer.dart";
import "package:sesori_bridge/src/repositories/models/kept_notice.dart";
import "package:sesori_bridge/src/repositories/models/one_off_task.dart";
import "package:sesori_bridge/src/repositories/models/question_page.dart";
import "package:sesori_bridge/src/repositories/models/secret_command_result.dart";
import "package:sesori_bridge/src/repositories/models/secret_permission.dart";
import "package:sesori_bridge/src/repositories/models/sesori_agent.dart";
import "package:sesori_bridge/src/repositories/models/sesori_duty.dart";
import "package:sesori_bridge/src/repositories/models/session_abort_result.dart";
import "package:sesori_bridge/src/repositories/models/session_notice.dart";
import "package:sesori_bridge/src/repositories/models/stored_secret.dart";
import "package:sesori_bridge/src/repositories/models/stored_session.dart";
import "package:sesori_bridge/src/repositories/models/work_item.dart";
import "package:sesori_bridge/src/repositories/one_off_task_repository.dart";
import "package:sesori_bridge/src/repositories/project_catalog_identity_calculator.dart";
import "package:sesori_bridge/src/repositories/prompt_upload_repository.dart";
import "package:sesori_bridge/src/repositories/provider_repository.dart";
import "package:sesori_bridge/src/repositories/question_page_repository.dart";
import "package:sesori_bridge/src/repositories/scheduled_task_repository.dart";
import "package:sesori_bridge/src/repositories/secret_command_repository.dart";
import "package:sesori_bridge/src/repositories/sesori_agent_repository.dart";
import "package:sesori_bridge/src/repositories/sesori_message_repository.dart";
import "package:sesori_bridge/src/repositories/sesori_profile_repository.dart";
import "package:sesori_bridge/src/repositories/session_repository.dart";
import "package:sesori_bridge/src/repositories/session_unseen_calculator.dart";
import "package:sesori_bridge/src/repositories/todo_repository.dart";
import "package:sesori_bridge/src/repositories/trackers/sesori_message_hold_tracker.dart";
import "package:sesori_bridge/src/repositories/work_list_repository.dart";
import "package:sesori_bridge/src/routing/get_agents_handler.dart";
import "package:sesori_bridge/src/routing/post_agent_account_handler.dart";
import "package:sesori_bridge/src/routing/post_agent_harness_handler.dart";
import "package:sesori_bridge/src/routing/post_agent_model_handler.dart";
import "package:sesori_bridge/src/routing/sesori_mcp/groups/agents/agent_tool_group.dart";
import "package:sesori_bridge/src/routing/sesori_mcp/groups/agents/sesori_playbook.dart";
import "package:sesori_bridge/src/routing/sesori_mcp/groups/inbox/inbox_tool_group.dart";
import "package:sesori_bridge/src/runtime/plugin_runtime.dart" show PluginRuntimeBlocked, PluginRuntimeFailed;
import "package:sesori_bridge/src/services/added_mcp_server_service.dart";
import "package:sesori_bridge/src/services/added_tool_service.dart";
import "package:sesori_bridge/src/services/agent_worktree_service.dart";
import "package:sesori_bridge/src/services/archived_session_validator.dart";
import "package:sesori_bridge/src/services/catalog_import_service.dart";
import "package:sesori_bridge/src/services/harness_account_not_found_exception.dart";
import "package:sesori_bridge/src/services/harness_account_service.dart";
import "package:sesori_bridge/src/services/harness_handoff_service.dart";
import "package:sesori_bridge/src/services/inbox_answer_notice_builder.dart";
import "package:sesori_bridge/src/services/inbox_service.dart";
import "package:sesori_bridge/src/services/kept_notice_service.dart";
import "package:sesori_bridge/src/services/learning_service.dart";
import "package:sesori_bridge/src/services/legacy_task_adoption_service.dart";
import "package:sesori_bridge/src/services/one_off_task_service.dart";
import "package:sesori_bridge/src/services/outside_session_service.dart";
import "package:sesori_bridge/src/services/page_answer_text_builder.dart";
import "package:sesori_bridge/src/services/page_submission_validator.dart";
import "package:sesori_bridge/src/services/permission_auto_approval_service.dart";
import "package:sesori_bridge/src/services/project_mutation_service.dart";
import "package:sesori_bridge/src/services/secret_run_service.dart";
import "package:sesori_bridge/src/services/sesori_agent_service.dart";
import "package:sesori_bridge/src/services/sesori_message_service.dart";
import "package:sesori_bridge/src/services/sesori_setup_service.dart";
import "package:sesori_bridge/src/services/session_abort_service.dart";
import "package:sesori_bridge/src/services/session_continuation_service.dart";
import "package:sesori_bridge/src/services/session_creation_service.dart";
import "package:sesori_bridge/src/services/session_mutation_dispatcher.dart";
import "package:sesori_bridge/src/services/session_notice_service.dart";
import "package:sesori_bridge/src/services/session_operation_dispatcher.dart";
import "package:sesori_bridge/src/services/session_options_service.dart";
import "package:sesori_bridge/src/services/session_prompt_service.dart";
import "package:sesori_bridge/src/services/session_send_rejected_exception.dart";
import "package:sesori_bridge/src/services/session_send_service.dart";
import "package:sesori_bridge/src/services/wake_up_adoption_service.dart";
import "package:sesori_bridge/src/services/work_list_service.dart";
import "package:sesori_bridge_foundation/sesori_bridge_foundation.dart" show PlatformOs;
import "package:sesori_plugin_interface/sesori_plugin_interface.dart"
    show
        PluginActiveSession,
        PluginProjectActivitySummary,
        PluginSessionRelease,
        PluginSetupAuthenticationRequired,
        PluginSetupReady,
        PluginSetupRuntimeMissing;
import "package:sesori_shared/sesori_shared.dart";
import "package:sesori_tool_interface/sesori_tool_interface.dart";
import "package:test/test.dart";

import "../../helpers/added_mcp_test_support.dart";
import "../../helpers/agent_outage_test_support.dart";
import "../../helpers/agent_page_test_support.dart";
import "../../helpers/fake_filesystem_api.dart";
import "../../helpers/fake_git_cli_api.dart";
import "../../helpers/fake_left_behind_processes.dart";
import "../../helpers/fake_mcp_repository.dart";
import "../../helpers/fake_pull_request_watch_service.dart";
import "../../helpers/fake_session_options_service.dart";
import "../../helpers/fake_waiting_prompts.dart";
import "../../helpers/issue_report_test_support.dart";
import "../../helpers/kept_notice_test_support.dart";
import "../../helpers/plugin_lifecycle_test_support.dart";
import "../../helpers/plugin_runtime_test_support.dart";
import "../../helpers/secret_test_support.dart";
import "../../helpers/sesori_roster_test_support.dart";
import "../../helpers/session_continuation_test_support.dart";
import "../../helpers/session_interruption_test_support.dart";
import "../../helpers/test_chat_history.dart";
import "../../helpers/test_database.dart";
import "../../helpers/test_drive_roots_api.dart";
import "../routing/routing_test_helpers.dart";

void main() {
  late AppDatabase db;
  late String pageImagesRoot;
  late PromptUploadRepository pageImages;
  late TestPluginRuntime runtime;
  late HarnessAccountRepository accounts;
  late _ActivePlugin plugin;
  late _OtherPlugin other;
  late SesoriAgentRepository agents;
  late LearningRepository learning;
  late _SessionCreation creation;
  late _Projects projects;
  late RecordingSessionNotices notices;
  late SesoriMessageService messages;
  late SesoriMessageHoldTracker messageHolds;
  late WorkListService work;
  late AddedMcpServerRepository addedServers;
  late SesoriAgentService service;
  late NoAgentOutages outages;
  late KeptNoticeService keptNotices;
  late FakeSessionOptionsService optionsService;
  late _Providers providers;
  late _RecordingImports imports;
  late OneOffTaskRepository oneOffTasks;
  late OutsideSessionService outsideSessions;
  late _RecordingApprovals approvals;
  late _Duties duties;
  late _WakeUpAdoption wakeUpAdoption;
  late _Continuations continuations;
  late _Aborts aborts;
  late _Handoffs handoffs;
  late _GatedHandoffRecords handoffRecords;
  late _Sends sends;
  late SessionMutationDispatcher mutations;
  late AgentToolGroup tools;
  late _OneOffTasks taskStarts;
  late SesoriProfileRepository profiles;
  late QuestionPageRepository pages;
  late InboxService inbox;
  late DutyStateRepository dutyStates;
  late _SecretRuns secretRuns;
  late TestSecrets secrets;
  late FakeOsSecretStorageApi secretStorage;
  late SessionRepository sessionRepository;
  late String profileA;
  late String profileB;

  Future<SesoriToolResult> call({
    required String tool,
    required String sessionId,
    Map<String, Object?> arguments = const {},
  }) => tools.call(
    tool: tool,
    caller: SesoriToolCaller(sessionId: sessionId),
    arguments: arguments,
  );

  Future<String> succeeded({
    required String tool,
    required String sessionId,
    Map<String, Object?> arguments = const {},
  }) async {
    final result = await call(tool: tool, sessionId: sessionId, arguments: arguments);
    expect(result, isA<SesoriToolSuccess>(), reason: result.text);
    return result.text;
  }

  Future<String> refused({
    required String tool,
    required String sessionId,
    Map<String, Object?> arguments = const {},
  }) async {
    final result = await call(tool: tool, sessionId: sessionId, arguments: arguments);
    expect(result, isA<SesoriToolFailure>(), reason: result.text);
    return result.text;
  }

  Future<SesoriAgent> createAgent({required String name}) async {
    await succeeded(
      tool: "create_agent",
      sessionId: "orchestrator-a",
      arguments: {"name": name, "role": "Write the $name pages.", "harness": "fake"},
    );
    return (await agents.membersOfProfile(profileId: profileA)).singleWhere((member) => member.name == name);
  }

  setUp(() async {
    db = createTestDatabase();
    addTearDown(db.close);
    plugin = _ActivePlugin();
    other = _OtherPlugin();
    final lifecycle = await createPluginLifecycleService(plugins: [plugin, other]);
    accounts = HarnessAccountRepository(dao: HarnessAccountDao(database: db));
    runtime = runtimeForLifecycleService(service: lifecycle) as TestPluginRuntime;
    runtime.sesoriToolsPluginIds.addAll([plugin.id, other.id]);
    final sessions = singlePluginSessionRepository(
      plugin: plugin,
      sessionDao: db.sessionDao,
      projectsDao: db.projectsDao,
      unseenCalculator: const SessionUnseenCalculator(),
      runtime: runtime,
    );
    sessionRepository = sessions;
    final operations = SessionOperationDispatcher(sessionRepository: sessions);
    addTearDown(operations.dispose);
    final prompts = SessionPromptService(
      waitingPrompts: createTestWaitingPromptService(sessions: sessions),
      leftBehindProcesses: FakeLeftBehindProcesses(),
      continuations: RecordingSessionContinuations(),
      mutations: const UnusedContinuationMutations(),
      views: const PassThroughSessionViews(),
      sessionRepository: sessions,
      acceptedPromptsRepository: AcceptedPromptsRepository(dao: AcceptedPromptsDao(database: db)),
      dispatcher: operations,
      archivedSessionValidator: ArchivedSessionValidator(sessionRepository: sessions),
      sessionOptionsService: FakeSessionOptionsService(),
      promptPartDelivery: testPromptPartDeliveryService(uploadsRoot: "/uploads"),
      chatHistory: createTestChatHistory().service,
      scheduledTasks: ScheduledTaskRepository(dao: ScheduledTaskDao(database: db)),
      sesoriAgents: const FakeSesoriAgents(),
    );
    addTearDown(prompts.dispose);
    profiles = await loadTestSesoriProfiles(database: db);
    agents = await loadTestSesoriAgents(database: db);
    final learningRoot = Directory.systemTemp.createTempSync("sesori_agent_service_test_");
    addTearDown(() => learningRoot.deleteSync(recursive: true));
    pageImagesRoot = p.join(learningRoot.path, "page-images");
    pageImages = PromptUploadRepository(filesystemApi: const FilesystemApi(), uploadsRoot: pageImagesRoot);
    learning = LearningRepository(
      files: const FilesystemApi(),
      directoryOf: ({required profileId}) => p.join(learningRoot.path, profileId),
    );
    creation = _SessionCreation(db: db);
    projects = _Projects();
    notices = RecordingSessionNotices()..agents = agents;
    imports = _RecordingImports();
    approvals = _RecordingApprovals();
    mutations = SessionMutationDispatcher(
      sessionRepository: sessions,
      sessionOperationDispatcher: SessionOperationDispatcher(sessionRepository: sessions),
      interruptions: const NoSessionInterruptions(),
    );
    // A project folder reached through a link whose name differs from its target's.
    final filesystemApi = FakeFilesystemApi(links: {"/dev/alias": "/dev/real"});
    oneOffTasks = OneOffTaskRepository(dao: OneOffTaskDao(database: db));
    outsideSessions = OutsideSessionService(
      sessions: sessions,
      projects: singlePluginProjectRepository(
        projectsDao: db.projectsDao,
        sessionDao: db.sessionDao,
        unseenCalculator: const SessionUnseenCalculator(),
        filesystemApi: filesystemApi,
        gitCliApi: FakeGitCliApi(),
      ),
      agents: agents,
      oneOffTasks: oneOffTasks,
      catalogImport: imports,
      filesystem: FilesystemRepository(
        filesystemApi: filesystemApi,
        permissionValidator: const FilesystemPermissionValidator(),
        driveRootsApi: windowsDriveRootsApi,
      ),
    );
    pages = QuestionPageRepository(
      dao: SesoriQuestionPageDao(database: db),
      clock: clock,
    );
    final todos = TodoRepository(
      dao: SesoriTodoDao(database: db),
      clock: clock,
    );
    work = WorkListService(
      agents: agents,
      work: WorkListRepository(dao: SesoriToolRecordDao(database: db)),
      pages: pages,
      todos: todos,
      pullRequests: FakePullRequestWatchService(),
      notices: notices,
      clock: clock,
    );
    messageHolds = SesoriMessageHoldTracker();
    messages = SesoriMessageService(
      agents: agents,
      messages: SesoriMessageRepository(
        dao: SesoriToolRecordDao(database: db),
        clock: clock,
      ),
      notices: notices,
      work: work,
      holds: messageHolds,
    );
    final learningService = LearningService(agents: agents, learning: learning, notices: notices, clock: clock);
    duties = _Duties(dao: SesoriDutyDao(database: db));
    wakeUpAdoption = _WakeUpAdoption();
    continuations = _Continuations();
    sends = _Sends();
    secretStorage = FakeOsSecretStorageApi(available: true);
    secrets = await loadTestSecrets(database: db, storage: secretStorage);
    final secretService = secrets.service;
    inbox = InboxService(
      agents: agents,
      profiles: profiles,
      pages: pages,
      todos: todos,
      pageDrafts: buildTestPageDraftService(imagesRoot: p.join(learningRoot.path, "images"), secrets: secretService),
      validator: const PageSubmissionValidator(),
      notices: notices,
      answerNotices: const InboxAnswerNoticeBuilder(text: PageAnswerTextBuilder()),
      work: work,
      messages: messages,
      secrets: secretService,
      mcp: FakeMcpRepository(),
      relays: InboxRelayRepository(
        dao: SesoriToolRecordDao(database: db),
        clock: clock,
      ),
    );
    addTearDown(inbox.dispose);
    dutyStates = DutyStateRepository(
      files: const FilesystemApi(),
      directoryOf: ({required profileId, required dutyId}) => p.join(learningRoot.path, "duties", profileId, dutyId),
    );
    final harnessAccounts = HarnessAccountService(
      repository: accounts,
      pluginLifecycleService: lifecycle,
      random: Random(0),
    );
    secretRuns = _SecretRuns();
    addedServers = await loadTestAddedMcpServers(database: db);
    outages = NoAgentOutages();
    service = SesoriAgentService(
      outages: outages,
      agents: agents,
      duties: duties,
      dutyStates: dutyStates,
      secretRuns: secretRuns,
      secrets: secretService,
      profiles: profiles,
      pageImages: pageImages,
      inbox: inbox,
      wakeUpAdoption: wakeUpAdoption,
      abort: aborts = _Aborts(),
      continuations: continuations,
      sends: sends,
      learning: learningService,
      setup: SesoriSetupService(
        profiles: profiles,
        agents: agents,
        learning: learningService,
        pages: pages,
        todos: TodoRepository(
          dao: SesoriTodoDao(database: db),
          clock: clock,
        ),
        sessions: sessions,
        sessionCreation: creation,
        notices: _UnusedNotices(),
        plugins: lifecycle,
        accounts: harnessAccounts,
        legacyTasks: _UnusedLegacyTasks(),
        work: WorkListRepository(dao: SesoriToolRecordDao(database: db)),
        homeAccess: HomeFolderAccessRepository(
          platform: PlatformOs.linux,
          filesystem: const FilesystemApi(),
          gated: const GatedFolders(homePath: "/home/user"),
        ),
        outsideSessions: outsideSessions,
        gitBudget: SesoriSetupService.knownFolderGitBudget,
        briefWait: SesoriSetupService.openingBriefWait,
        knownFolders: KnownProjectFolderRepository(
          homeAccess: HomeFolderAccessRepository(
            platform: PlatformOs.linux,
            filesystem: const FilesystemApi(),
            gated: const GatedFolders(homePath: "/home/user"),
          ),
          filesystem: const FilesystemApi(),
          git: FakeGitCliApi(),
        ),
      ),
      sessionCreation: creation,
      sessions: sessions,
      options: optionsService = FakeSessionOptionsService()..dynamicOutcome = _offering,
      providers: providers = _Providers(),
      projectIdentity: ProjectCatalogIdentityCalculator(
        scratchRoot: "/scratch",
        scratchRootRealPath: "/scratch",
        pathContext: p.posix,
      ),
      projects: projects,
      notices: notices,
      keptNotices: keptNotices = testKeptNotices(notices: notices, database: db),
      messages: messages,
      work: work,
      addedTools: AddedToolService(
        agents: agents,
        servers: AddedMcpServerService(
          servers: addedServers,
          connections: AddedMcpConnectionRepository(
            createClient: AddedMcpClient.new,
            useLimit: const Duration(seconds: 1),
            idleLimit: const Duration(seconds: 1),
          ),
          tokens: testAddedMcpTokens(servers: addedServers, clock: clock),
          agents: agents,
          notices: _UnusedNotices(),
        ),
      ),
      outsideSessions: outsideSessions,
      sessionMutations: mutations,
      autoApproval: approvals,
      prompts: prompts,
      harnessAccounts: harnessAccounts,
      handoffs: handoffs = _Handoffs(),
      handoffRecords: handoffRecords = _GatedHandoffRecords(
        records: HarnessHandoffRepository(
          dao: SesoriToolRecordDao(database: db),
          clock: Clock.fixed(DateTime.utc(2026, 12, 8, 9)),
        ),
      ),
      messageHolds: messageHolds,
      clock: Clock.fixed(DateTime.utc(2026, 12, 8, 9)),
    );
    taskStarts = _OneOffTasks();
    tools = AgentToolGroup(
      agents: service,
      outsideSessions: outsideSessions,
      worktrees: _UnusedAgentWorktreeService(),
      outages: outages,
      oneOffTasks: taskStarts,
    );

    for (final (name, sessionId) in [("A", "orchestrator-a"), ("B", "orchestrator-b")]) {
      final profile = await profiles.createProfile(
        name: name,
        orchestratorPluginId: "fake",
        orchestratorAccountId: null,
      );
      await insertTestSession(
        db: db,
        sessionId: sessionId,
        backendSessionId: "backend-$sessionId",
        pluginId: "fake",
        projectId: "/scratch",
        isDedicated: false,
        createdAt: 1,
        worktreePath: null,
        baseBranch: null,
        baseCommit: null,
        agent: null,
        agentModel: null,
      );
      await agents.addAgent(
        profileId: profile.id,
        role: SesoriAgentRole.orchestrator,
        name: "Sesori",
        label: null,
        sessionId: sessionId,
        pluginId: "fake",
      );
      if (name == "A") {
        profileA = profile.id;
      } else {
        profileB = profile.id;
      }
    }
    await insertTestSession(
      db: db,
      sessionId: "plain",
      backendSessionId: "backend-plain",
      pluginId: "fake",
      projectId: "/repo",
      isDedicated: false,
      createdAt: 1,
      worktreePath: null,
      baseBranch: null,
      baseCommit: null,
      agent: null,
      agentModel: null,
    );
  });

  test("create_agent starts a project-less agent in YOLO, with its role as its instructions", () async {
    expect(
      await succeeded(tool: "list_harnesses", sessionId: "orchestrator-a"),
      "- fake (harness: fake)\n- other (harness: other)",
    );

    final created = await succeeded(
      tool: "create_agent",
      sessionId: "orchestrator-a",
      arguments: {
        "name": " SEO ",
        "role": "Keep the landing pages ranking.",
        "harness": "fake",
        "model": "provider/model/large",
        "label": "site",
        // A strict-schema provider fills what it leaves out with "".
        "folder": "",
      },
    );

    final agent = (await agents.membersOfProfile(profileId: profileA)).singleWhere(
      (member) => member.role == SesoriAgentRole.agent,
    );
    expect(created, "Created SEO (id: ${agent.id}). Its role is saved as its instructions.");
    expect(agent.label, "site");
    expect(agents.isPivotSession(sessionId: agent.sessionId), isTrue);
    final (:pluginId, :projectId, :model) = creation.created.single;
    expect(pluginId, "fake");
    expect(projectId, isNull);
    expect(model, const PromptModel(providerID: "provider", modelID: "model/large"));
    expect((await db.sessionDao.getSession(sessionId: agent.sessionId))?.approvalOverride, SessionApprovalMode.yolo);
    expect(await learning.readInstructions(member: agent), "Keep the landing pages ranking.");
    final opening = notices.delivered.single;
    expect(opening.sessionId, agent.sessionId);
    expect(opening.timing, SessionNoticeTiming.afterTurn);
    expect(opening.notice.summary, "Sesori started SEO");
    expect(opening.notice.guidance, contains("Call get_brief now"));
    // A new session's process already lists the agent's tools.
    expect(plugin.releasedSessions, isEmpty);
    expect(await agents.pendingOpeningNotice(agentId: agent.id), isNull);

    // An agent's brief has the agents' rules, not the playbook: only Sesori plans the team.
    expect(
      await succeeded(tool: "get_brief", sessionId: agent.sessionId),
      "You are SEO (site), one of Sesori's long-lived agents. Sesori, the user's orchestrator, gives you your work."
      "\n\n$sesoriAgentPlaybook\n\nYour instructions:\n\nKeep the landing pages ranking.\n\nYou have no skills yet.",
    );
    expect(
      await succeeded(tool: "list_agents", sessionId: "orchestrator-a"),
      "- SEO (id: ${agent.id})\n  label: site\n  harness: fake\n  running\n  account: the computer's own login",
    );
  });

  test("list_agents names the messages to an agent that have waited longer than a minute", () async {
    final agent = await createAgent(name: "SEO");
    final line = "- SEO (id: ${agent.id})\n  harness: fake\n  running\n  account: the computer's own login";
    Future<void> storeUnsent({required SesoriMessageDirection direction, required DateTime at}) =>
        SesoriMessageRepository(
          dao: SesoriToolRecordDao(database: db),
          clock: Clock.fixed(at),
        ).add(agentSessionId: agent.sessionId, direction: direction, text: "Check CI.");

    await storeUnsent(direction: SesoriMessageDirection.toSesori, at: DateTime.utc(2025, 12, 8, 9));
    expect(
      await succeeded(tool: "list_agents", sessionId: "orchestrator-a"),
      line,
      reason: "that one is to Sesori",
    );

    await storeUnsent(direction: SesoriMessageDirection.toAgent, at: DateTime.utc(2025, 12, 8, 10));
    await storeUnsent(direction: SesoriMessageDirection.toAgent, at: DateTime.utc(2025, 12, 8, 11));
    await storeUnsent(direction: SesoriMessageDirection.toAgent, at: DateTime.now());
    expect(
      await succeeded(tool: "list_agents", sessionId: "orchestrator-a"),
      "$line\n  2 earlier messages to SEO are not confirmed as read yet, the oldest from 2025-12-08T10:00:00Z. "
      "Don't send them again: they stay in line until they are read.",
    );
  });

  test("create_agent works in its folder's catalog project", () async {
    projects.outcomes["/work/site"] = const OpenProjectSuccess(
      project: Project(id: "/work/site-id", name: null, path: "/work/site", time: null),
    );
    projects.outcomes["/work/missing"] = const OpenProjectDirectoryNotFound();
    projects.outcomes["/work/file.txt"] = const OpenProjectPathNotDirectory();
    Map<String, Object?> inFolder(String folder) => {
      "name": "Site",
      "role": "Ship it.",
      "harness": "fake",
      "folder": folder,
    };

    expect(
      await refused(tool: "create_agent", sessionId: "orchestrator-a", arguments: inFolder("work/site")),
      "folder must be an absolute path.",
    );
    expect(
      await refused(tool: "create_agent", sessionId: "orchestrator-a", arguments: inFolder("/work/missing")),
      "folder does not exist.",
    );
    expect(
      await refused(tool: "create_agent", sessionId: "orchestrator-a", arguments: inFolder("/work/file.txt")),
      "folder is not a directory.",
    );
    expect(creation.created, isEmpty);

    await succeeded(tool: "create_agent", sessionId: "orchestrator-a", arguments: inFolder("/work/site"));
    expect(projects.opened, ["/work/missing", "/work/file.txt", "/work/site"]);
    expect(creation.created.single.projectId, "/work/site-id");
  });

  group("POST /agents/:id/account", () {
    Future<String?> accountOf({required String sessionId}) async =>
        (await sessionRepository.getCatalogSession(sessionId: sessionId))?.accountId;

    Future<RelayResponse> post({required String agentId, required String? accountId}) async {
      final handler = PostAgentAccountHandler(agents: service);
      final path = "/agents/$agentId/account";
      final request = makeRequest(
        "POST",
        path,
        body: jsonEncode(SetAgentAccountRequest(accountId: accountId).toJson()),
      );
      expect(handler.canHandle(request), isTrue);
      try {
        return await handler.routeInternal(
          request: request,
          targetParams: handler.extractTargetParams(target: Uri.parse(path)),
        );
      } on RelayResponse catch (error) {
        // The router answers with an error response the handler throws.
        return error;
      }
    }

    setUp(() async {
      await accounts.add(accountId: "work", pluginId: "fake", label: "Work");
      await accounts.add(accountId: "elsewhere", pluginId: "other", label: "Elsewhere");
    });

    test("puts an agent on an account and back on the computer's login", () async {
      final agent = await createAgent(name: "Reviewer");

      final response = await post(agentId: agent.id, accountId: "work");
      expect(response.status, 200);
      expect(Session.fromJson(jsonDecode(response.body ?? "") as Map<String, dynamic>).accountId, "work");
      expect(await accountOf(sessionId: agent.sessionId), "work");

      expect((await post(agentId: agent.id, accountId: null)).status, 200);
      expect(await accountOf(sessionId: agent.sessionId), isNull);
      // Only an agent's own profile keeps the orchestrator's account.
      expect((await profiles.profileById(id: profileA))?.orchestratorAccountId, isNull);
    });

    test("stops the running turn and lets go of the process before the account changes", () async {
      final agent = await createAgent(name: "Reviewer");
      continuations.cancelledSessions.clear();
      plugin.releasedSessions.clear();
      // Recorded, not asserted, in the hook: the release logs what it throws.
      final atRelease = <({List<String> stopped, String? account})>[];
      plugin.onReleaseSession = ({required sessionId}) async {
        atRelease.add((
          stopped: [...continuations.cancelledSessions],
          account: await accountOf(sessionId: agent.sessionId),
        ));
      };

      await service.setAccountForUser(agentId: agent.id, accountId: "work");

      expect(plugin.releasedSessions, ["backend-${agent.sessionId}"]);
      expect(atRelease.single.stopped, [agent.sessionId]);
      expect(atRelease.single.account, isNull);
      expect(await accountOf(sessionId: agent.sessionId), "work");
      expect(outages.forgotten, [agent.sessionId]);
      expect(notices.delivered.where((delivery) => delivery.sessionId == agent.sessionId).skip(1), isEmpty);

      // The account it is on already changes nothing.
      await service.setAccountForUser(agentId: agent.id, accountId: "work");
      expect(plugin.releasedSessions, hasLength(1));
      expect(outages.forgotten, hasLength(1));
    });

    test("tells an agent whose work the account change stopped to go on with its sub-agents", () async {
      final agent = await createAgent(name: "Reviewer");
      plugin.summaries = [
        PluginProjectActivitySummary(
          id: "/scratch",
          activeSessions: [PluginActiveSession(id: "backend-${agent.sessionId}", mainAgentRunning: true)],
        ),
      ];
      aborts.outcome = const SessionAborted(workKept: false, subAgentsHandled: false);

      await service.setAccountForUser(agentId: agent.id, accountId: "work");
      await pumpEventQueue();

      expect(aborts.aborted, [agent.sessionId]);
      final delivery = notices.delivered.last;
      expect(delivery.sessionId, agent.sessionId);
      expect(delivery.notice.guidance, SesoriAgentService.accountChangedGuidance);
    });

    test("switching the orchestrator also keeps the account for its profile", () async {
      final orchestrator = await agents.agentForSession(sessionId: "orchestrator-a");
      if (orchestrator == null) fail("profile A has no orchestrator");
      final announced = <LocalSessionMutation>[];
      final subscription = mutations.mutations.listen(announced.add);
      addTearDown(subscription.cancel);

      expect((await post(agentId: orchestrator.id, accountId: "work")).status, 200);
      expect(await accountOf(sessionId: "orchestrator-a"), "work");
      expect((await profiles.profileById(id: profileA))?.orchestratorAccountId, "work");
      // Other devices showing Sesori follow the account.
      await pumpEventQueue();
      expect(
        [
          for (final mutation in announced)
            if (mutation is SessionAccountUpdated) (mutation.session.id, mutation.session.accountId),
        ],
        [("orchestrator-a", "work")],
      );
      expect((await profiles.profileById(id: profileB))?.orchestratorAccountId, isNull);

      expect((await post(agentId: orchestrator.id, accountId: null)).status, 200);
      expect((await profiles.profileById(id: profileA))?.orchestratorAccountId, isNull);
    });

    test("a failed profile write rolls the session back, and a retry writes both", () async {
      final orchestrator = await agents.agentForSession(sessionId: "orchestrator-a");
      if (orchestrator == null) fail("profile A has no orchestrator");
      await db.customStatement(
        "CREATE TRIGGER fail_profile BEFORE UPDATE ON sesori_profiles BEGIN SELECT RAISE(ABORT, 'disk full'); END",
      );

      await expectLater(service.setAccountForUser(agentId: orchestrator.id, accountId: "work"), throwsA(anything));
      expect(await accountOf(sessionId: "orchestrator-a"), isNull);
      expect((await profiles.profileById(id: profileA))?.orchestratorAccountId, isNull);

      await db.customStatement("DROP TRIGGER fail_profile");
      expect((await post(agentId: orchestrator.id, accountId: "work")).status, 200);
      expect(await accountOf(sessionId: "orchestrator-a"), "work");
      expect((await profiles.profileById(id: profileA))?.orchestratorAccountId, "work");
    });

    test("a process the harness keeps answers 409 and changes nothing", () async {
      final agent = await createAgent(name: "Reviewer");
      plugin.releaseOutcomes.add(PluginSessionRelease.kept);

      final response = await post(agentId: agent.id, accountId: "work");
      expect(response.status, 409);
      expect(
        response.body,
        jsonEncode(const SetAgentAccountRefusalResponse(reason: SetAgentAccountRefusalReason.processKept).toJson()),
      );
      expect(await accountOf(sessionId: agent.sessionId), isNull);

      expect((await post(agentId: agent.id, accountId: "work")).status, 200);
      expect(await accountOf(sessionId: agent.sessionId), "work");
    });

    test("an unknown agent, or an account its harness does not have, answers 404 and changes nothing", () async {
      final agent = await createAgent(name: "Reviewer");
      continuations.cancelledSessions.clear();
      plugin.releasedSessions.clear();

      expect((await post(agentId: "missing", accountId: "work")).status, 404);
      for (final accountId in ["missing", "elsewhere"]) {
        final response = await post(agentId: agent.id, accountId: accountId);
        expect(response.status, 404);
        expect(response.body, contains("account not found"));
      }
      expect(await accountOf(sessionId: agent.sessionId), isNull);
      expect(continuations.cancelledSessions, isEmpty);
      expect(plugin.releasedSessions, isEmpty);
    });
  });

  group("moving Sesori to another harness", () {
    late SesoriAgent orchestrator;
    late List<({String from, String to})> moves;
    late int orchestratorMoves;

    Future<RelayResponse> post({
      required String agentId,
      required String pluginId,
      required String? accountId,
    }) async {
      final handler = PostAgentHarnessHandler(agents: service);
      final path = "/agents/$agentId/harness";
      final request = makeRequest(
        "POST",
        path,
        body: jsonEncode(SetAgentHarnessRequest(pluginId: pluginId, model: null, accountId: accountId).toJson()),
      );
      try {
        return await handler.routeInternal(
          request: request,
          targetParams: handler.extractTargetParams(target: Uri.parse(path)),
        );
      } on RelayResponse catch (error) {
        return error;
      }
    }

    Future<void> expectUnmoved() async {
      final stayed = await agents.agentById(agentId: orchestrator.id);
      expect((stayed?.pluginId, stayed?.sessionId), ("fake", "orchestrator-a"));
      final profile = await profiles.profileById(id: profileA);
      expect((profile?.orchestratorPluginId, profile?.orchestratorAccountId), ("fake", null));
      expect(moves, isEmpty);
      expect(orchestratorMoves, 0);
    }

    setUp(() async {
      orchestrator = await agents.agentForSession(sessionId: "orchestrator-a") ?? fail("profile A has no Sesori");
      await accounts.add(accountId: "elsewhere", pluginId: "other", label: "Elsewhere");
      await accounts.add(accountId: "work", pluginId: "fake", label: "Work");
      moves = [];
      final subscription = agents.sessionMoves.listen(moves.add);
      addTearDown(subscription.cancel);
      orchestratorMoves = 0;
      final orchestratorSubscription = service.orchestratorMoves.listen((_) => orchestratorMoves++);
      addTearDown(orchestratorSubscription.cancel);
    });

    test("each move numbers Sesori's new session one higher, a move back to its harness too", () async {
      expect(orchestrator.sessionNumber, 1);
      final numbers = <int>[];
      for (final pluginId in ["other", "fake"]) {
        final response = await post(agentId: orchestrator.id, pluginId: pluginId, accountId: null);
        expect(response.status, 200, reason: response.body);
        final moved = SesoriAgentSummary.fromJson(jsonDecode(response.body ?? "") as Map<String, dynamic>);
        expect((await agents.agentById(agentId: orchestrator.id))?.sessionNumber, moved.sessionNumber);
        numbers.add(moved.sessionNumber);
      }
      expect(numbers, [2, 3]);
    });

    test("moves Sesori to a new session on the harness and account, its profile along, as Sesori", () async {
      final response = await post(agentId: orchestrator.id, pluginId: "other", accountId: "elsewhere");

      expect(response.status, 200, reason: response.body);
      final moved = await agents.agentById(agentId: orchestrator.id) ?? fail("Sesori left the roster");
      final newSessionId = moved.sessionId;
      expect(
        SesoriAgentSummary.fromJson(jsonDecode(response.body ?? "") as Map<String, dynamic>).sessionId,
        newSessionId,
      );
      expect((moved.role, moved.pluginId), (SesoriAgentRole.orchestrator, "other"));
      expect(newSessionId, isNot("orchestrator-a"));
      expect((await agents.orchestratorOf(profileId: profileA))?.sessionId, newSessionId);
      // Guards, pushes and check-ins still treat it as Sesori.
      expect(agents.roleOfSession(sessionId: newSessionId), SesoriAgentRole.orchestrator);
      expect(agents.roleOfSession(sessionId: "orchestrator-a"), isNull);
      expect(await agents.pendingOpeningNotice(agentId: orchestrator.id), isNull);
      expect((creation.created.last.pluginId, creation.accountIds.last), ("other", "elsewhere"));
      expect(creation.inFoldersOf.last, "orchestrator-a");
      // A recreated Sesori starts where this one moved; the other profile keeps its own.
      final profile = await profiles.profileById(id: profileA);
      expect((profile?.orchestratorPluginId, profile?.orchestratorAccountId), ("other", "elsewhere"));
      final otherProfile = await profiles.profileById(id: profileB);
      expect((otherProfile?.orchestratorPluginId, otherProfile?.orchestratorAccountId), ("fake", null));
      expect((await db.sessionDao.getSession(sessionId: newSessionId))?.approvalOverride, SessionApprovalMode.yolo);
      expect((await db.sessionDao.getSession(sessionId: "orchestrator-a"))?.approvalOverride, isNull);
      expect(plugin.releasedSessions, ["backend-orchestrator-a"]);
      expect((await service.agentList(profileId: profileA)).agents, isEmpty);

      await pumpEventQueue();
      final notice = notices.delivered.last;
      expect(notice.sessionId, newSessionId);
      expect(notice.notice.summary, "Sesori moved to a new conversation on other");
      expect(notice.notice.guidance, contains("Call get_brief now"));
      expect(
        notice.notice.detail,
        const SesoriNotice.harnessChanged(pluginId: "other", harnessName: "other", previousSessionId: "orchestrator-a"),
      );
      expect(moves, [(from: "orchestrator-a", to: newSessionId)]);
      // Every surface reloads Sesori and follows the new chat.
      expect(orchestratorMoves, 1);
    });

    test("sends the messages its agents queued for the old session to the new one, after its move notice", () async {
      final agent = await createAgent(name: "Reviewer");
      final held = Completer<void>();
      final summarized = Completer<void>();
      handoffs.hold = summarized.future;
      notices.holdBeforeBuild = held.future;
      await messages.messageSesori(
        caller: SesoriToolCaller(sessionId: agent.sessionId),
        text: "The fix is out.",
      );

      final moved = await service.changeHarnessForUser(
        agentId: orchestrator.id,
        pluginId: "other",
        accountId: null,
        model: null,
        variant: null,
      );
      notices.holdBeforeBuild = null;
      held.complete();
      await pumpEventQueue();
      // Nothing reaches the new session before the notice that explains the move.
      expect(notices.delivered.where((delivery) => delivery.notice.detail is SesoriNoticeAgentMessage), isEmpty);
      summarized.complete();
      await pumpEventQueue();

      final toNewSession = [
        for (final delivery in notices.delivered)
          if (delivery.sessionId == moved?.sessionId) delivery.notice.detail,
      ];
      expect(toNewSession, [isA<SesoriNoticeHarnessChanged>(), isA<SesoriNoticeAgentMessage>()]);
      final toSesori = [
        for (final delivery in notices.delivered)
          if (delivery.notice.detail is SesoriNoticeAgentMessage) delivery,
      ];
      expect(toSesori.single.notice.summary, "The fix is out.");
    });

    /// The details of what Sesori's new session got, in order.
    Future<List<SesoriNotice?>> toNewSesoriSession() async {
      final current = await agents.orchestratorOf(profileId: profileA);
      return [
        for (final delivery in notices.delivered)
          if (delivery.sessionId == current?.sessionId) delivery.notice.detail,
      ];
    }

    test("a message whose send to the old session dropped waits for the move notice", () async {
      final agent = await createAgent(name: "Reviewer");
      final held = Completer<void>();
      final summarized = Completer<void>();
      handoffs.hold = summarized.future;
      // Built for the old session, then dropped there after the move.
      notices
        ..hold = held.future
        ..droppedSessionIds.add("orchestrator-a");
      await messages.messageSesori(
        caller: SesoriToolCaller(sessionId: agent.sessionId),
        text: "Queued before.",
      );
      await pumpEventQueue();
      notices.hold = null;

      await service.changeHarnessForUser(
        agentId: orchestrator.id,
        pluginId: "other",
        accountId: null,
        model: null,
        variant: null,
      );
      held.complete();
      await pumpEventQueue();
      expect(await toNewSesoriSession(), isEmpty);

      summarized.complete();
      await pumpEventQueue();
      expect(await toNewSesoriSession(), [isA<SesoriNoticeHarnessChanged>(), isA<SesoriNoticeAgentMessage>()]);
    });

    test("a message an agent sends while Sesori's summary is written waits for the move notice", () async {
      final agent = await createAgent(name: "Reviewer");
      final summarized = Completer<void>();
      handoffs.hold = summarized.future;
      await service.changeHarnessForUser(
        agentId: orchestrator.id,
        pluginId: "other",
        accountId: null,
        model: null,
        variant: null,
      );

      await messages.messageSesori(
        caller: SesoriToolCaller(sessionId: agent.sessionId),
        text: "Sent meanwhile.",
      );
      await pumpEventQueue();
      expect(await toNewSesoriSession(), isEmpty);

      summarized.complete();
      await pumpEventQueue();
      final details = await toNewSesoriSession();
      expect(details, [isA<SesoriNoticeHarnessChanged>(), isA<SesoriNoticeAgentMessage>()]);
    });

    test("a dropped move notice is sent again before the messages that waited for it", () async {
      final agent = await createAgent(name: "Reviewer");
      final summarized = Completer<void>();
      handoffs.hold = summarized.future;
      await service.changeHarnessForUser(
        agentId: orchestrator.id,
        pluginId: "other",
        accountId: null,
        model: null,
        variant: null,
      );
      await messages.messageSesori(
        caller: SesoriToolCaller(sessionId: agent.sessionId),
        text: "Sent meanwhile.",
      );
      await pumpEventQueue();

      notices.dropNextDelivers = 1;
      summarized.complete();
      await pumpEventQueue();
      expect(await toNewSesoriSession(), isEmpty);

      await Future<void>.delayed(SesoriAgentService.openingNoticeRetryDelay + const Duration(milliseconds: 200));
      await pumpEventQueue();
      expect(await toNewSesoriSession(), [isA<SesoriNoticeHarnessChanged>(), isA<SesoriNoticeAgentMessage>()]);
    });

    test("an earlier move's notice does not let messages past the next move's", () async {
      final agent = await createAgent(name: "Reviewer");
      final firstNoticeHeld = Completer<void>();
      final secondSummary = Completer<void>();
      handoffs.nextHolds.addAll([Future<void>.value(), secondSummary.future]);
      notices.hold = firstNoticeHeld.future;
      await service.changeHarnessForUser(
        agentId: orchestrator.id,
        pluginId: "other",
        accountId: null,
        model: null,
        variant: null,
      );
      await pumpEventQueue();
      notices.hold = null;
      await service.changeHarnessForUser(
        agentId: orchestrator.id,
        pluginId: "fake",
        accountId: null,
        model: null,
        variant: null,
      );

      // The first move's notice goes out while the second move's summary runs.
      firstNoticeHeld.complete();
      await pumpEventQueue();
      await messages.messageSesori(
        caller: SesoriToolCaller(sessionId: agent.sessionId),
        text: "Sent meanwhile.",
      );
      await pumpEventQueue();
      expect(await toNewSesoriSession(), isEmpty);

      secondSummary.complete();
      await pumpEventQueue();
      expect(await toNewSesoriSession(), [isA<SesoriNoticeHarnessChanged>(), isA<SesoriNoticeAgentMessage>()]);
    });

    test("stops the running turn before it moves", () async {
      plugin.summaries = [
        const PluginProjectActivitySummary(
          id: "/scratch",
          activeSessions: [PluginActiveSession(id: "backend-orchestrator-a", mainAgentRunning: true)],
        ),
      ];
      aborts.outcome = const SessionAborted(workKept: false, subAgentsHandled: true);
      final createdAtStop = <int>[];
      aborts.onAbort = () => createdAtStop.add(creation.created.length);

      expect((await post(agentId: orchestrator.id, pluginId: "other", accountId: null)).status, 200);
      expect(aborts.aborted, ["orchestrator-a"]);
      expect(createdAtStop, [0]);
      expect(creation.created, hasLength(1));
    });

    test("a turn that does not stop answers 409 and moves nothing", () async {
      plugin.summaries = [
        const PluginProjectActivitySummary(
          id: "/scratch",
          activeSessions: [PluginActiveSession(id: "backend-orchestrator-a", mainAgentRunning: true)],
        ),
      ];
      aborts.outcome = const SessionAborted(workKept: true, subAgentsHandled: true);

      final response = await post(agentId: orchestrator.id, pluginId: "other", accountId: null);
      expect(response.status, 409);
      expect(creation.created, isEmpty);
      await expectUnmoved();
    });

    test("a model the harness lacks in Sesori's folder refuses the move before the turn stops", () async {
      plugin.summaries = [
        const PluginProjectActivitySummary(
          id: "/scratch",
          activeSessions: [PluginActiveSession(id: "backend-orchestrator-a", mainAgentRunning: true)],
        ),
      ];
      aborts.outcome = const SessionAborted(workKept: false, subAgentsHandled: true);
      // The folder lists no such model, though the project's cached list does.
      providers.folderProviders = const ProviderListResponse(items: [], connectedOnly: true);

      await expectLater(
        service.changeHarnessForUser(
          agentId: orchestrator.id,
          pluginId: "other",
          accountId: null,
          model: const PromptModel(providerID: "provider", modelID: "model/large"),
          variant: null,
        ),
        throwsA(
          isA<SesoriAgentRefusedException>().having(
            (error) => error.reason,
            "reason",
            SesoriAgentRefusal.modelNotOffered,
          ),
        ),
      );
      final folder = await db.sessionDao.getSession(sessionId: "orchestrator-a");
      expect(providers.asked, [(pluginId: "other", directory: folder?.directory)]);
      // Its turn still runs, in the same session.
      expect(aborts.aborted, isEmpty);
      expect(creation.created, isEmpty);
      await expectUnmoved();
    });

    test("an account the harness does not have answers 404, and its own harness 400, before anything stops", () async {
      for (final accountId in ["missing", "work"]) {
        expect((await post(agentId: orchestrator.id, pluginId: "other", accountId: accountId)).status, 404);
      }
      expect((await post(agentId: orchestrator.id, pluginId: "fake", accountId: null)).status, 400);
      expect(continuations.cancelledSessions, isEmpty);
      expect(creation.created, isEmpty);
      await expectUnmoved();
    });

    test("an account removed while the session is created leaves Sesori on the computer's login", () async {
      creation.whileCreating = () => accounts.delete(accountId: "elsewhere");

      expect((await post(agentId: orchestrator.id, pluginId: "other", accountId: "elsewhere")).status, 200);
      final moved = await agents.agentById(agentId: orchestrator.id) ?? fail("Sesori left the roster");
      expect(moved.pluginId, "other");
      final profile = await profiles.profileById(id: profileA);
      expect((profile?.orchestratorPluginId, profile?.orchestratorAccountId), ("other", null));
      expect(agents.roleOfSession(sessionId: moved.sessionId), SesoriAgentRole.orchestrator);
    });

    test("a move that fails to store leaves the roles and watches where they were", () async {
      // The transaction that stores the session fails after the move was written into it.
      creation.afterRegister = () async => throw StateError("disk full");

      await expectLater(
        service.changeHarnessForUser(
          agentId: orchestrator.id,
          pluginId: "other",
          accountId: null,
          model: null,
          variant: null,
        ),
        throwsA(anything),
      );
      expect(agents.roleOfSession(sessionId: "orchestrator-a"), SesoriAgentRole.orchestrator);
      expect(agents.isPivotSession(sessionId: "agent-session-1"), isFalse);
      await expectUnmoved();
    });

    test("an agent message already on its way to the old session is not sent to the new one too", () async {
      final agent = await createAgent(name: "Reviewer");
      final held = Completer<void>();
      // Held after its notice is built, as one waiting for the old session's turn to end.
      notices.hold = held.future;
      await messages.messageSesori(
        caller: SesoriToolCaller(sessionId: agent.sessionId),
        text: "The fix is out.",
      );
      await pumpEventQueue();

      await service.changeHarnessForUser(
        agentId: orchestrator.id,
        pluginId: "other",
        accountId: null,
        model: null,
        variant: null,
      );
      await pumpEventQueue();
      notices.hold = null;
      held.complete();
      await pumpEventQueue();

      final toSesori = [
        for (final delivery in notices.delivered)
          if (delivery.notice.detail is SesoriNoticeAgentMessage) delivery.sessionId,
      ];
      expect(toSesori, ["orchestrator-a"]);
    });

    for (final dropped in [false, true]) {
      test(
        "a message on its way to an agent that moves reaches one session, "
        "${dropped ? "the new one when the old send drops" : "the old one when it goes out"}, and no resume repeats it",
        () async {
          final agent = await createAgent(name: "Reviewer");
          final held = Completer<void>();
          // Held after its notice is built, as one waiting for the old session's turn to end.
          notices.hold = held.future;
          if (dropped) notices.droppedSessionIds.add(agent.sessionId);
          await messages.messageAgent(
            caller: const SesoriToolCaller(sessionId: "orchestrator-a"),
            agentId: agent.id,
            text: "The plan changed.",
            workItem: null,
          );
          await pumpEventQueue();
          notices.hold = null;

          await service.changeHarnessForUser(
            agentId: agent.id,
            pluginId: "other",
            accountId: null,
            model: null,
            variant: null,
          );
          await pumpEventQueue();
          held.complete();
          await pumpEventQueue();

          final moved = await agents.agentById(agentId: agent.id);
          List<String> reached() => [
            for (final delivery in notices.delivered)
              if (delivery.notice.summary == "The plan changed.") delivery.sessionId,
          ];
          final expected = [if (dropped) moved?.sessionId else agent.sessionId];
          // Without waiting for a resume.
          expect(reached(), expected);
          await messages.resumePending(agentId: agent.id);
          await messages.resumePending(agentId: null);
          await pumpEventQueue();
          expect(reached(), expected);
        },
      );
    }

    test("answers at once, and tells Sesori with the summary once the hand-off ends", () async {
      final held = Completer<void>();
      handoffs.hold = held.future;

      final moved =
          await service.changeHarnessForUser(
            agentId: orchestrator.id,
            pluginId: "other",
            accountId: "elsewhere",
            model: null,
            variant: null,
          ) ??
          fail("Sesori is not on the roster");
      await pumpEventQueue();
      expect([for (final delivery in notices.delivered) delivery.sessionId], isNot(contains(moved.sessionId)));
      final call = handoffs.calls.single;
      expect(
        (call.memberName, call.previousSessionId, call.newSessionId),
        ("Sesori", "orchestrator-a", moved.sessionId),
      );

      held.complete();
      await pumpEventQueue();
      final notice = notices.delivered.last;
      expect(notice.sessionId, moved.sessionId);
      expect(notice.notice.guidance, contains("A summary of your earlier conversation:\n\nThey shipped the fix."));
      expect(notice.notice.guidance, contains("`/t/a.md`"));
    });

    test("POST /agents/:id/model sets Sesori's model and effort on its session", () async {
      final handler = PostAgentModelHandler(agents: service);
      final path = "/agents/${orchestrator.id}/model";
      final response = await handler.routeInternal(
        request: makeRequest(
          "POST",
          path,
          body: jsonEncode(
            const SetAgentModelRequest(
              model: AgentModel(providerID: "provider", modelID: "model/large", variant: "high"),
            ).toJson(),
          ),
        ),
        targetParams: handler.extractTargetParams(target: Uri.parse(path)),
      );

      expect(response.status, 200);
      expect(
        (await sessionRepository.getCatalogSession(sessionId: "orchestrator-a"))?.promptDefaults?.model,
        const AgentModel(providerID: "provider", modelID: "model/large", variant: "high"),
      );
    });
  });

  group("set_agent_model", () {
    Future<SessionPromptDefaults?> storedDefaults({required SesoriAgent agent}) async =>
        (await sessionRepository.getCatalogSession(sessionId: agent.sessionId))?.promptDefaults;

    test("stores the model and effort every later turn of the agent sends with", () async {
      final agent = await createAgent(name: "Reviewer");

      expect(
        await succeeded(
          tool: "set_agent_model",
          sessionId: "orchestrator-a",
          arguments: {"agent_id": agent.id, "model": "provider/model/large", "effort": "high"},
        ),
        "Reviewer runs on provider/model/large at high effort from its next turn.",
      );
      final stored = await storedDefaults(agent: agent);
      expect(stored?.model, const AgentModel(providerID: "provider", modelID: "model/large", variant: "high"));
      // Notices, duties, wake-ups and messages all send with the stored defaults, read at send time.
      final settings = SessionPromptService.settingsFrom(defaults: stored);
      expect(settings.model, const PromptModel(providerID: "provider", modelID: "model/large"));
      expect(settings.variant, const SessionVariant(id: "high"));

      // Left out, the effort goes back to the model's default, stored by name
      // since a harness such as Pi keeps its last effort when a turn names none.
      expect(
        await succeeded(
          tool: "set_agent_model",
          sessionId: "orchestrator-a",
          arguments: {"agent_id": agent.id, "model": "provider/model/large"},
        ),
        "Reviewer runs on provider/model/large at the model's default effort from its next turn.",
      );
      expect(
        (await storedDefaults(agent: agent))?.model,
        const AgentModel(providerID: "provider", modelID: "model/large", variant: "low"),
      );
    });

    test("the app's route writes the same stored value", () async {
      final agent = await createAgent(name: "Reviewer");

      final defaults = await service.setModelForUser(
        agentId: agent.id,
        model: const PromptModel(providerID: "provider", modelID: "model/large"),
        variant: const SessionVariant(id: "low"),
      );

      const expected = AgentModel(providerID: "provider", modelID: "model/large", variant: "low");
      expect(defaults?.model, expected);
      expect((await storedDefaults(agent: agent))?.model, expected);
      expect(
        await service.setModelForUser(
          agentId: "missing",
          model: const PromptModel(providerID: "provider", modelID: "model/large"),
          variant: null,
        ),
        isNull,
      );
    });

    test("POST /agents/:id/model answers the stored defaults, 404 for an unknown agent, 400 for a refusal", () async {
      final agent = await createAgent(name: "Reviewer");
      final handler = PostAgentModelHandler(agents: service);
      Future<RelayResponse> post({required String agentId, required AgentModel model}) async {
        final path = "/agents/$agentId/model";
        final request = makeRequest("POST", path, body: jsonEncode(SetAgentModelRequest(model: model).toJson()));
        expect(handler.canHandle(request), isTrue);
        try {
          return await handler.handleInternal(
            request: request,
            targetParams: handler.extractTargetParams(target: Uri.parse(path)),
          );
        } on RelayResponse catch (error) {
          // The router answers with an error response the handler throws.
          return error;
        }
      }

      const large = AgentModel(providerID: "provider", modelID: "model/large", variant: "high");
      final response = await post(agentId: agent.id, model: large);
      expect(response.status, 200);
      expect(SessionPromptDefaults.fromJson(jsonDecode(response.body ?? "") as Map<String, dynamic>).model, large);
      expect((await storedDefaults(agent: agent))?.model, large);

      expect((await post(agentId: "missing", model: large)).status, 404);
      final small = await post(
        agentId: agent.id,
        model: large.copyWith(modelID: "model/small"),
      );
      expect(small.status, 400);
      expect(small.body, contains("does not offer that model"));
      expect(
        (await post(
          agentId: agent.id,
          model: large.copyWith(variant: "max"),
        )).status,
        400,
      );
      expect((await storedDefaults(agent: agent))?.model, large);
    });

    test("asks the harness again when an old list lacks the effort", () async {
      final agent = await createAgent(name: "Reviewer");
      optionsService
        ..dynamicOutcome = SessionOptionsAvailable(response: _offering.response.copyWith(stale: true))
        ..refreshOutcome = SessionOptionsAvailable(
          response: _offering.response.copyWith(
            providers: ProviderListResponse(
              items: [
                for (final provider in _offering.response.providers.items)
                  provider.copyWith(
                    models: {
                      for (final MapEntry(:key, :value) in provider.models.entries)
                        key: value.copyWith(variants: [...value.variants, "max"]),
                    },
                  ),
              ],
              connectedOnly: true,
            ),
          ),
        );

      await service.setModelForUser(
        agentId: agent.id,
        model: const PromptModel(providerID: "provider", modelID: "model/large"),
        variant: const SessionVariant(id: "max"),
      );

      expect(
        (await storedDefaults(agent: agent))?.model,
        const AgentModel(providerID: "provider", modelID: "model/large", variant: "max"),
      );
    });

    test("refuses a model or effort the harness lacks, an agent caller and another profile's agent", () async {
      final agent = await createAgent(name: "Reviewer");
      final before = await storedDefaults(agent: agent);

      for (final (sessionId, arguments, text) in [
        (
          "orchestrator-a",
          {"agent_id": agent.id, "model": "provider/model/small"},
          "That harness does not offer that model. list_harnesses with harness lists its models.",
        ),
        (
          "orchestrator-a",
          {"agent_id": agent.id, "model": "provider/model/large", "effort": "max"},
          "That model does not offer that effort. Leave effort out for the model's default.",
        ),
        (
          agent.sessionId,
          {"agent_id": agent.id, "model": "provider/model/large"},
          "Only Sesori, the orchestrator, can do this.",
        ),
        (
          "orchestrator-b",
          {"agent_id": agent.id, "model": "provider/model/large"},
          "Your profile has no agent of that id. Find ids with list_agents.",
        ),
      ]) {
        expect(
          await refused(tool: "set_agent_model", sessionId: sessionId, arguments: arguments),
          text,
          reason: "$sessionId $arguments",
        );
      }
      expect(await storedDefaults(agent: agent), before);
      expect(
        call(tool: "set_agent_model", sessionId: "orchestrator-a", arguments: {"agent_id": agent.id, "model": "large"}),
        throwsA(isA<InvalidToolArguments>()),
      );
    });

    test("with another harness, moves the agent to a new session there, its work and waits along", () async {
      final agent = await createAgent(name: "Reviewer");
      final oldSessionId = agent.sessionId;
      await work.addItem(
        caller: const SesoriToolCaller(sessionId: "orchestrator-a"),
        agentId: agent.id,
        draft: const WorkItemDraft(
          name: "Ship the fix",
          summary: null,
          details: null,
          subtasks: [],
          dutyId: null,
          inboxItemId: null,
        ),
      );
      await db.customStatement(
        "INSERT INTO session_wake_ups (id, session_id, label, prompt, schedule_json, next_due_at, created_at) "
        "VALUES ('wake-1', ?, 'Check CI', 'Check CI.', '{}', 1, 1)",
        [oldSessionId],
      );
      final imagePath = await pageImages.save(sessionId: oldSessionId, bytes: [1, 2, 3], filename: "shot.png");
      final pageJson = jsonEncode(
        PendingPage(
          id: "page-1",
          sessionId: oldSessionId,
          displaySessionId: oldSessionId,
          title: "Pick a launch day",
          intro: null,
          sections: [
            PageSection(
              heading: null,
              body: null,
              images: [PageImage(path: imagePath, width: 1, height: 1, caption: null)],
              questions: const [],
            ),
          ],
        ).toJson(),
      );
      await db.customStatement(
        "INSERT INTO agent_pages (id, session_id, root_session_id, page_json, status, created_at) "
        "VALUES ('page-1', ?, ?, ?, 'pending', 1)",
        [oldSessionId, oldSessionId, pageJson],
      );
      // A page one of its sub-agents wrote, with an image saved under it.
      await db.sessionDao.insertObservedChild(
        sessionId: "sub-1",
        backendSessionId: "backend-sub-1",
        projectId: "/repo",
        parentSessionId: oldSessionId,
        directory: "/repo",
        catalogTitle: null,
        archivedAt: null,
        createdAt: 2,
        updatedAt: 2,
        projectionUpdatedAt: 2,
        pluginId: "fake",
      );
      final subImagePath = await pageImages.save(sessionId: "sub-1", bytes: [4, 5], filename: "sub.png");
      await db.customStatement(
        "INSERT INTO agent_pages (id, session_id, root_session_id, page_json, status, created_at) "
        "VALUES ('page-2', 'sub-1', ?, ?, 'pending', 2)",
        [
          oldSessionId,
          jsonEncode(
            PendingPage(
              id: "page-2",
              sessionId: "sub-1",
              displaySessionId: "sub-1",
              title: "Pick a color",
              intro: null,
              sections: [
                PageSection(
                  heading: null,
                  body: null,
                  images: [PageImage(path: subImagePath, width: 1, height: 1, caption: null)],
                  questions: const [],
                ),
              ],
            ).toJson(),
          ),
        ],
      );
      final moves = <({String from, String to})>[];
      final subscription = agents.sessionMoves.listen(moves.add);
      addTearDown(subscription.cancel);

      expect(
        await succeeded(
          tool: "set_agent_model",
          sessionId: "orchestrator-a",
          arguments: {"agent_id": agent.id, "harness": "other", "model": "provider/model/large", "effort": "high"},
        ),
        "Reviewer moved to other in a new conversation and runs on provider/model/large at high effort. "
        "It was told to read its brief and go on with its open work.",
      );

      final moved = await agents.agentById(agentId: agent.id);
      if (moved == null) fail("the agent left the roster");
      final newSessionId = moved.sessionId;
      expect(moved.pluginId, "other");
      expect(newSessionId, isNot(oldSessionId));
      expect(creation.created.last.pluginId, "other");
      // It goes on in its old session's folder, where its unfinished work is,
      // and the model was checked there.
      expect(creation.inFoldersOf.last, oldSessionId);
      expect(providers.asked, [
        (pluginId: "other", directory: (await db.sessionDao.getSession(sessionId: oldSessionId))?.directory),
      ]);
      expect(agents.isPivotSession(sessionId: oldSessionId), isFalse);
      expect(agents.isPivotSession(sessionId: newSessionId), isTrue);
      expect(
        (await sessionRepository.getCatalogSession(sessionId: newSessionId))?.promptDefaults?.model,
        const AgentModel(providerID: "provider", modelID: "model/large", variant: "high"),
      );
      expect((await db.sessionDao.getSession(sessionId: newSessionId))?.approvalOverride, SessionApprovalMode.yolo);
      // The old session stays as a plain one.
      expect((await db.sessionDao.getSession(sessionId: oldSessionId))?.approvalOverride, isNull);
      expect(plugin.releasedSessions, ["backend-$oldSessionId"]);
      expect(continuations.disabledSessions, [oldSessionId]);
      expect((await work.openItemsOf(member: moved)).single.name, "Ship the fix");
      Future<String> column({required String table, required String name}) async =>
          (await db.customSelect("SELECT $name FROM $table ORDER BY created_at LIMIT 1").getSingle()).read<String>(
            name,
          );
      expect(await column(table: "session_wake_ups", name: "session_id"), newSessionId);
      expect(await column(table: "agent_pages", name: "session_id"), newSessionId);
      expect(await column(table: "agent_pages", name: "root_session_id"), newSessionId);
      // The page's own JSON names the new session too, which its lookups check.
      final page = PendingPage.fromJson(
        jsonDecode(await column(table: "agent_pages", name: "page_json")) as Map<String, dynamic>,
      );
      expect((page.sessionId, page.displaySessionId), (newSessionId, newSessionId));
      // Its sub-agent's page moved too, so deleting the old family keeps it.
      final subPage = await db.customSelect("SELECT * FROM agent_pages WHERE id = 'page-2'").getSingle();
      expect(
        (subPage.read<String>("session_id"), subPage.read<String>("root_session_id")),
        (newSessionId, newSessionId),
      );
      final movedSubPage = PendingPage.fromJson(jsonDecode(subPage.read<String>("page_json")) as Map<String, dynamic>);
      expect((movedSubPage.sessionId, movedSubPage.displaySessionId), (newSessionId, newSessionId));
      // The images moved to the new session's folder, so deleting the old family keeps them.
      await pageImages.deleteSessions(sessionIds: [oldSessionId, "sub-1"]);
      final movedImage = page.sections.single.images.single.path;
      final movedSubImage = movedSubPage.sections.single.images.single.path;
      expect(p.isWithin(p.join(pageImagesRoot, newSessionId), movedImage), isTrue);
      expect(File(movedImage).readAsBytesSync(), [1, 2, 3]);
      expect(File(movedSubImage).readAsBytesSync(), [4, 5]);
      expect(moves, [(from: oldSessionId, to: newSessionId)]);
      final notice = notices.delivered.last;
      expect(notice.sessionId, newSessionId);
      expect(notice.notice.summary, "Sesori moved Reviewer to a new conversation");
      expect(notice.notice.guidance, contains("Call get_brief now"));
      expect(
        notice.notice.detail,
        SesoriNotice.harnessChanged(pluginId: "other", harnessName: "other", previousSessionId: oldSessionId),
      );
      expect(notice.notice.guidance, contains("They shipped the fix."));
      expect(handoffs.calls.single.previousSessionId, oldSessionId);
    });

    group("the secrets it was given", () {
      late SesoriAgent agent;
      late _SecretCommands commands;
      late SecretRunService runs;

      StoredSecret secret({required String id, required PageSecretRetention retention, required bool alwaysAllowed}) =>
          StoredSecret(
            note: null,
            id: id,
            value: const SecretKeyValue(key: "k-123"),
            title: "Shop key",
            retention: retention,
            receiverSessionIds: {agent.sessionId, "orchestrator-a"},
            receivedAt: DateTime.utc(2026),
            permission: alwaysAllowed ? const SecretAlwaysAllowed() : const SecretAsks(times: {}),
            formerNames: const {},
            lastUsedAt: null,
          );

      setUp(() async {
        agent = await createAgent(name: "Reviewer");
        await secrets.save(
          secret: secret(id: "sec-p", retention: PageSecretRetention.persistent, alwaysAllowed: true),
        );
        await secrets.save(
          secret: secret(id: "sec-e", retention: PageSecretRetention.ephemeral, alwaysAllowed: false),
        );
        commands = _SecretCommands();
        runs = SecretRunService(
          secrets: secrets.service,
          commands: commands,
          inbox: inbox,
          agents: agents,
          sessions: sessionRepository,
          notices: testKeptNotices(notices: notices, database: db),
        );
        addTearDown(runs.dispose);
      });

      test("follow it to the new session, persistent and session-only alike, and leave the old one", () async {
        await service.changeHarnessForUser(
          agentId: agent.id,
          pluginId: "other",
          accountId: null,
          model: null,
          variant: null,
        );
        final moved = await agents.agentById(agentId: agent.id) ?? fail("the agent left the roster");

        expect(secretRuns.moves, [(from: agent.sessionId, to: moved.sessionId)], reason: "its waiting runs follow");
        final caller = SesoriToolCaller(sessionId: moved.sessionId);
        expect(
          await runs.run(caller: caller, secretId: "sec-p", command: "deploy", allowForMinutes: null, reason: null),
          isA<SecretRunStarted>(),
        );
        await pumpEventQueue();
        expect(commands.environments, [
          {"SESORI_SECRET": "k-123"},
        ]);
        expect(
          await runs.run(caller: caller, secretId: "sec-e", command: "deploy", allowForMinutes: null, reason: null),
          isA<SecretRunWaiting>(),
        );
        for (final id in ["sec-p", "sec-e"]) {
          expect(
            runs.wasGiven(secretId: id, sessionId: moved.sessionId),
            isTrue,
            reason: id,
          );
          expect(
            runs.wasGiven(secretId: id, sessionId: agent.sessionId),
            isFalse,
            reason: id,
          );
          expect(
            runs.wasGiven(secretId: id, sessionId: "orchestrator-a"),
            isTrue,
            reason: id,
          );
        }
        // Stored too, so a restarted bridge still knows.
        final reloaded = await loadTestPersistentSecrets(database: db, storage: secretStorage);
        expect(reloaded.find(id: "sec-p")?.receiverSessionIds, {moved.sessionId, "orchestrator-a"});
      });

      test("its waiting runs and saves leave the inbox when it is retired, and never run", () async {
        final answers = SecretRunAnswerListener(inbox: inbox, runs: runs)..start();
        addTearDown(answers.dispose);
        secretRuns.waiting = runs;
        final caller = SesoriToolCaller(sessionId: agent.sessionId);
        final started = await runs.run(
          caller: caller,
          secretId: "sec-e",
          command: "deploy",
          allowForMinutes: null,
          reason: null,
        );
        final runId = switch (started) {
          SecretRunWaiting(:final runId) => runId,
          SecretRunStarted() => fail("the run did not ask"),
        };
        final saveId = await runs.saveFromCommand(
          caller: caller,
          command: "print-key",
          title: "Printed key",
          note: null,
          retention: PageSecretRetention.ephemeral,
        );
        // Sesori received the same secret, and its own request stays.
        final kept = await runs.run(
          caller: const SesoriToolCaller(sessionId: "orchestrator-a"),
          secretId: "sec-e",
          command: "check",
          allowForMinutes: null,
          reason: null,
        );

        await service.retireAgent(
          caller: const SesoriToolCaller(sessionId: "orchestrator-a"),
          agentId: agent.id,
        );

        final keptId = switch (kept) {
          SecretRunWaiting(:final runId) => runId,
          SecretRunStarted() => fail("Sesori's run did not ask"),
        };
        expect([for (final todo in await inbox.openApprovals()) todo.id], [keptId]);
        for (final id in [runId, saveId]) {
          expect(
            await inbox.answerApproval(todoId: id, answer: const ApprovalApproved()),
            isA<TodoSettleAlreadySettled>(),
          );
        }
        await pumpEventQueue();
        expect(commands.environments, isEmpty);
      });

      test("stay with the old session when the move fails to store", () async {
        creation.afterRegister = () async => throw StateError("disk full");

        await expectLater(
          service.changeHarnessForUser(
            agentId: agent.id,
            pluginId: "other",
            accountId: null,
            model: null,
            variant: null,
          ),
          throwsA(anything),
        );
        for (final id in ["sec-p", "sec-e"]) {
          expect(
            runs.wasGiven(secretId: id, sessionId: agent.sessionId),
            isTrue,
            reason: id,
          );
        }
        final reloaded = await loadTestPersistentSecrets(database: db, storage: secretStorage);
        expect(reloaded.find(id: "sec-p")?.receiverSessionIds, {agent.sessionId, "orchestrator-a"});
        expect(secretRuns.moves, isEmpty);
      });
    });

    test("an agent's messages wait for its hand-off, and a failed summary says so", () async {
      final agent = await createAgent(name: "Reviewer");
      final held = Completer<void>();
      handoffs
        ..hold = held.future
        ..outcome = const HarnessHandoff.failed(transcriptPath: "/t/a.md");
      await service.changeHarnessForUser(
        agentId: agent.id,
        pluginId: "other",
        accountId: null,
        model: null,
        variant: null,
      );
      await messages.messageAgent(
        caller: const SesoriToolCaller(sessionId: "orchestrator-a"),
        agentId: agent.id,
        text: "Check CI.",
        workItem: null,
      );
      await pumpEventQueue();
      final moved = await agents.agentById(agentId: agent.id) ?? fail("the agent left the roster");
      expect([for (final delivery in notices.delivered) delivery.sessionId], isNot(contains(moved.sessionId)));
      expect(await agents.pendingOpeningNotice(agentId: agent.id), isNotNull);

      held.complete();
      await pumpEventQueue();
      final toNew = [
        for (final delivery in notices.delivered)
          if (delivery.sessionId == moved.sessionId) delivery,
      ];
      expect(toNew.first.notice.summary, "Sesori moved Reviewer to a new conversation");
      expect(toNew.first.notice.guidance, contains("could not be summarised"));
      expect(toNew.first.notice.guidance, contains("`/t/a.md`"));
      expect(toNew[1].notice.summary, "Check CI.");
    });

    test("a move made while the last one's summary runs gets its opening; the older summary is dropped", () async {
      final agent = await createAgent(name: "Reviewer");
      final first = Completer<void>();
      final second = Completer<void>();
      handoffs.nextHolds.addAll([first.future, second.future]);
      final there = await service.changeHarnessForUser(
        agentId: agent.id,
        pluginId: "other",
        accountId: null,
        model: null,
        variant: null,
      );
      final back = await service.changeHarnessForUser(
        agentId: agent.id,
        pluginId: "fake",
        accountId: null,
        model: null,
        variant: null,
      );

      first.complete();
      await pumpEventQueue();
      second.complete();
      await pumpEventQueue();

      final openings = [
        for (final delivery in notices.delivered)
          if (delivery.notice.summary == "Sesori moved Reviewer to a new conversation") delivery,
      ];
      expect(openings.map((delivery) => delivery.sessionId), [back?.sessionId]);
      expect(openings.single.notice.guidance, contains("They shipped the fix."));
      expect(there?.sessionId, isNot(back?.sessionId));
      expect(await agents.pendingOpeningNotice(agentId: agent.id), isNull);
    });

    test("a hand-off saved after a newer move began leaves that move's opening and marker alone", () async {
      final agent = await createAgent(name: "Reviewer");
      final first = Completer<void>();
      final second = Completer<void>();
      final saved = Completer<void>();
      handoffs.nextHolds.addAll([first.future, second.future]);
      handoffRecords.holdNextSave = saved.future;
      final there = await service.changeHarnessForUser(
        agentId: agent.id,
        pluginId: "other",
        accountId: null,
        model: null,
        variant: null,
      );
      // The first summary returns while it still owns the destination; its save waits.
      first.complete();
      await pumpEventQueue();
      final back = await service.changeHarnessForUser(
        agentId: agent.id,
        pluginId: "fake",
        accountId: null,
        model: null,
        variant: null,
      );
      saved.complete();
      await pumpEventQueue();
      expect(await agents.pendingOpeningNotice(agentId: agent.id), SesoriOpeningNotice.harnessChanged);

      second.complete();
      await pumpEventQueue();
      final openings = [
        for (final delivery in notices.delivered)
          if (delivery.notice.summary == "Sesori moved Reviewer to a new conversation") delivery.sessionId,
      ];
      expect(there?.sessionId, isNot(back?.sessionId));
      expect(openings, [back?.sessionId]);
      expect(await agents.pendingOpeningNotice(agentId: agent.id), isNull);
    });

    test("an opening held before its build while a newer move began leaves that move's opening alone", () async {
      final agent = await createAgent(name: "Reviewer");
      final first = Completer<void>();
      final second = Completer<void>();
      final built = Completer<void>();
      handoffs.nextHolds.addAll([first.future, second.future]);
      notices.holdBeforeBuild = built.future;
      final there = await service.changeHarnessForUser(
        agentId: agent.id,
        pluginId: "other",
        accountId: null,
        model: null,
        variant: null,
      );
      // The first summary returns and its opening waits before its build.
      first.complete();
      await pumpEventQueue();
      final back = await service.changeHarnessForUser(
        agentId: agent.id,
        pluginId: "fake",
        accountId: null,
        model: null,
        variant: null,
      );
      notices.holdBeforeBuild = null;
      built.complete();
      await pumpEventQueue();
      expect(await agents.pendingOpeningNotice(agentId: agent.id), SesoriOpeningNotice.harnessChanged);

      second.complete();
      await pumpEventQueue();
      final openings = [
        for (final delivery in notices.delivered)
          if (delivery.notice.summary == "Sesori moved Reviewer to a new conversation") delivery.sessionId,
      ];
      expect(there?.sessionId, isNot(back?.sessionId));
      expect(openings, [back?.sessionId]);
      expect(await agents.pendingOpeningNotice(agentId: agent.id), isNull);
    });

    test("an agent resumed while its summary runs hears its work-list changes after its opening", () async {
      final agent = await createAgent(name: "Reviewer");
      await succeeded(
        tool: "pause_agent",
        sessionId: "orchestrator-a",
        arguments: {"agent_id": agent.id, "reason": "Other"},
      );
      final summarized = Completer<void>();
      handoffs.hold = summarized.future;
      final moved = await service.changeHarnessForUser(
        agentId: agent.id,
        pluginId: "other",
        accountId: null,
        model: null,
        variant: null,
      );
      await work.addItem(
        caller: const SesoriToolCaller(sessionId: "orchestrator-a"),
        agentId: agent.id,
        draft: const WorkItemDraft(
          name: "Ship the fix",
          summary: null,
          details: null,
          subtasks: [],
          dutyId: null,
          inboxItemId: null,
        ),
      );
      await succeeded(tool: "resume_agent", sessionId: "orchestrator-a", arguments: {"agent_id": agent.id});
      await pumpEventQueue();
      List<String> toMoved() => [
        for (final delivery in notices.delivered)
          if (delivery.sessionId == moved?.sessionId) delivery.notice.summary,
      ];
      // The work-list notice waits for the opening, which waits for the summary.
      expect(toMoved(), isEmpty);

      summarized.complete();
      await pumpEventQueue();
      expect(toMoved(), [
        "Sesori moved Reviewer to a new conversation",
        "Sesori changed Reviewer's work list:\n- added “Ship the fix”",
      ]);
    });

    test("a paused agent moves at once, and its opening notice waits for its resume with the summary", () async {
      final agent = await createAgent(name: "Reviewer");
      await succeeded(
        tool: "pause_agent",
        sessionId: "orchestrator-a",
        arguments: {"agent_id": agent.id, "reason": "Other"},
      );
      await pumpEventQueue();
      final delivered = notices.delivered.length;
      // Deliveries to a paused agent wait until it resumes.
      final paused = Completer<void>();
      notices.holdBeforeBuild = paused.future;

      await succeeded(
        tool: "set_agent_model",
        sessionId: "orchestrator-a",
        arguments: {"agent_id": agent.id, "harness": "other"},
      ).timeout(const Duration(seconds: 5));
      await pumpEventQueue();
      final moved = await agents.agentById(agentId: agent.id);
      if (moved == null) fail("the agent left the roster");
      expect(moved.pluginId, "other");
      expect(outages.forgotten, [moved.sessionId]);
      expect(notices.delivered, hasLength(delivered));
      expect(await agents.pendingOpeningNotice(agentId: agent.id), isNotNull);

      notices.holdBeforeBuild = null;
      paused.complete();
      await succeeded(tool: "resume_agent", sessionId: "orchestrator-a", arguments: {"agent_id": agent.id});
      await pumpEventQueue();
      expect(notices.delivered.last.sessionId, moved.sessionId);
      expect(notices.delivered.last.notice.summary, "Sesori moved Reviewer to a new conversation");
      // Written at the move, kept with the new session and read back on the resume.
      expect(handoffs.calls.single.newSessionId, moved.sessionId);
      expect(
        notices.delivered.last.notice.guidance,
        allOf(contains("A summary of your earlier conversation:\n\nThey shipped the fix."), contains("`/t/a.md`")),
      );
    });

    test(
      "a move whose page images cannot move is refused, and its images survive the old session's deletion",
      () async {
        final agent = await createAgent(name: "Reviewer");
        final imagePath = await pageImages.save(sessionId: agent.sessionId, bytes: [1, 2, 3], filename: "shot.png");
        final pageJson = jsonEncode(
          PendingPage(
            id: "page-1",
            sessionId: agent.sessionId,
            displaySessionId: null,
            title: "Pick a launch day",
            intro: null,
            sections: [
              PageSection(
                heading: null,
                body: null,
                images: [PageImage(path: imagePath, width: 1, height: 1, caption: null)],
                questions: const [],
              ),
            ],
          ).toJson(),
        );
        await db.customStatement(
          "INSERT INTO agent_pages (id, session_id, root_session_id, page_json, status, created_at) "
          "VALUES ('page-1', ?, ?, ?, 'pending', 1)",
          [agent.sessionId, agent.sessionId, pageJson],
        );
        // A folder nothing can be moved out of.
        final oldFolder = p.join(pageImagesRoot, agent.sessionId);
        await Process.run("chmod", ["555", oldFolder]);
        addTearDown(() => Process.run("chmod", ["755", oldFolder]));
        Future<String> storedImagePath() async {
          final stored = await db.customSelect("SELECT page_json FROM agent_pages").getSingle();
          final page = PendingPage.fromJson(jsonDecode(stored.read<String>("page_json")) as Map<String, dynamic>);
          return page.sections.single.images.single.path;
        }

        await expectLater(
          call(
            tool: "set_agent_model",
            sessionId: "orchestrator-a",
            arguments: {"agent_id": agent.id, "harness": "other"},
          ),
          throwsA(isA<FileSystemException>()),
        );
        expect((await agents.agentById(agentId: agent.id))?.sessionId, agent.sessionId);
        expect(await storedImagePath(), imagePath);
        expect(File(imagePath).readAsBytesSync(), [1, 2, 3]);

        // Once the images can move, the move goes through and they outlive the old session.
        await Process.run("chmod", ["755", oldFolder]);
        await succeeded(
          tool: "set_agent_model",
          sessionId: "orchestrator-a",
          arguments: {"agent_id": agent.id, "harness": "other"},
        );
        await pageImages.deleteSessions(sessionIds: [agent.sessionId]);
        expect(File(await storedImagePath()).readAsBytesSync(), [1, 2, 3]);
      },
    );

    test("POST /agents/:id/harness moves the agent, 404 for an unknown agent, 400 for its own harness", () async {
      final agent = await createAgent(name: "Reviewer");
      final handler = PostAgentHarnessHandler(agents: service);
      Future<RelayResponse> post({required String agentId, required String pluginId}) async {
        final path = "/agents/$agentId/harness";
        final request = makeRequest(
          "POST",
          path,
          body: jsonEncode(SetAgentHarnessRequest(pluginId: pluginId, model: null, accountId: null).toJson()),
        );
        expect(handler.canHandle(request), isTrue);
        try {
          return await handler.handleInternal(
            request: request,
            targetParams: handler.extractTargetParams(target: Uri.parse(path)),
          );
        } on RelayResponse catch (error) {
          return error;
        }
      }

      expect((await post(agentId: agent.id, pluginId: "fake")).status, 400);
      expect((await post(agentId: agent.id, pluginId: "missing")).status, 400);
      expect((await post(agentId: "missing", pluginId: "other")).status, 404);
      final response = await post(agentId: agent.id, pluginId: "other");
      expect(response.status, 200);
      final summary = SesoriAgentSummary.fromJson(jsonDecode(response.body ?? "") as Map<String, dynamic>);
      expect(summary.pluginId, "other");
      expect(summary.sessionId, isNot(agent.sessionId));
      // Without a model, the harness runs its default.
      expect(creation.created.last.model, isNull);
    });

    test("leaves the agent where it is when its turn does not stop, and refuses a second move meanwhile", () async {
      final agent = await createAgent(name: "Reviewer");
      continuations.failCancel = true;
      expect(
        await refused(
          tool: "set_agent_model",
          sessionId: "orchestrator-a",
          arguments: {"agent_id": agent.id, "harness": "other"},
        ),
        "The agent's running turn did not stop, so it stays on its harness. Try again in a moment.",
      );
      final stayed = await agents.agentById(agentId: agent.id);
      expect((stayed?.pluginId, stayed?.sessionId), (agent.pluginId, agent.sessionId));
      expect(creation.created, hasLength(1));

      continuations.failCancel = false;
      final first = service.changeHarnessForUser(
        agentId: agent.id,
        pluginId: "other",
        accountId: null,
        model: null,
        variant: null,
      );
      await expectLater(
        service.changeHarnessForUser(agentId: agent.id, pluginId: "other", accountId: null, model: null, variant: null),
        throwsA(
          isA<SesoriAgentRefusedException>().having(
            (error) => error.reason,
            "reason",
            SesoriAgentRefusal.moveInProgress,
          ),
        ),
      );
      expect((await first)?.pluginId, "other");
      expect(creation.created, hasLength(2));
    });

    group("with an account", () {
      Future<String?> accountOf({required SesoriAgent agent}) async =>
          (await sessionRepository.getCatalogSession(sessionId: agent.sessionId))?.accountId;

      setUp(() async {
        await accounts.add(accountId: "home", pluginId: "fake", label: "Home");
        await accounts.add(accountId: "work", pluginId: "fake", label: "Work");
        await accounts.add(accountId: "elsewhere", pluginId: "other", label: "Elsewhere");
      });

      test("puts the agent on an account alone, with a model, and back on the computer's login", () async {
        final agent = await createAgent(name: "Reviewer");
        final before = await storedDefaults(agent: agent);
        continuations.cancelledSessions.clear();
        plugin.releasedSessions.clear();

        expect(
          await succeeded(
            tool: "set_agent_model",
            sessionId: "orchestrator-a",
            arguments: {"agent_id": agent.id, "account": "work"},
          ),
          "Reviewer runs on the account work from its next turn.",
        );
        expect(await accountOf(agent: agent), "work");
        // The account switch stops the turn and lets go of the process, as the app's switch does.
        expect(continuations.cancelledSessions, [agent.sessionId]);
        expect(plugin.releasedSessions, ["backend-${agent.sessionId}"]);
        expect(await storedDefaults(agent: agent), before);

        expect(
          await succeeded(
            tool: "set_agent_model",
            sessionId: "orchestrator-a",
            arguments: {"agent_id": agent.id, "model": "provider/model/large", "effort": "high", "account": "home"},
          ),
          "Reviewer runs on provider/model/large at high effort on the account home from its next turn.",
        );
        expect(await accountOf(agent: agent), "home");
        expect(
          (await storedDefaults(agent: agent))?.model,
          const AgentModel(providerID: "provider", modelID: "model/large", variant: "high"),
        );

        expect(
          await succeeded(
            tool: "set_agent_model",
            sessionId: "orchestrator-a",
            // A strict-schema provider sends a left-out account as blank.
            arguments: {"agent_id": agent.id, "account": "", "computer_login": true},
          ),
          "Reviewer runs on the computer's own login from its next turn.",
        );
        expect(await accountOf(agent: agent), isNull);
        expect((await agents.agentById(agentId: agent.id))?.sessionId, agent.sessionId);
      });

      test("moves the agent to another harness on an account of that harness", () async {
        final agent = await createAgent(name: "Reviewer");

        expect(
          await succeeded(
            tool: "set_agent_model",
            sessionId: "orchestrator-a",
            arguments: {"agent_id": agent.id, "harness": "other", "account": "elsewhere"},
          ),
          "Reviewer moved to other on the account elsewhere in a new conversation and runs on the harness's default "
          "model. It was told to read its brief and go on with its open work.",
        );
        expect(creation.accountIds.last, "elsewhere");
      });

      test("a move by the user during the call is refused, so the call lands on the session it started on", () async {
        final agent = await createAgent(name: "Reviewer");
        final held = Completer<void>();
        final release = Completer<void>();
        optionsService.whileLoadingDynamic = () async {
          if (!held.isCompleted) held.complete();
          await release.future;
        };

        final call = succeeded(
          tool: "set_agent_model",
          sessionId: "orchestrator-a",
          arguments: {"agent_id": agent.id, "model": "provider/model/large", "computer_login": true},
        );
        await held.future;
        await expectLater(
          service.changeHarnessForUser(
            agentId: agent.id,
            pluginId: "other",
            accountId: "elsewhere",
            model: null,
            variant: null,
          ),
          throwsA(
            isA<SesoriAgentRefusedException>().having(
              (error) => error.reason,
              "reason",
              SesoriAgentRefusal.moveInProgress,
            ),
          ),
        );
        release.complete();

        expect(
          await call,
          "Reviewer runs on provider/model/large at the model's default effort on the computer's own login from its "
          "next turn.",
        );
        final stayed = await agents.agentById(agentId: agent.id);
        expect((stayed?.pluginId, stayed?.sessionId), (agent.pluginId, agent.sessionId));
        expect(creation.created, hasLength(1));
      });

      test("a move reports the computer's login when the account is removed during it", () async {
        final agent = await createAgent(name: "Reviewer");
        creation.whileCreating = () => accounts.delete(accountId: "elsewhere");

        expect(
          await succeeded(
            tool: "set_agent_model",
            sessionId: "orchestrator-a",
            arguments: {"agent_id": agent.id, "harness": "other", "account": "elsewhere"},
          ),
          "Reviewer moved to other on the computer's own login in a new conversation and runs on the harness's "
          "default model. It was told to read its brief and go on with its open work.",
        );
        final moved = await agents.agentById(agentId: agent.id) ?? fail("the agent left the roster");
        expect(await accountOf(agent: moved), isNull);
      });

      test("refuses an unknown account, naming the harness's accounts, and changes nothing", () async {
        final agent = await createAgent(name: "Reviewer");
        final before = await storedDefaults(agent: agent);
        continuations.cancelledSessions.clear();

        for (final arguments in [
          {"agent_id": agent.id, "account": "missing"},
          // Another harness's account is unknown to the agent's.
          {"agent_id": agent.id, "account": "elsewhere"},
          {"agent_id": agent.id, "model": "provider/model/large", "account": "missing"},
        ]) {
          expect(
            await refused(tool: "set_agent_model", sessionId: "orchestrator-a", arguments: arguments),
            "That harness has no such account. Its accounts: Home (account: home), Work (account: work).",
            reason: "$arguments",
          );
        }
        expect(
          await refused(
            tool: "set_agent_model",
            sessionId: "orchestrator-a",
            arguments: {"agent_id": agent.id, "harness": "other", "account": "work"},
          ),
          "That harness has no such account. Its accounts: Elsewhere (account: elsewhere).",
        );
        await expectLater(
          call(
            tool: "set_agent_model",
            sessionId: "orchestrator-a",
            arguments: {"agent_id": agent.id, "account": "work", "computer_login": true},
          ),
          throwsA(isA<InvalidToolArguments>()),
        );

        expect(await accountOf(agent: agent), isNull);
        expect(await storedDefaults(agent: agent), before);
        expect(continuations.cancelledSessions, isEmpty);
        expect(creation.created, hasLength(1));
      });
    });

    test("refuses a call with neither a model nor another harness", () async {
      final agent = await createAgent(name: "Reviewer");
      for (final arguments in [
        {"agent_id": agent.id},
        {"agent_id": agent.id, "harness": "fake"},
      ]) {
        expect(
          await refused(tool: "set_agent_model", sessionId: "orchestrator-a", arguments: arguments),
          "Give a model, a harness, an account, or several.",
        );
      }
      expect(creation.created, hasLength(1));
    });
  });

  test("create_agent refuses a taken name, a harness that cannot run it, and a role over 4 KB", () async {
    await createAgent(name: "SEO");
    Map<String, Object?> agent({String name = "Billing", String role = "Bill.", String harness = "fake"}) => {
      "name": name,
      "role": role,
      "harness": harness,
    };

    for (final (arguments, text) in [
      (agent(name: "seo"), "Your profile already has a member of that name; pick another."),
      (agent(name: "sesori"), "Your profile already has a member of that name; pick another."),
      (agent(name: "x" * 41), "name is longer than 40 characters."),
      (agent(harness: "codex"), "That harness cannot run an agent. Pick one from list_harnesses."),
      (agent(role: "a" * 4097), "role is longer than 4096 bytes."),
      ({...agent(), "label": "y" * 41}, "label is longer than 40 characters."),
      (
        {...agent(), "model": "provider/model/large", "effort": "max"},
        "That model does not offer that effort. Leave effort out for the model's default.",
      ),
      (
        {...agent(), "model": "provider/model/small"},
        "That harness does not offer that model. list_harnesses with harness lists its models.",
      ),
    ]) {
      final result = await call(tool: "create_agent", sessionId: "orchestrator-a", arguments: arguments);
      expect(result.text, text, reason: "$arguments");
    }
    // The MCP dispatcher words argument errors for every group.
    expect(
      call(tool: "create_agent", sessionId: "orchestrator-a", arguments: {...agent(), "model": "large"}),
      throwsA(isA<InvalidToolArguments>()),
    );
    expect(
      call(tool: "create_agent", sessionId: "orchestrator-a", arguments: {...agent(), "effort": "high"}),
      throwsA(isA<InvalidToolArguments>().having((error) => error.reason, "reason", contains("effort needs a model"))),
    );
    expect(
      call(tool: "create_agent", sessionId: "orchestrator-a", arguments: {...agent(), "harnes": "fake"}),
      throwsA(
        isA<InvalidToolArguments>().having((error) => error.reason, "reason", contains("harnes is not an argument")),
      ),
    );
    expect(creation.created, hasLength(1));

    // Another profile may reuse the name.
    await succeeded(
      tool: "create_agent",
      sessionId: "orchestrator-b",
      arguments: {"name": "SEO", "role": "Rank.", "harness": "fake"},
    );
  });

  test("create_agent starts an agent at the effort asked for, or at the model's default", () async {
    for (final (name, effort, stored) in [("SEO", "high", "high"), ("Billing", "", "low")]) {
      await succeeded(
        tool: "create_agent",
        sessionId: "orchestrator-a",
        arguments: {
          "name": name,
          "role": "Work.",
          "harness": "fake",
          "model": "provider/model/large",
          "effort": effort,
        },
      );
      final agent = (await agents.membersOfProfile(profileId: profileA)).singleWhere((member) => member.name == name);
      final session = await db.sessionDao.getSession(sessionId: agent.sessionId);
      expect(
        session?.lastAgentModel,
        AgentModel(providerID: "provider", modelID: "model/large", variant: stored),
      );
    }
  });

  test("list_harnesses with a harness lists its models and efforts", () async {
    Future<String> models({required String harness}) =>
        succeeded(tool: "list_harnesses", sessionId: "orchestrator-a", arguments: {"harness": harness});

    expect(
      await models(harness: "fake"),
      "- fake (harness: fake)\n  Models:\n  - provider/model/large; efforts: low, high (default: low)",
    );

    // An old list is read anew, and still serves when that fails.
    optionsService
      ..dynamicOutcome = SessionOptionsAvailable(response: _offering.response.copyWith(stale: true))
      ..refreshOutcome = SessionOptionsAvailable(
        response: _offering.response.copyWith(
          providers: const ProviderListResponse(items: [], connectedOnly: true),
        ),
      );
    expect(await models(harness: "fake"), "- fake (harness: fake)\n  It lists no models now.");
    optionsService.refreshOutcome = const SessionOptionsCacheUnavailable();
    expect(await models(harness: "fake"), contains("provider/model/large"));

    optionsService.dynamicOutcome = const SessionOptionsCacheUnavailable();
    expect(await models(harness: "fake"), "- fake (harness: fake)\n  Its models could not be read now.");

    expect(
      await refused(tool: "list_harnesses", sessionId: "orchestrator-a", arguments: {"harness": "codex"}),
      "That harness cannot run an agent. Pick one from list_harnesses.",
    );
  });

  test("update_agent renames an agent and changes its label, with create_agent's checks", () async {
    final seo = await createAgent(name: "SEO");
    final billing = await createAgent(name: "Billing");
    Future<String> update({required String agentId, required Map<String, Object?> change}) =>
        succeeded(tool: "update_agent", sessionId: "orchestrator-a", arguments: {"agent_id": agentId, ...change});

    expect(
      await update(agentId: seo.id, change: {"name": " Search "}),
      "Updated the agent:\n- Search (id: ${seo.id})\n  harness: fake\n  running",
    );
    await update(agentId: seo.id, change: {"label": "growth"});
    // A name in another case is its own, so the agent may take it.
    await update(agentId: seo.id, change: {"name": "SEARCH", "label": ""});
    final updated = await agents.agentById(agentId: seo.id);
    expect((updated?.name, updated?.label), ("SEARCH", "growth"));

    for (final (arguments, text) in [
      ({"agent_id": billing.id, "name": "search"}, "Your profile already has a member of that name; pick another."),
      ({"agent_id": billing.id, "name": "sesori"}, "Your profile already has a member of that name; pick another."),
      ({"agent_id": billing.id, "name": "x" * 41}, "name is longer than 40 characters."),
      ({"agent_id": billing.id, "label": "y" * 41}, "label is longer than 40 characters."),
      (
        {"agent_id": "agent-missing", "name": "Ledger"},
        "Your profile has no agent of that id. Find ids with list_agents.",
      ),
    ]) {
      expect(await refused(tool: "update_agent", sessionId: "orchestrator-a", arguments: arguments), text);
    }
    expect(
      await refused(tool: "update_agent", sessionId: seo.sessionId, arguments: {"agent_id": billing.id, "name": "X"}),
      "Only Sesori, the orchestrator, can do this.",
    );
    expect(
      call(tool: "update_agent", sessionId: "orchestrator-a", arguments: {"agent_id": billing.id, "name": " "}),
      throwsA(isA<InvalidToolArguments>().having((error) => error.reason, "reason", "Give name, label or both.")),
    );
    expect((await agents.agentById(agentId: billing.id))?.name, "Billing");

    // The roster the app reloads once Sesori's turn ends.
    final roster = await service.agentList(profileId: profileA);
    expect(
      [for (final agent in roster.agents) (agent.name, agent.label)],
      [
        ("SEARCH", "growth"),
        ("Billing", null),
      ],
    );
  });

  test("parallel update_agent calls keep each other's field and give a name to only one agent", () async {
    final seo = await createAgent(name: "SEO");
    final billing = await createAgent(name: "Billing");
    Future<SesoriToolResult> update({required String agentId, required Map<String, Object?> change}) =>
        call(tool: "update_agent", sessionId: "orchestrator-a", arguments: {"agent_id": agentId, ...change});

    await Future.wait([
      update(agentId: seo.id, change: {"name": "Search"}),
      update(agentId: seo.id, change: {"label": "growth"}),
    ]);
    final updated = await agents.agentById(agentId: seo.id);
    expect((updated?.name, updated?.label), ("Search", "growth"));

    final results = await Future.wait([
      update(agentId: seo.id, change: {"name": "Ledger"}),
      update(agentId: billing.id, change: {"name": "ledger"}),
    ]);
    expect([for (final result in results) result is SesoriToolSuccess], [true, false]);
    expect(results.last.text, "Your profile already has a member of that name; pick another.");
    expect((await agents.agentById(agentId: billing.id))?.name, "Billing");
  });

  test("create_agent refuses a harness that turns out not to carry the tools once started", () async {
    final gate = Completer<void>();
    runtime.useGate = gate.future;
    final created = call(
      tool: "create_agent",
      sessionId: "orchestrator-a",
      arguments: {"name": "SEO", "role": "Rank.", "harness": "fake"},
    );
    await pumpEventQueue();
    runtime.sesoriToolsPluginIds.clear();
    gate.complete();

    expect((await created).text, "That harness cannot run an agent. Pick one from list_harnesses.");
    expect(creation.created, isEmpty);
  });

  test("list_harnesses and create_agent say why a harness cannot start now", () async {
    const settings = "in the Sesori app under Settings > Harnesses";
    for (final (state, setup, reason) in [
      (
        const PluginRuntimeBlocked(),
        const PluginSetupAuthenticationRequired(actionHint: null),
        "it needs sign-in; the user can sign in $settings",
      ),
      (
        const PluginRuntimeBlocked(),
        const PluginSetupRuntimeMissing(actionHint: null),
        "it is not installed; the user can install it $settings",
      ),
      (
        const PluginRuntimeFailed(userFacingReason: null),
        const PluginSetupReady(),
        "it failed to start; the user can restart it $settings",
      ),
    ]) {
      runtime.emitRuntimeState(pluginId: "fake", state: state, setup: setup);
      await pumpEventQueue();

      expect(
        await succeeded(tool: "list_harnesses", sessionId: "orchestrator-a"),
        "- fake (harness: fake), cannot start now: $reason\n- other (harness: other)",
      );
      expect(
        await refused(
          tool: "create_agent",
          sessionId: "orchestrator-a",
          arguments: {"name": "SEO", "role": "Rank.", "harness": "fake"},
        ),
        "That harness cannot start a session now: $reason.",
      );
    }
    expect(creation.created, isEmpty);
  });

  test("list_harnesses lists each harness's accounts and create_agent starts on the one asked for", () async {
    // Added in id order, so a shared creation time keeps the same order.
    await accounts.add(accountId: "home", pluginId: "fake", label: "Home");
    await accounts.add(accountId: "work", pluginId: "fake", label: "Work");

    expect(
      await succeeded(tool: "list_harnesses", sessionId: "orchestrator-a"),
      "- fake (harness: fake); accounts: Home (account: home), Work (account: work)\n- other (harness: other)",
    );
    await succeeded(
      tool: "create_agent",
      sessionId: "orchestrator-a",
      arguments: {"name": "SEO", "role": "Rank.", "harness": "fake", "account": "work"},
    );
    expect(
      await refused(
        tool: "create_agent",
        sessionId: "orchestrator-a",
        arguments: {"name": "Ads", "role": "Buy.", "harness": "fake", "account": "missing"},
      ),
      "That harness has no such account. Its accounts: Home (account: home), Work (account: work).",
    );
    expect(creation.accountIds, ["work"]);
    expect((await agents.membersOfProfile(profileId: profileA)).map((member) => member.name), ["Sesori", "SEO"]);
  });

  test("each tool checks the caller's role and keeps the orchestrator to its own profile", () async {
    final seo = await createAgent(name: "SEO");
    await succeeded(tool: "pause_self", sessionId: seo.sessionId, arguments: {"reason": "Waiting on access"});

    for (final tool in ["get_brief", "list_harnesses", "list_agents"]) {
      expect(await refused(tool: tool, sessionId: "plain"), "Only Sesori and its agents use these tools.");
    }
    expect(await refused(tool: "list_agents", sessionId: seo.sessionId), "Only Sesori, the orchestrator, can do this.");
    // An agent picks a one-off task's harness from it.
    expect(await succeeded(tool: "list_harnesses", sessionId: seo.sessionId), contains("harness: fake"));
    expect(
      await refused(
        tool: "create_agent",
        sessionId: seo.sessionId,
        arguments: {"name": "Helper", "role": "Help.", "harness": "fake"},
      ),
      "Only Sesori, the orchestrator, can do this.",
    );
    expect(
      await refused(tool: "resume_agent", sessionId: seo.sessionId, arguments: {"agent_id": seo.id}),
      "Only Sesori, the orchestrator, can do this.",
    );
    expect(
      await refused(tool: "pause_self", sessionId: "orchestrator-a", arguments: {"reason": "Tired"}),
      "Only an agent can pause itself; Sesori cannot be paused.",
    );

    expect(
      await succeeded(tool: "list_agents", sessionId: "orchestrator-b"),
      "Your profile has no agents yet. Start one with create_agent.",
    );
    final orchestratorA = await agents.agentForSession(sessionId: "orchestrator-a");
    for (final agentId in [seo.id, orchestratorA?.id, "agent-missing"]) {
      expect(
        await refused(tool: "resume_agent", sessionId: "orchestrator-b", arguments: {"agent_id": agentId}),
        "Your profile has no agent of that id. Find ids with list_agents.",
      );
    }
    expect((await agents.agentById(agentId: seo.id))?.pause?.reason, "Waiting on access");
  });

  test("an agent pauses itself until the orchestrator resumes it", () async {
    final seo = await createAgent(name: "SEO");

    expect(
      await succeeded(tool: "pause_self", sessionId: seo.sessionId, arguments: {"reason": "Blocked on review"}),
      "You are paused (Blocked on review) until Sesori resumes you. End your turn now.",
    );
    // A second pause keeps the first.
    await succeeded(tool: "pause_self", sessionId: seo.sessionId, arguments: {"reason": "Still blocked"});
    expect(
      (await agents.agentById(agentId: seo.id))?.pause,
      isA<SesoriAgentPause>()
          .having((pause) => pause.reason, "reason", "Blocked on review")
          .having((pause) => pause.pausedAt, "pausedAt", DateTime.utc(2026, 12, 8, 9))
          .having((pause) => pause.pausedBy, "pausedBy", SesoriAgentPauser.self),
    );
    expect(
      await succeeded(tool: "get_brief", sessionId: seo.sessionId),
      contains("You paused yourself (Blocked on review)."),
    );
    expect(
      await succeeded(tool: "list_agents", sessionId: "orchestrator-a"),
      endsWith("  paused by itself (Blocked on review)\n  account: the computer's own login"),
    );
    await work.addItem(
      caller: const SesoriToolCaller(sessionId: "orchestrator-a"),
      agentId: seo.id,
      draft: const WorkItemDraft(
        name: "Ship the fix",
        summary: null,
        details: null,
        subtasks: [],
        dutyId: null,
        inboxItemId: null,
      ),
    );
    await pumpEventQueue();
    // Only the opening notice reached it.
    expect(notices.delivered, hasLength(1));

    expect(
      await succeeded(tool: "resume_agent", sessionId: "orchestrator-a", arguments: {"agent_id": seo.id}),
      "Resumed SEO.",
    );
    expect((await agents.agentById(agentId: seo.id))?.pause, isNull);
    await pumpEventQueue();
    expect(
      [
        for (final delivery in notices.delivered.skip(1))
          if (delivery.sessionId == seo.sessionId) delivery.notice.summary,
      ],
      ["Sesori changed SEO's work list:\n- added “Ship the fix”"],
    );
    expect(
      await refused(tool: "resume_agent", sessionId: "orchestrator-a", arguments: {"agent_id": seo.id}),
      "That agent is not paused.",
    );
  });

  test("Sesori pauses an agent with pause_agent and keeps a pause that is already there", () async {
    final seo = await createAgent(name: "SEO");

    expect(
      await succeeded(
        tool: "pause_agent",
        sessionId: "orchestrator-a",
        arguments: {"agent_id": seo.id, "reason": "Waiting on the launch"},
      ),
      "Paused SEO. Resume it with resume_agent.",
    );
    // An agent waiting on a quota reset gets no "Continue." while paused.
    expect(continuations.cancelledSessions, [seo.sessionId]);
    expect(
      await succeeded(
        tool: "pause_agent",
        sessionId: "orchestrator-a",
        arguments: {"agent_id": seo.id, "reason": "Other"},
      ),
      "SEO was already paused by Sesori (Waiting on the launch); that pause stays.",
    );
    // A second pause stops the turn again, in case the first stop did not take.
    expect(continuations.cancelledSessions, [seo.sessionId, seo.sessionId]);
    continuations.failCancel = true;
    expect(
      await succeeded(
        tool: "pause_agent",
        sessionId: "orchestrator-a",
        arguments: {"agent_id": seo.id, "reason": "Other"},
      ),
      "SEO was already paused by Sesori (Waiting on the launch); that pause stays. It takes no new work, but its "
      "current turn could not be stopped; call pause_agent again to retry.",
    );
    continuations.failCancel = false;
    expect(
      (await agents.agentById(agentId: seo.id))?.pause,
      isA<SesoriAgentPause>()
          .having((pause) => pause.reason, "reason", "Waiting on the launch")
          .having((pause) => pause.pausedBy, "pausedBy", SesoriAgentPauser.sesori),
    );
    expect(
      await succeeded(tool: "get_brief", sessionId: seo.sessionId),
      contains("Sesori paused you (Waiting on the launch). Do nothing until you are resumed."),
    );
    expect(
      await succeeded(tool: "list_agents", sessionId: "orchestrator-a"),
      endsWith("  paused by Sesori (Waiting on the launch)\n  account: the computer's own login"),
    );
    expect(
      await refused(
        tool: "pause_agent",
        sessionId: "orchestrator-b",
        arguments: {"agent_id": seo.id, "reason": "Mine"},
      ),
      "Your profile has no agent of that id. Find ids with list_agents.",
    );
    expect(
      await succeeded(tool: "resume_agent", sessionId: "orchestrator-a", arguments: {"agent_id": seo.id}),
      "Resumed SEO.",
    );
  });

  test("the user pauses and resumes an agent from the app, and Sesori cannot resume it", () async {
    final seo = await createAgent(name: "SEO");
    await succeeded(tool: "pause_self", sessionId: seo.sessionId, arguments: {"reason": "Blocked on review"});

    expect(await service.pauseForUser(agentId: "agent-missing"), isNull);
    // An agent already paused keeps its pause.
    expect(
      (await service.pauseForUser(agentId: seo.id))?.pause,
      isA<SesoriAgentPauseSummary>().having((pause) => pause.pausedBy, "pausedBy", SesoriAgentPausedBy.self),
    );
    await service.resumeForUser(agentId: seo.id);

    continuations.cancelledSessions.clear();
    final paused = await service.pauseForUser(agentId: seo.id);
    expect(continuations.cancelledSessions, [seo.sessionId]);
    expect(
      paused?.pause,
      isA<SesoriAgentPauseSummary>()
          .having((pause) => pause.pausedBy, "pausedBy", SesoriAgentPausedBy.user)
          .having((pause) => pause.reason, "reason", "Paused from the app"),
    );
    expect(
      await succeeded(tool: "get_brief", sessionId: seo.sessionId),
      contains("The user paused you. Do nothing until you are resumed."),
    );
    expect(
      await succeeded(tool: "list_agents", sessionId: "orchestrator-a"),
      endsWith("  paused by the user\n  account: the computer's own login"),
    );
    expect(
      await refused(tool: "resume_agent", sessionId: "orchestrator-a", arguments: {"agent_id": seo.id}),
      "The user paused that agent, so only they can resume it, from the app. Ask them in your chat if it should go on.",
    );
    expect(
      await succeeded(
        tool: "pause_agent",
        sessionId: "orchestrator-a",
        arguments: {"agent_id": seo.id, "reason": "Mine"},
      ),
      "SEO was already paused by the user; that pause stays.",
    );

    expect((await service.resumeForUser(agentId: seo.id))?.pause, isNull);
    expect((await service.resumeForUser(agentId: seo.id))?.pause, isNull);
    expect(await service.resumeForUser(agentId: "agent-missing"), isNull);
  });

  Future<SesoriDuty> dutyOf({required SesoriAgent owner, required String name}) => duties.create(
    profileId: profileA,
    ownerAgentId: owner.id,
    name: name,
    category: null,
    projects: const [],
    cadence: const DutyCadence.scheduled(
      schedule: TaskSchedule.daily(time: TaskTimeOfDay(hour: 9, minute: 0)),
      timeZone: "Europe/Bucharest",
    ),
    template: WorkTemplate(name: name, summary: null, details: null, subtasks: const [], command: null),
    enabled: true,
    nextDueAt: null,
    needsReassignment: false,
    now: DateTime.utc(2026, 12, 8, 8),
    secretId: null,
  );

  test("merge_agent refuses an unknown or retired agent, the same agent twice and a paused target", () async {
    final seo = await createAgent(name: "SEO");
    final docs = await createAgent(name: "Docs");
    Future<String> merge({required String sessionId, required String from, required String into}) =>
        refused(tool: "merge_agent", sessionId: sessionId, arguments: {"agent_id": from, "into_agent_id": into});

    expect(await merge(sessionId: seo.sessionId, from: seo.id, into: docs.id), isNotEmpty);
    expect(
      await merge(sessionId: "orchestrator-b", from: seo.id, into: docs.id),
      "Your profile has no agent of that id. Find ids with list_agents.",
    );
    expect(
      await merge(sessionId: "orchestrator-a", from: seo.id, into: seo.id),
      "An agent cannot be merged into itself.",
    );
    await succeeded(tool: "pause_self", sessionId: docs.sessionId, arguments: {"reason": "Blocked"});
    expect(
      await merge(sessionId: "orchestrator-a", from: seo.id, into: docs.id),
      "The agent to merge into is paused; it must be resumed first (resume_agent, or the user if they paused it).",
    );
    await agents.retire(agentId: docs.id);
    expect(
      await merge(sessionId: "orchestrator-a", from: seo.id, into: docs.id),
      "Your profile has no agent of that id. Find ids with list_agents.",
    );
    expect(sends.calls, isEmpty);
  });

  test("merge_agent hands one agent to another, then moves its work and duties and retires it", () async {
    final seo = await createAgent(name: "SEO");
    final docs = await createAgent(name: "Docs");
    final duty = await dutyOf(owner: seo, name: "Audit pages");
    await work.addItem(
      caller: const SesoriToolCaller(sessionId: "orchestrator-a"),
      agentId: seo.id,
      draft: const WorkItemDraft(
        name: "Ship the fix",
        summary: "Small",
        details: null,
        subtasks: ["One", "Two"],
        dutyId: null,
        inboxItemId: null,
      ),
    );
    final item = (await work.openItemsOf(member: seo)).single;
    await work.completeSubtask(
      caller: const SesoriToolCaller(sessionId: "orchestrator-a"),
      agentId: seo.id,
      itemId: item.id,
      subtaskId: item.subtasks.first.id,
    );
    final handedOff = Completer<void>();
    sends.next = handedOff.future;

    expect(
      await succeeded(
        tool: "merge_agent",
        sessionId: "orchestrator-a",
        arguments: {"agent_id": seo.id, "into_agent_id": docs.id},
      ),
      "Merging SEO into Docs: SEO is writing its handoff summary. You get a notice once Docs has it, or if the merge "
      "fails.",
    );
    expect(sends.calls, [(seo.sessionId, docs.sessionId)]);
    // Nothing moves before Docs has the handoff.
    expect(await agents.agentById(agentId: seo.id), isNotNull);
    final before = notices.delivered.length;

    handedOff.complete();
    await pumpEventQueue();

    expect(await agents.agentById(agentId: seo.id), isNull);
    expect((await duties.get(dutyId: duty.id))?.ownerAgentId, docs.id);
    expect(secretRuns.retired, [seo.id], reason: "its waiting secret requests are withdrawn");
    final carried = (await work.openItemsOf(member: docs)).single;
    expect(carried.name, "Ship the fix");
    expect(carried.summary, "Small");
    expect([for (final subtask in carried.subtasks) subtask.text], ["Two"]);
    final toSesori = [
      for (final delivery in notices.delivered.skip(before))
        if (delivery.sessionId == "orchestrator-a") delivery.notice,
    ];
    expect(toSesori.single.summary, "Merged SEO into Docs.");
    expect(
      toSesori.single.guidance,
      "Docs has SEO's handoff summary and transcript, and SEO is retired. Its duties are Docs's now: Audit pages. "
      "Its open work is on Docs's list now: Ship the fix.",
    );
  });

  test("merge_agent carries a blocked item over with its block and waits", () async {
    const sesori = SesoriToolCaller(sessionId: "orchestrator-a");
    final seo = await createAgent(name: "SEO");
    final docs = await createAgent(name: "Docs");
    final added = await work.addItem(
      caller: sesori,
      agentId: seo.id,
      draft: const WorkItemDraft(
        name: "Publish the post",
        summary: null,
        details: null,
        subtasks: [],
        dutyId: null,
        inboxItemId: null,
      ),
    );
    final blocked = await work.blockItem(
      caller: sesori,
      agentId: seo.id,
      itemId: added.item.id,
      reason: "After the launch",
      waitingOn: [WorkLinkRequestTime(at: clock.now().add(const Duration(days: 1)))],
    );

    await succeeded(
      tool: "merge_agent",
      sessionId: "orchestrator-a",
      arguments: {"agent_id": seo.id, "into_agent_id": docs.id},
    );
    await pumpEventQueue();

    final carried = (await work.openItemsOf(member: docs)).single;
    expect(carried.name, "Publish the post");
    expect(carried.state, blocked.item.state);
  });

  test("merge_agent points waits on a carried item at its copy", () async {
    const sesori = SesoriToolCaller(sessionId: "orchestrator-a");
    final seo = await createAgent(name: "SEO");
    final docs = await createAgent(name: "Docs");
    final ops = await createAgent(name: "Ops");
    Future<WorkItem> add({required SesoriAgent owner, required String name}) async => (await work.addItem(
      caller: sesori,
      agentId: owner.id,
      draft: WorkItemDraft(
        name: name,
        summary: null,
        details: null,
        subtasks: const [],
        dutyId: null,
        inboxItemId: null,
      ),
    )).item;
    final draft = await add(owner: seo, name: "Draft the post");
    final publish = await add(owner: seo, name: "Publish the post");
    final announce = await add(owner: ops, name: "Announce the post");
    for (final (owner, item) in [(seo, publish), (ops, announce)]) {
      await work.blockItem(
        caller: sesori,
        agentId: owner.id,
        itemId: item.id,
        reason: "After the draft",
        waitingOn: [WorkLinkRequestWorkItem(agentId: seo.id, itemId: draft.id)],
      );
    }

    await succeeded(
      tool: "merge_agent",
      sessionId: "orchestrator-a",
      arguments: {"agent_id": seo.id, "into_agent_id": docs.id},
    );
    await pumpEventQueue();
    Future<WorkItem> copy({required String name}) async =>
        (await work.openItemsOf(member: docs)).firstWhere((item) => item.name == name);
    final draftCopy = await copy(name: "Draft the post");
    await work.completeItems(caller: sesori, agentId: docs.id, itemIds: [draftCopy.id], note: null);

    expect((await copy(name: "Publish the post")).state, isA<WorkItemOpen>());
    expect((await work.openItemsOf(member: ops)).single.state, isA<WorkItemOpen>());
    // The retired SEO's own rows are left as they were.
    final original = (await work.openItemsOf(member: seo)).firstWhere((item) => item.name == "Publish the post");
    expect(
      original.state,
      isA<WorkItemBlocked>().having(
        (state) => state.block.until,
        "until",
        WorkUnblock.links(
          links: [WorkLinkWorkItem(agentId: seo.id, itemId: draft.id, itemName: "Draft the post", resolution: null)],
        ),
      ),
    );
  });

  test("a failed merge changes nothing and tells Sesori why", () async {
    final seo = await createAgent(name: "SEO");
    final docs = await createAgent(name: "Docs");
    final duty = await dutyOf(owner: seo, name: "Audit pages");
    sends.failure = const SessionSendRejectedException(
      code: SendToSessionErrorCode.sourceBusy,
      userFacingReason: null,
      cause: null,
      causeStackTrace: null,
    );

    await succeeded(
      tool: "merge_agent",
      sessionId: "orchestrator-a",
      arguments: {"agent_id": seo.id, "into_agent_id": docs.id},
    );
    await pumpEventQueue();

    expect(await agents.agentById(agentId: seo.id), isNotNull);
    expect((await duties.get(dutyId: duty.id))?.ownerAgentId, seo.id);
    expect(notices.delivered.last.sessionId, "orchestrator-a");
    expect(
      notices.delivered.last.notice.summary,
      "SEO wasn't merged into Docs.\n\nSEO keeps its conversation, work and duties.",
    );
  });

  test("a target paused while the summary is written gets no handoff, and the source stays", () async {
    final seo = await createAgent(name: "SEO");
    final docs = await createAgent(name: "Docs");
    final handedOff = Completer<void>();
    sends.next = handedOff.future;

    await succeeded(
      tool: "merge_agent",
      sessionId: "orchestrator-a",
      arguments: {"agent_id": seo.id, "into_agent_id": docs.id},
    );
    await succeeded(tool: "pause_self", sessionId: docs.sessionId, arguments: {"reason": "Blocked"});
    handedOff.complete();
    await pumpEventQueue();

    expect(await agents.agentById(agentId: seo.id), isNotNull);
    expect(
      notices.delivered.last.notice.summary,
      "SEO wasn't merged into Docs.\n\nDocs was paused meanwhile. SEO keeps its conversation, work and duties.",
    );
  });

  for (final moved in ["source", "target"]) {
    test("a $moved moved to another profile before the handoff gets no handoff, and nothing moves", () async {
      final seo = await createAgent(name: "SEO");
      final docs = await createAgent(name: "Docs");
      final duty = await dutyOf(owner: seo, name: "Audit pages");
      final summaryWritten = Completer<void>();
      sends.next = summaryWritten.future;

      await succeeded(
        tool: "merge_agent",
        sessionId: "orchestrator-a",
        arguments: {"agent_id": seo.id, "into_agent_id": docs.id},
      );
      await agents.moveToProfile(agentId: moved == "source" ? seo.id : docs.id, toProfileId: profileB);
      summaryWritten.complete();
      await pumpEventQueue();

      expect((await agents.agentIncludingRetired(agentId: seo.id))?.retiredAt, isNull);
      expect((await duties.get(dutyId: duty.id))?.ownerAgentId, seo.id);
      final last = notices.delivered.lastWhere((delivery) => delivery.sessionId == "orchestrator-a");
      expect(
        last.notice.summary,
        moved == "source"
            ? "SEO wasn't merged into Docs.\n\nSEO was retired or moved to another profile meanwhile. "
                  "SEO keeps its conversation, work and duties."
            : "SEO wasn't merged into Docs.\n\nDocs was moved to another profile meanwhile. "
                  "SEO keeps its conversation, work and duties.",
      );
    });

    test("a $moved moved to another profile during the summary stops the merge before anything moves", () async {
      final seo = await createAgent(name: "SEO");
      final docs = await createAgent(name: "Docs");
      final duty = await dutyOf(owner: seo, name: "Audit pages");
      sends.afterTargetCheck = () =>
          agents.moveToProfile(agentId: moved == "source" ? seo.id : docs.id, toProfileId: profileB);

      await succeeded(
        tool: "merge_agent",
        sessionId: "orchestrator-a",
        arguments: {"agent_id": seo.id, "into_agent_id": docs.id},
      );
      await pumpEventQueue();

      expect((await agents.agentIncludingRetired(agentId: seo.id))?.retiredAt, isNull);
      expect((await duties.get(dutyId: duty.id))?.ownerAgentId, seo.id);
      final movedName = moved == "source" ? "SEO was retired or" : "Docs was";
      final last = notices.delivered.lastWhere((delivery) => delivery.sessionId == "orchestrator-a");
      expect(last.notice.summary, startsWith("SEO wasn't fully merged into Docs.\n\n$movedName"));
    });
  }

  test("duties of a target retired right after its handoff go to Sesori, and the notice says so", () async {
    final seo = await createAgent(name: "SEO");
    final docs = await createAgent(name: "Docs");
    final duty = await dutyOf(owner: seo, name: "Audit pages");
    sends.afterTargetCheck = () => agents.retire(agentId: docs.id);

    await succeeded(
      tool: "merge_agent",
      sessionId: "orchestrator-a",
      arguments: {"agent_id": seo.id, "into_agent_id": docs.id},
    );
    await pumpEventQueue();

    expect((await duties.get(dutyId: duty.id))?.ownerAgentId, isNull);
    expect(notices.delivered.last.notice.guidance, contains("Its duties are yours now: Audit pages."));
  });

  test("a target retired just before the source's retirement transaction never gets its duties", () async {
    final seo = await createAgent(name: "SEO");
    final docs = await createAgent(name: "Docs");
    final duty = await dutyOf(owner: seo, name: "Audit pages");
    duties.beforeTransaction = () => agents.retire(agentId: docs.id);

    await succeeded(
      tool: "merge_agent",
      sessionId: "orchestrator-a",
      arguments: {"agent_id": seo.id, "into_agent_id": docs.id},
    );
    await pumpEventQueue();

    expect((await duties.get(dutyId: duty.id))?.ownerAgentId, isNull);
    expect(notices.delivered.last.notice.guidance, contains("Its duties are yours now: Audit pages."));
  });

  test("merge_agent drops the source's waiting opening notice", () async {
    final turnEnds = Completer<void>();
    notices.hold = turnEnds.future;
    await succeeded(
      tool: "create_agent_from_session",
      sessionId: "orchestrator-a",
      arguments: {"session_id": "plain", "name": "Docs", "role": "Finish the docs pass."},
    );
    final source = await agents.agentForSession(sessionId: "plain") ?? fail("no agent");
    notices.hold = null;
    final target = await createAgent(name: "SEO");
    sends.next = Completer<void>().future;

    await succeeded(
      tool: "merge_agent",
      sessionId: "orchestrator-a",
      arguments: {"agent_id": source.id, "into_agent_id": target.id},
    );
    // Its delivery, still waiting for the session's turn to end, finds
    // nothing left to send.
    expect(await agents.pendingOpeningNotice(agentId: source.id), isNull);
    turnEnds.complete();
  });

  group("a notice kept for an agent", () {
    late SesoriAgent seo;

    /// The harness of its session takes nothing.
    setUp(() async {
      seo = await createAgent(name: "SEO");
      notices.droppedSessionIds.add(seo.sessionId);
      await keptNotices.deliver(
        sessionId: seo.sessionId,
        timing: SessionNoticeTiming.derived,
        kind: KeptNoticeKind.secretRun,
        notice: const SessionNotice(summary: "It ran", guidance: "Output", reference: null, detail: null),
        secretId: null,
      );
      await pumpEventQueue();
    });

    Future<int> stored() async {
      final rows = await SesoriToolRecordDao(database: db).listSessionRecords(groupId: "kept_notices");
      return rows.length;
    }

    List<String> toldIn({required String sessionId}) => [
      for (final delivered in notices.delivered)
        if (delivered.sessionId == sessionId && delivered.notice.summary == "It ran") delivered.sessionId,
    ];

    test("follows it to another harness", () async {
      expect(await stored(), 1);
      await service.changeHarnessForUser(
        agentId: seo.id,
        pluginId: "other",
        accountId: null,
        model: null,
        variant: null,
      );
      await pumpEventQueue();
      final moved = await agents.agentById(agentId: seo.id) ?? fail("the agent left the roster");

      expect(moved.sessionId, isNot(seo.sessionId));
      expect(toldIn(sessionId: moved.sessionId), hasLength(1));
      expect(toldIn(sessionId: seo.sessionId), isEmpty);
      expect(await stored(), 0);
    });

    test("goes when it is retired", () async {
      await service.retireAgent(
        caller: const SesoriToolCaller(sessionId: "orchestrator-a"),
        agentId: seo.id,
      );

      expect(await stored(), 0);
    });
  });

  test("a retirement that rolls back leaves the agent following the computer's switch", () async {
    final seo = await createAgent(name: "SEO");
    duties.reassignFailure = StateError("disk full");

    await expectLater(
      service.retireAgent(
        caller: const SesoriToolCaller(sessionId: "orchestrator-a"),
        agentId: seo.id,
      ),
      throwsStateError,
    );

    expect(await agents.agentById(agentId: seo.id), isNotNull);
    expect(agents.isRetiredPivotSession(sessionId: seo.sessionId), isFalse);
  });

  for (final (tool, extra) in [
    ("retire_agent", (String into) => const <String, Object?>{}),
    ("merge_agent", (String into) => {"into_agent_id": into}),
  ]) {
    test("$tool hands the items about the user's answers to Sesori, and the rest as before", () async {
      const sesori = SesoriToolCaller(sessionId: "orchestrator-a");
      final seo = await createAgent(name: "SEO");
      final docs = await createAgent(name: "Docs");
      final answered = await work.addInboxItem(
        inboxItemId: "page-1",
        profileId: profileA,
        forAgentId: seo.id,
        name: "The user answered “Launch”",
      );
      if (answered == null) fail("No item for the answer");
      final publish = await work.addItem(
        caller: sesori,
        agentId: seo.id,
        draft: const WorkItemDraft(
          name: "Publish",
          summary: null,
          details: null,
          subtasks: [],
          dutyId: null,
          inboxItemId: null,
        ),
      );
      final announce = await work.addItem(
        caller: sesori,
        agentId: docs.id,
        draft: const WorkItemDraft(
          name: "Announce",
          summary: null,
          details: null,
          subtasks: [],
          dutyId: null,
          inboxItemId: null,
        ),
      );
      for (final (owner, item) in [(seo, publish.item), (docs, announce.item)]) {
        await work.blockItem(
          caller: sesori,
          agentId: owner.id,
          itemId: item.id,
          reason: "After the answer",
          waitingOn: [WorkLinkRequestWorkItem(agentId: seo.id, itemId: answered.id)],
        );
      }
      notices.delivered.clear();

      final reply = await succeeded(
        tool: tool,
        sessionId: "orchestrator-a",
        arguments: {"agent_id": seo.id, ...extra(docs.id)},
      );
      if (tool == "retire_agent") {
        expect(
          reply,
          "Retired SEO.\n\n"
          "SEO owned no duties.\n\n"
          "These Inbox items are on your list now: The user answered “Launch” (id: ${answered.id}).\n\n"
          "These open items stay on SEO's list as history; add what still matters to another agent's list:\n"
          "- Publish (id: ${publish.item.id}), blocked: After the answer",
        );
      }
      await pumpEventQueue();

      final orchestrator = await agents.orchestratorOf(profileId: profileA) ?? fail("No Sesori");
      expect((await work.openItemsOf(member: orchestrator)).single.id, answered.id);
      expect((await work.openItemsOf(member: seo)).map((item) => item.name), ["Publish"]);
      expect(
        (await work.openItemsOf(member: docs)).map((item) => item.name),
        tool == "merge_agent" ? ["Announce", "Publish"] : ["Announce"],
      );
      // What waits on the answer waits on until Sesori settles it, a merged item too.
      expect((await work.openItemsOf(member: docs)).map((item) => item.state), everyElement(isA<WorkItemBlocked>()));
      expect(
        notices.delivered.where((sent) => sent.sessionId == "orchestrator-a").map((sent) => sent.notice.summary),
        contains(contains("took over “The user answered “Launch”” from SEO")),
      );
      if (tool == "merge_agent") {
        expect(
          notices.delivered.singleWhere((sent) => sent.notice.summary == "Merged SEO into Docs.").notice.guidance,
          contains("These Inbox items are on your list now: The user answered “Launch” (id: ${answered.id})."),
        );
      }
      await work.completeItems(caller: sesori, agentId: null, itemIds: [answered.id], note: "Launched");
      expect((await work.openItemsOf(member: docs)).map((item) => item.state), everyElement(isA<WorkItemOpen>()));
    });
  }

  test("retire_agent names the first three Inbox items and counts the rest", () async {
    final seo = await createAgent(name: "SEO");
    for (var index = 1; index <= 5; index++) {
      await work.addInboxItem(
        inboxItemId: "page-$index",
        profileId: profileA,
        forAgentId: seo.id,
        name: "Answer $index",
      );
    }
    final named = [
      for (final item in (await work.openItemsOf(member: seo)).take(3)) "${item.name} (id: ${item.id})",
    ];

    expect(
      await succeeded(tool: "retire_agent", sessionId: "orchestrator-a", arguments: {"agent_id": seo.id}),
      "Retired SEO.\n\n"
      "SEO owned no duties.\n\n"
      "These Inbox items are on your list now: ${named.join(", ")} and 2 more.",
    );
  });

  test("retire_agent takes an agent off the roster, hands its duties back and keeps its history", () async {
    final seo = await createAgent(name: "SEO");
    final duty = await duties.create(
      profileId: profileA,
      ownerAgentId: seo.id,
      name: "Audit pages",
      category: null,
      projects: const [],
      cadence: const DutyCadence.scheduled(
        schedule: TaskSchedule.daily(time: TaskTimeOfDay(hour: 9, minute: 0)),
        timeZone: "Europe/Bucharest",
      ),
      template: const WorkTemplate(name: "Audit pages", summary: null, details: null, subtasks: [], command: null),
      enabled: true,
      nextDueAt: null,
      needsReassignment: false,
      now: DateTime.utc(2026, 12, 8, 8),
      secretId: null,
    );
    await work.addItem(
      caller: const SesoriToolCaller(sessionId: "orchestrator-a"),
      agentId: seo.id,
      draft: const WorkItemDraft(
        name: "Ship the fix",
        summary: null,
        details: null,
        subtasks: [],
        dutyId: null,
        inboxItemId: null,
      ),
    );
    final item = (await work.openItemsOf(member: seo)).single;

    expect(
      await refused(tool: "retire_agent", sessionId: seo.sessionId, arguments: {"agent_id": seo.id}),
      isNotEmpty,
    );
    expect(
      await refused(tool: "retire_agent", sessionId: "orchestrator-b", arguments: {"agent_id": seo.id}),
      "Your profile has no agent of that id. Find ids with list_agents.",
    );
    expect(
      await succeeded(tool: "retire_agent", sessionId: "orchestrator-a", arguments: {"agent_id": seo.id}),
      "Retired SEO.\n\n"
      "SEO's duties are yours now; give each to another agent with update_duty, or delete it:\n"
      "- Audit pages (id: ${duty.id})\n\n"
      "These open items stay on SEO's list as history; add what still matters to another agent's list:\n"
      "- Ship the fix (id: ${item.id})",
    );

    expect((await duties.get(dutyId: duty.id))?.ownerAgentId, isNull);
    expect(continuations.disabledSessions, [seo.sessionId]);
    expect(plugin.releasedSessions, hasLength(1));
    expect(await agents.agentById(agentId: seo.id), isNull);
    expect(await agents.agentForSession(sessionId: seo.sessionId), isNull);
    expect(
      await refused(tool: "retire_agent", sessionId: "orchestrator-a", arguments: {"agent_id": seo.id}),
      "Your profile has no agent of that id. Find ids with list_agents.",
    );
    await expectLater(
      messages.messageAgent(
        caller: const SesoriToolCaller(sessionId: "orchestrator-a"),
        agentId: seo.id,
        text: "Hi",
        workItem: null,
      ),
      throwsA(
        isA<SesoriMessageRefusedException>().having((e) => e.reason, "reason", SesoriMessageRefusal.unknownAgent),
      ),
    );
    // The history stays readable, and its name is free again.
    expect(await work.workOfAgent(agentId: seo.id), isNotNull);
    final list = await service.agentList(profileId: profileA);
    expect(list.agents.single.retiredAt, isNotNull);
    final second = await createAgent(name: "SEO");
    expect(second.id, isNot(seo.id));
  });

  test("a duty's command moves to its new owner's folder when its owner is retired or merged", () async {
    final seo = await createAgent(name: "SEO");
    final writer = await createAgent(name: "Writer");
    Future<SesoriDuty> create({required String ownerAgentId}) => duties.create(
      profileId: profileA,
      ownerAgentId: ownerAgentId,
      name: "Triage CI",
      category: null,
      projects: const [],
      cadence: const DutyCadence.scheduled(
        schedule: TaskSchedule.daily(time: TaskTimeOfDay(hour: 9, minute: 0)),
        timeZone: "Europe/Bucharest",
      ),
      template: const WorkTemplate(
        name: "Triage CI",
        summary: null,
        details: null,
        subtasks: [],
        command: WorkCommand(command: "gh run list", workingDirectory: "/worktrees/old"),
      ),
      enabled: true,
      nextDueAt: null,
      needsReassignment: false,
      now: DateTime.utc(2026, 12, 8, 8),
      secretId: null,
    );
    final merged = await create(ownerAgentId: seo.id);
    await succeeded(
      tool: "merge_agent",
      sessionId: "orchestrator-a",
      arguments: {"agent_id": seo.id, "into_agent_id": writer.id},
    );
    await pumpEventQueue();
    expect((await duties.get(dutyId: merged.id))?.ownerAgentId, writer.id);
    expect(
      (await duties.get(dutyId: merged.id))?.template.command,
      const WorkCommand(command: "gh run list", workingDirectory: "/scratch"),
      reason: "Writer's folder",
    );

    final retired = await create(ownerAgentId: writer.id);
    await succeeded(tool: "retire_agent", sessionId: "orchestrator-a", arguments: {"agent_id": writer.id});
    expect(
      (await duties.get(dutyId: retired.id))?.template.command,
      const WorkCommand(command: "gh run list", workingDirectory: "/scratch"),
      reason: "Sesori's folder",
    );
  });

  test("retiring a duty's owner withdraws the duty's waiting secret approval", () async {
    final seo = await createAgent(name: "SEO");
    final duty = await duties.create(
      profileId: profileA,
      ownerAgentId: seo.id,
      name: "Price watch",
      category: null,
      projects: const [],
      cadence: const DutyCadence.script(script: "./check-prices", everyMinutes: 5),
      template: const WorkTemplate(name: "Check prices", summary: null, details: null, subtasks: [], command: null),
      enabled: true,
      nextDueAt: null,
      needsReassignment: false,
      now: DateTime.utc(2026, 12, 8, 8),
      secretId: "sec-key",
    );
    await duties.setSecretTodo(dutyId: duty.id, todoId: "todo-1");

    await succeeded(tool: "retire_agent", sessionId: "orchestrator-a", arguments: {"agent_id": seo.id});

    expect(secretRuns.withdrawn, ["todo-1"]);
    final reassigned = await duties.get(dutyId: duty.id);
    expect(reassigned?.ownerAgentId, isNull);
    expect(reassigned?.secretApproval, isA<DutySecretApprovalNone>(), reason: "the new owner is asked again");
  });

  test("a duty handed to an owner that never received its secret loses it, and the owner is told", () async {
    final seo = await createAgent(name: "SEO");
    final docs = await createAgent(name: "Docs");
    Future<SesoriDuty> scriptDuty({required String name, required String secretId}) async {
      final duty = await duties.create(
        profileId: profileA,
        ownerAgentId: seo.id,
        name: name,
        category: null,
        projects: const [],
        cadence: const DutyCadence.script(script: "./check-prices", everyMinutes: 5),
        template: WorkTemplate(name: name, summary: null, details: null, subtasks: const [], command: null),
        enabled: true,
        nextDueAt: null,
        needsReassignment: false,
        now: DateTime.utc(2026, 12, 8, 8),
        secretId: secretId,
      );
      return duty;
    }

    final shared = await scriptDuty(name: "Shared watch", secretId: "sec-shared");
    final private = await scriptDuty(name: "Private watch", secretId: "sec-private");
    secretRuns.given["sec-shared"] = {seo.sessionId, "orchestrator-a"};
    secretRuns.given["sec-private"] = {seo.sessionId, docs.sessionId};

    await succeeded(tool: "retire_agent", sessionId: "orchestrator-a", arguments: {"agent_id": seo.id});
    await pumpEventQueue();

    expect((await duties.get(dutyId: shared.id))?.secretId, "sec-shared", reason: "Sesori received it");
    final lost = await duties.get(dutyId: private.id);
    expect(lost?.secretId, isNull);
    expect(lost?.enabled, isTrue);
    final told = notices.delivered.where((delivery) => delivery.notice.summary.contains("needs a new secret"));
    expect(told.single.sessionId, "orchestrator-a");
    expect(told.single.notice.summary, "Duty “Private watch” needs a new secret.");
  });

  test("get_brief gives the orchestrator its playbook, and its instructions once it has some", () async {
    final orchestrator = await agents.agentForSession(sessionId: "orchestrator-a") ?? fail("no orchestrator");

    expect(
      await succeeded(tool: "get_brief", sessionId: "orchestrator-a"),
      endsWith("$sesoriPlaybook\n\nYou have no instructions yet.\n\nYou have no skills yet."),
    );

    await learning.writeInstructions(member: orchestrator, text: "Report every morning.");
    expect(
      await succeeded(tool: "get_brief", sessionId: "orchestrator-a"),
      allOf(
        startsWith("You are Sesori, the user's orchestrator"),
        endsWith("$sesoriPlaybook\n\nYour instructions:\n\nReport every morning.\n\nYou have no skills yet."),
      ),
    );
  });

  test("get_brief names the added servers this very agent may use, and says nothing of them without one", () async {
    final ana = await createAgent(name: "Ana");
    final ben = await createAgent(name: "Ben");
    Future<AddedMcpServer> add({required String name, required String profileId, required AddedMcpAccess access}) =>
        addedServers.add(
          profileId: profileId,
          name: name,
          address: Uri.parse("https://mcp.example"),
          signIn: const AddedMcpNewNoSignIn(),
          access: access,
          toolCount: 1,
          purpose: null,
          allowed: null,
        );
    await add(
      name: "Posts",
      profileId: profileA,
      access: AddedMcpChosenAgents(agentIds: {ana.id}),
    );
    await add(name: "Elsewhere", profileId: profileB, access: const AddedMcpAllAgents());
    const heading =
        "Services the user added for you. list_added_tools shows their tools, call_added_tool uses one. Using them for "
        "your work is approved; only publishing or sending something that people outside see follows the ask-first rule "
        "above:";

    expect(await succeeded(tool: "get_brief", sessionId: ana.sessionId), endsWith("\n\n$heading\n- Posts"));
    for (final sessionId in [ben.sessionId, "orchestrator-a"]) {
      expect(await succeeded(tool: "get_brief", sessionId: sessionId), isNot(contains("Services the user added")));
    }

    final issues = await add(name: "Issues", profileId: profileA, access: const AddedMcpAllAgents());
    await addedServers.setUse(server: issues, access: issues.access, purpose: "bugs and plans");
    expect(
      await succeeded(tool: "get_brief", sessionId: "orchestrator-a"),
      endsWith("$heading\n- Issues: bugs and plans"),
    );
    expect(
      await succeeded(tool: "get_brief", sessionId: ana.sessionId),
      endsWith("$heading\n- Posts\n- Issues: bugs and plans"),
    );
  });

  test("the playbook hands work over on the list and keeps Sesori's waits as blocked items", () {
    expect(
      sesoriPlaybook,
      allOf([
        contains("hand it over with message_agent's work_item"),
        contains("Use add_work_item with agent_id only for list edits that need no message."),
        contains("add an item to your own work list and block it (block_work_item) on what you wait for"),
        contains("tag it for_agent and link it on that agent's item"),
        contains("message the agent with what replaced it and re-block its item"),
        contains("Never relay again an answer marked “already sent to it”."),
      ]),
    );
    expect(sesoriPlaybook, isNot(contains("add it to their work lists or message them")));
  });

  test("the playbook takes the user's own request for an agent as the approval", () {
    expect(
      sesoriPlaybook,
      allOf([
        contains("When the user asks for an agent or a helper, that request is the approval"),
        contains("Propose a new agent that is your own idea on a question page (file_question_page)"),
      ]),
    );
  });

  test(
    "both playbooks say how the user gets git on a Mac without it, and an agent says it to whoever gave the work",
    () {
      for (final playbook in [sesoriPlaybook, sesoriAgentPlaybook]) {
        expect(playbook, contains("behind Sesori's window, or with `xcode-select --install`."));
      }
      expect(sesoriPlaybook, contains("Tell them so, and ask before you work around it"));
      expect(
        sesoriAgentPlaybook,
        contains("Sesori with message_sesori, or the user when they wrote to you in this chat. Wait for the answer"),
      );
    },
  );

  test("the playbook points the user to the Inbox for question pages", () {
    expect(sesoriPlaybook, contains("Question pages wait in the user's Inbox, so say “Inbox” when you mention one"));
  });

  test("the playbook reads the preferences skill before asking and updates it after each answer", () {
    expect(
      sesoriPlaybook,
      allOf([
        contains("Keep the user's lasting preferences in the shared skill sesori-preferences."),
        contains("Read it before you file a question page or make a call the user might want to make"),
        contains("After each answer, note or chat correction, an answer already sent to an agent included"),
        contains("move them to a shared skill named preferences-<project>"),
        isNot(contains("drop old ones")),
      ]),
    );
  });

  test("the agent playbook routes questions and consequential actions through Sesori", () {
    expect(
      sesoriAgentPlaybook,
      allOf([
        contains("Sesori is your only line to the user: never ask the user directly."),
        contains("are not permission for everything. Ask Sesori first"),
        contains("Never record one as left alone unless the user declined it."),
        contains("While you wait, block the item and take your next open one; never poll."),
        contains("Never print a secret"),
      ]),
    );
  });

  test("the playbook schedules a team split review that slows from a week to a month to a quarter", () {
    expect(
      sesoriPlaybook,
      allOf([
        contains("change how work is split across agents, schedule a once duty you own"),
        contains("“Team split review (1 week)” a week out (create_duty)"),
        contains("move the review already scheduled there and reset its name and item_name to that one (update_duty)"),
        contains("“Team split review (1 month)” a month after the 1-week one"),
        contains("“Team split review (quarterly)” three months after any later one"),
      ]),
    );
  });

  test("get_brief lists the caller's own open work, and leaves the section out when there is none", () async {
    const sesori = SesoriToolCaller(sessionId: "orchestrator-a");
    final seo = await createAgent(name: "SEO");

    expect(await succeeded(tool: "get_brief", sessionId: seo.sessionId), isNot(contains("Your open work:")));

    final ship = await work.addItem(
      caller: sesori,
      agentId: seo.id,
      draft: const WorkItemDraft(
        name: "Ship the fix",
        summary: null,
        details: null,
        subtasks: ["Test", "Merge"],
        dutyId: null,
        inboxItemId: null,
      ),
    );
    await work.completeSubtask(
      caller: sesori,
      agentId: seo.id,
      itemId: ship.item.id,
      subtaskId: ship.item.subtasks.first.id,
    );
    // Items added in the same millisecond list in id order, which is random.
    await Future<void>.delayed(const Duration(milliseconds: 2));
    final audit = await work.addItem(
      caller: sesori,
      agentId: seo.id,
      draft: const WorkItemDraft(
        name: "Audit links",
        summary: null,
        details: null,
        subtasks: [],
        dutyId: null,
        inboxItemId: null,
      ),
    );
    await work.blockItem(
      caller: sesori,
      agentId: seo.id,
      itemId: audit.item.id,
      reason: "Waits on the crawl",
      waitingOn: const [],
    );
    final done = await work.addItem(
      caller: sesori,
      agentId: seo.id,
      draft: const WorkItemDraft(
        name: "Old step",
        summary: null,
        details: null,
        subtasks: [],
        dutyId: null,
        inboxItemId: null,
      ),
    );
    await work.completeItems(caller: sesori, agentId: seo.id, itemIds: [done.item.id], note: null);
    await work.addItem(
      caller: sesori,
      agentId: null,
      draft: const WorkItemDraft(
        name: "Plan the week",
        summary: null,
        details: null,
        subtasks: [],
        dutyId: null,
        inboxItemId: null,
      ),
    );

    expect(
      await succeeded(tool: "get_brief", sessionId: seo.sessionId),
      endsWith(
        "Your open work:\n"
        "- Ship the fix (id: ${ship.item.id}), 1 of 2 subtasks open\n"
        "- Audit links (id: ${audit.item.id}), blocked: Waits on the crawl\n\n"
        "You have no skills yet.",
      ),
    );
    expect(
      await succeeded(tool: "get_brief", sessionId: "orchestrator-a"),
      allOf(contains("Your open work:\n- Plan the week (id: "), isNot(contains("Ship the fix"))),
    );
  });

  test("GET /agents lists one profile's agents, and needs the profile", () async {
    final seo = await createAgent(name: "SEO");
    final resetAt = DateTime.utc(2026, 12, 8, 18, 30);
    outages.listed.addAll({
      "orchestrator-a": AgentOutage.usedUp(resetAt: resetAt, limitedModel: "Opus"),
      seo.sessionId: const AgentOutage.failed(),
    });
    await succeeded(tool: "pause_self", sessionId: seo.sessionId, arguments: {"reason": "Done for now"});
    final handler = GetAgentsHandler(agents: service);

    Future<RelayResponse> get(String path) {
      final request = makeRequest("GET", path);
      expect(handler.canHandle(request), isTrue);
      return handler.handleInternal(
        request: request,
        targetParams: handler.extractTargetParams(target: Uri.parse(path)),
      );
    }

    final response = await get("/agents?profile=$profileA");
    expect(response.status, 200);
    expect(
      SesoriAgentList.fromJson(jsonDecode(response.body ?? "") as Map<String, dynamic>),
      SesoriAgentList(
        agents: [
          SesoriAgentSummary(
            id: seo.id,
            name: "SEO",
            label: null,
            pluginId: "fake",
            sessionId: seo.sessionId,
            sessionNumber: 1,
            pause: SesoriAgentPauseSummary(
              pausedAt: DateTime.utc(2026, 12, 8, 9).millisecondsSinceEpoch,
              reason: "Done for now",
            ),
            retiredAt: null,
            outage: const SesoriAgentOutage.failed(),
          ),
        ],
        supportsSetModel: true,
        harnesses: const [
          SesoriEligibleHarness(pluginId: "fake", name: "fake", available: true, unavailableReason: null),
          SesoriEligibleHarness(pluginId: "other", name: "other", available: true, unavailableReason: null),
        ],
        supportsSetAccount: true,
        orchestratorOutage: SesoriAgentOutage.usedUp(
          resetAt: resetAt.millisecondsSinceEpoch,
          limitedModel: "Opus",
        ),
      ),
    );
    final other = await get("/agents?profile=$profileB");
    expect(SesoriAgentList.fromJson(jsonDecode(other.body ?? "") as Map<String, dynamic>).agents, isEmpty);
    expect((await get("/agents")).status, 400);
  });

  test("list_outside_sessions lists them, newest first, without Sesori's own sessions", () async {
    final seo = await createAgent(name: "SEO");
    final listed = await succeeded(tool: "list_outside_sessions", sessionId: "orchestrator-a");
    expect(listed, startsWith("- Untitled (session_id: plain)\n  harness: fake\n  folder: /repo\n  last activity: "));
    expect(listed, endsWith("\n  idle"));
    for (final pivot in ["orchestrator-a", "orchestrator-b", seo.sessionId]) {
      expect(listed, isNot(contains("session_id: $pivot)")));
    }
    expect(imports.rescans, 0);
  });

  test("the first run's known folders are the outside sessions' folders only, never their titles", () async {
    await createAgent(name: "SEO");
    await insertTestSessionInDirectory(
      db: db,
      sessionId: "titled",
      pluginId: "fake",
      projectId: "/work/app",
      directory: "/work/app",
    );
    // A transcript title can be the first words of a past prompt.
    await db.sessionDao.setTitle(
      sessionId: "titled",
      title: "Rewrite the payroll export for Acme",
      updatedAt: 5,
      projectionUpdatedAt: 5,
    );

    final folders = await outsideSessions.recentFolders(limit: 20);

    expect(folders, containsAll(["/work/app", "/repo"]));
    expect(folders.toSet().length, folders.length);
    expect(folders.join("\n"), isNot(contains("payroll")));
    // Sesori's own sessions are not the user's projects.
    expect(folders, isNot(contains(anyOf(["/orchestrators", "/agents"]))));
    // Only the stored catalog: a rescan would read every project folder.
    expect(imports.rescans, 0);
  });

  test("the first run's known folders leave out Sesori's scratch folders before the limit counts", () async {
    // A session of an earlier Sesori run in its scratch folder, its
    // orchestrator gone (a reset or another profile's), so no pivot session.
    await insertTestSessionInDirectory(
      db: db,
      sessionId: "past-orchestrator",
      pluginId: "fake",
      projectId: "/scratch",
      directory: "/scratch/2026-12-20-FZLzrW",
    );
    await db.sessionDao.setTitle(
      sessionId: "past-orchestrator",
      title: "Sesori",
      updatedAt: 99,
      projectionUpdatedAt: 99,
    );

    expect(await outsideSessions.recentFolders(limit: 1), ["/repo"]);
  });

  test("a one-off task's session is not an outside session", () async {
    final seo = await createAgent(name: "SEO");
    await oneOffTasks.add(
      task: OneOffTask(sessionId: "plain", agentId: seo.id, name: "Check it", createdAt: DateTime.utc(2026, 12, 8)),
    );
    expect(
      await succeeded(tool: "list_outside_sessions", sessionId: "orchestrator-a"),
      isNot(contains("session_id: plain)")),
    );
    await refused(
      tool: "create_agent_from_session",
      sessionId: "orchestrator-a",
      arguments: {"session_id": "plain", "name": "Taken", "role": "Go on."},
    );
    expect(await agents.agentForSession(sessionId: "plain"), isNull);
  });

  test("start_one_off_task passes the job on, and says why a fourth can't start", () async {
    final seo = await createAgent(name: "SEO");
    final arguments = {
      "name": "Second look",
      "prompt": "Check the change.",
      "harness": "other",
      "model": "openai/gpt",
      "effort": "high",
    };
    final started = await succeeded(tool: "start_one_off_task", sessionId: seo.sessionId, arguments: arguments);
    // The line the chat's start row reads, within what plugins keep of an output.
    expect(
      started,
      startsWith(
        const SesoriToolDetail.startedOneOffTask(
          sessionId: "task-session",
          projectId: "/scratch",
          name: "Second look",
          harnessName: "other",
        ).leading(text: "Started (session_id: task-session)."),
      ),
    );
    await expectLater(
      call(tool: "start_one_off_task", sessionId: seo.sessionId, arguments: {...arguments, "name": "x" * 61}),
      throwsA(isA<InvalidToolArguments>().having((error) => error.reason, "reason", contains("60 characters"))),
    );
    expect(taskStarts.started, [
      (
        caller: seo.sessionId,
        name: "Second look",
        prompt: "Check the change.",
        pluginId: "other",
        model: const PromptModel(providerID: "openai", modelID: "gpt"),
        variant: const SessionVariant(id: "high"),
      ),
    ]);

    taskStarts.limit = const OneOffTaskLimitException(working: ["One", "Two", "Three"]);
    expect(
      await refused(tool: "start_one_off_task", sessionId: seo.sessionId, arguments: arguments),
      "3 one-off tasks work on this computer already: “One”, “Two”, “Three”. Start this one once one of them is done.",
    );
  });

  test("list_outside_sessions narrows by harness and folder", () async {
    await insertTestSessionInDirectory(
      db: db,
      sessionId: "worktree",
      pluginId: "fake",
      projectId: "/repo",
      directory: "/worktrees/repo-feature",
    );
    Future<String> listed({required Map<String, Object?> arguments}) =>
        succeeded(tool: "list_outside_sessions", sessionId: "orchestrator-a", arguments: arguments);

    expect(await listed(arguments: {"harness": "other"}), "No sessions started outside Sesori match.");
    expect(
      await refused(tool: "list_outside_sessions", sessionId: "orchestrator-a", arguments: {"harness": "nope"}),
      "No harness has that id. Find harness ids with list_harnesses.",
    );
    final inProject = await listed(arguments: {"folder": "/repo"});
    expect(inProject, contains("session_id: plain"));
    expect(inProject, contains("session_id: worktree)\n  harness: fake\n  folder: /worktrees/repo-feature"));
    // The folder the list shows for a worktree session finds it again.
    final inWorktree = await listed(arguments: {"folder": "/worktrees/repo-feature"});
    expect(inWorktree, contains("session_id: worktree"));
    expect(inWorktree, isNot(contains("session_id: plain")));
    // A parent folder finds the sessions under it, and a trailing slash changes nothing.
    final inParent = await listed(arguments: {"folder": "/worktrees/"});
    expect(inParent, contains("session_id: worktree"));
    expect(inParent, isNot(contains("session_id: plain")));
    // A sibling sharing a name prefix is not a parent.
    expect(await listed(arguments: {"folder": "/worktrees/repo"}), "No sessions started outside Sesori match.");
    expect(await listed(arguments: {"folder": "/else"}), "No sessions started outside Sesori match.");
    expect(
      await refused(tool: "list_outside_sessions", sessionId: "orchestrator-a", arguments: {"folder": "repo"}),
      "folder must be an absolute path.",
    );
  });

  test("list_outside_sessions finds a project stored under a link by that link", () async {
    await insertTestSessionInDirectory(
      db: db,
      sessionId: "aliased",
      pluginId: "fake",
      projectId: "/dev/alias",
      directory: "/worktrees/alias-feature",
    );
    final listed = await succeeded(
      tool: "list_outside_sessions",
      sessionId: "orchestrator-a",
      arguments: {"folder": "/dev/alias/"},
    );
    expect(listed, contains("session_id: aliased"));
    expect(listed, isNot(contains("session_id: plain")));
  });

  test("list_outside_sessions pages past newer sessions that do not match", () async {
    for (var index = 0; index < 500; index++) {
      await insertTestSessionInDirectory(
        db: db,
        sessionId: "many-$index",
        pluginId: "fake",
        projectId: "/many",
        directory: "/many",
      );
      await db.sessionDao.updateObservedSessionProjection(
        sessionId: "many-$index",
        directory: "/many",
        catalogTitle: null,
        updateCatalogTitle: false,
        updatedAt: 10,
        projectionUpdatedAt: 10,
      );
    }
    // A full page of newer sessions comes first.
    expect(
      await succeeded(tool: "list_outside_sessions", sessionId: "orchestrator-a", arguments: {"limit": 1}),
      startsWith("- Untitled (session_id: many-"),
    );
    expect(
      await succeeded(tool: "list_outside_sessions", sessionId: "orchestrator-a", arguments: {"folder": "/repo"}),
      startsWith("- Untitled (session_id: plain)"),
    );
  });

  test("list_outside_sessions with rescan imports first", () async {
    expect(
      await succeeded(tool: "list_outside_sessions", sessionId: "orchestrator-a", arguments: {"rescan": true}),
      startsWith("- Untitled (session_id: plain)"),
    );
    expect(imports.rescans, 1);
  });

  test("list_outside_sessions says when a rescan outlasts its wait", () {
    imports.finish = Completer<void>();
    fakeAsync((async) {
      String? listed;
      unawaited(
        succeeded(
          tool: "list_outside_sessions",
          sessionId: "orchestrator-a",
          arguments: {"rescan": true},
        ).then((text) => listed = text),
      );
      async.elapse(OutsideSessionService.rescanWait);
      expect(listed, startsWith("A rescan is still importing"));
      expect(listed, contains("session_id: plain"));
    });
  });

  test("only Sesori lists and hands over outside sessions", () async {
    final seo = await createAgent(name: "SEO");
    expect(
      await refused(tool: "list_outside_sessions", sessionId: seo.sessionId),
      "Only Sesori, the orchestrator, can do this.",
    );
    expect(
      await refused(
        tool: "create_agent_from_session",
        sessionId: "plain",
        arguments: {"session_id": "plain", "name": "Me", "role": "Anything."},
      ),
      "Only Sesori and its agents use these tools.",
    );
  });

  test("create_agent_from_session makes the session itself a new agent's conversation", () async {
    final overrides = <SessionApprovalOverrideUpdated>[];
    final subscription = mutations.mutations.listen((mutation) {
      if (mutation is SessionApprovalOverrideUpdated) overrides.add(mutation);
    });
    addTearDown(subscription.cancel);
    final created = await succeeded(
      tool: "create_agent_from_session",
      sessionId: "orchestrator-a",
      arguments: {"session_id": "plain", "name": "Docs", "role": "Finish the docs pass.", "label": "repo"},
    );
    final agent = (await agents.membersOfProfile(profileId: profileA)).singleWhere(
      (member) => member.role == SesoriAgentRole.agent,
    );
    expect(created, "Docs (id: ${agent.id}) now owns that session. Its role is saved as its instructions.");
    expect(agent.sessionId, "plain");
    expect(agent.pluginId, "fake");
    expect(agent.label, "repo");
    expect(creation.created, isEmpty);
    expect((await db.sessionDao.getSession(sessionId: "plain"))?.approvalOverride, SessionApprovalMode.yolo);
    expect(await learning.readInstructions(member: agent), "Finish the docs pass.");
    expect(approvals.approvePendingCalls, 1);
    expect(wakeUpAdoption.adoptedSessions, ["plain"], reason: "its reminders become the agent's duties");
    expect(overrides.single.session.approvalOverride, SessionApprovalMode.yolo);
    await pumpEventQueue();
    final opening = notices.delivered.single;
    expect(opening.sessionId, "plain");
    expect(opening.timing, SessionNoticeTiming.afterTurn);
    expect(opening.notice.summary, "Sesori made this conversation Docs");
    expect(opening.notice.guidance, contains("Call get_brief now"));
    // The process it ran before listed no agent tools, so the notice's turn
    // starts a fresh one.
    expect(plugin.releasedSessions, ["backend-plain"]);
    expect(await agents.pendingOpeningNotice(agentId: agent.id), isNull);
    expect(
      await succeeded(tool: "list_outside_sessions", sessionId: "orchestrator-a"),
      "No sessions started outside Sesori match.",
    );
  });

  test("create_agent_from_session refuses a session it cannot hand over", () async {
    Future<String> handOver({required String sessionId, required String name}) => refused(
      tool: "create_agent_from_session",
      sessionId: "orchestrator-a",
      arguments: {"session_id": sessionId, "name": name, "role": "Finish the docs pass."},
    );

    expect(
      await handOver(sessionId: "missing", name: "Docs"),
      "No imported session has that id. Find ids with list_outside_sessions, or pass rescan when it is new.",
    );
    expect(
      await handOver(sessionId: "orchestrator-b", name: "Docs"),
      "That session is already Sesori's: an orchestrator's or an agent's, of this profile or another.",
    );
    await db.sessionDao.insertObservedChild(
      sessionId: "child",
      backendSessionId: "backend-child",
      projectId: "/repo",
      parentSessionId: "plain",
      directory: "/repo",
      catalogTitle: null,
      archivedAt: null,
      createdAt: 2,
      updatedAt: 2,
      projectionUpdatedAt: 2,
      pluginId: "fake",
    );
    expect(
      await handOver(sessionId: "child", name: "Docs"),
      "That session is a subagent of another session; hand over its parent.",
    );
    expect(
      await handOver(sessionId: "plain", name: "Sesori"),
      "Your profile already has a member of that name; pick another.",
    );
    await db.sessionDao.setArchived(sessionId: "plain", archivedAt: 5, updatedAt: 5, projectionUpdatedAt: 5);
    expect(await handOver(sessionId: "plain", name: "Docs"), "That session is archived.");
    expect(agents.isPivotSession(sessionId: "plain"), isFalse);
    expect(notices.delivered, isEmpty);
  });

  test("a hand-over whose other writes fail leaves no roster row and no Sesori session", () async {
    await expectLater(
      agents.adoptSession(
        profileId: profileA,
        name: "Docs",
        label: null,
        sessionId: "plain",
        pluginId: "fake",
        alongside: (_) async => throw StateError("instructions failed"),
      ),
      throwsStateError,
    );
    expect(agents.isPivotSession(sessionId: "plain"), isFalse);
    expect(await agents.agentForSession(sessionId: "plain"), isNull);
  });

  test("create_agent_from_session returns while the opening notice waits for the turn to end", () async {
    // A real delivery waits while the session works or waits for the user;
    // session_notice_service_test covers that wait itself.
    final turnEnds = Completer<void>();
    notices.hold = turnEnds.future;
    await succeeded(
      tool: "create_agent_from_session",
      sessionId: "orchestrator-a",
      arguments: {"session_id": "plain", "name": "Docs", "role": "Finish the docs pass."},
    );
    expect(agents.isPivotSession(sessionId: "plain"), isTrue);
    expect(notices.delivered, isEmpty);
    turnEnds.complete();
    await pumpEventQueue();
    expect(notices.delivered.single.notice.summary, "Sesori made this conversation Docs");
  });

  test("of two hand-overs of one session at once, the second is refused", () async {
    final results = await Future.wait([
      for (final name in ["Docs", "Ops"])
        call(
          tool: "create_agent_from_session",
          sessionId: "orchestrator-a",
          arguments: {"session_id": "plain", "name": name, "role": "Finish the docs pass."},
        ),
    ]);
    expect(results.first, isA<SesoriToolSuccess>(), reason: results.first.text);
    expect(results.last, isA<SesoriToolFailure>());
    expect(
      results.last.text,
      "That session is already Sesori's: an orchestrator's or an agent's, of this profile or another.",
    );
    // Sesori and Docs can share a creation millisecond, which leaves their
    // order to their random ids.
    expect(
      (await agents.membersOfProfile(profileId: profileA)).map((member) => member.name),
      unorderedEquals(["Sesori", "Docs"]),
    );
    // The opening notice finishes before the database closes.
    await pumpEventQueue();
  });

  test("an opening notice a restart cut off is sent at startup, and only once", () async {
    // The delivery never ends, as when the bridge stops first.
    notices.hold = Completer<void>().future;
    await succeeded(
      tool: "create_agent_from_session",
      sessionId: "orchestrator-a",
      arguments: {"session_id": "plain", "name": "Docs", "role": "Finish the docs pass."},
    );
    await pumpEventQueue();
    expect(notices.delivered, isEmpty);
    final restarted = await loadTestSesoriAgents(database: db);
    final waiting = (await restarted.agentsAwaitingOpeningNotice()).single;
    expect(waiting.name, "Docs");
    expect(await restarted.pendingOpeningNotice(agentId: waiting.id), SesoriOpeningNotice.takenOver);

    notices.hold = null;
    await service.resumeOpeningNotices(agentId: null);
    expect(notices.delivered.single.notice.summary, "Sesori made this conversation Docs");
    // Once by the cut-off delivery, once more by the one at startup.
    expect(plugin.releasedSessions, ["backend-plain", "backend-plain"]);
    expect(await agents.agentsAwaitingOpeningNotice(), isEmpty);
    await service.resumeOpeningNotices(agentId: null);
    await service.resumeOpeningNotices(agentId: waiting.id);
    expect(notices.delivered, hasLength(1));
    expect(plugin.releasedSessions, hasLength(2));
  });

  test("a paused agent gets its opening notice once it is resumed", () async {
    notices.hold = Completer<void>().future;
    await succeeded(
      tool: "create_agent_from_session",
      sessionId: "orchestrator-a",
      arguments: {"session_id": "plain", "name": "Docs", "role": "Finish the docs pass."},
    );
    await pumpEventQueue();
    await succeeded(tool: "pause_self", sessionId: "plain", arguments: {"reason": "Waiting"});
    notices.hold = null;
    await service.resumeOpeningNotices(agentId: null);
    expect(notices.delivered, isEmpty);

    final docs = (await agents.agentsAwaitingOpeningNotice()).single;
    await succeeded(tool: "resume_agent", sessionId: "orchestrator-a", arguments: {"agent_id": docs.id});
    await pumpEventQueue();
    expect(notices.delivered.single.notice.summary, "Sesori made this conversation Docs");
  });

  Future<SesoriAgent> handOverPlain() async {
    await succeeded(
      tool: "create_agent_from_session",
      sessionId: "orchestrator-a",
      arguments: {"session_id": "plain", "name": "Docs", "role": "Finish the docs pass."},
    );
    await pumpEventQueue();
    final agent = await agents.agentForSession(sessionId: "plain");
    if (agent == null) throw StateError("the hand-over stored no agent");
    return agent;
  }

  test("a takeover notice waits while the harness keeps its process, and goes out once it lets go", () async {
    plugin.releaseOutcomes.addAll([PluginSessionRelease.kept, PluginSessionRelease.kept]);
    final docs = await handOverPlain();
    expect(notices.waitedFor, hasLength(2));
    expect(plugin.releasedSessions, ["backend-plain", "backend-plain", "backend-plain"]);
    expect(notices.delivered.single.notice.summary, "Sesori made this conversation Docs");
    expect(await agents.pendingOpeningNotice(agentId: docs.id), isNull);
  });

  test("a takeover notice goes out after its cap and the process is let go at a later turn end", () async {
    plugin.releaseOutcomes.addAll(
      List.filled(SesoriAgentService.openingNoticeReleaseIdles + 1, PluginSessionRelease.kept),
    );
    await handOverPlain();
    await pumpEventQueue();
    expect(notices.delivered.single.notice.summary, "Sesori made this conversation Docs");
    // The cap's tries, then the late release: kept once more, then released.
    expect(plugin.releasedSessions, hasLength(SesoriAgentService.openingNoticeReleaseIdles + 2));
    // The cap's waits are bounded by what is left of its time; the late
    // release's by its retry.
    expect(notices.waitedFor, hasLength(SesoriAgentService.openingNoticeReleaseIdles));
    expect(notices.waitedFor, everyElement(isNotNull));
    expect(notices.waitedFor.last, SesoriAgentService.lateReleaseRetry);
    expect(plugin.releaseOutcomes, isEmpty);
  });

  test("a dropped takeover notice keeps counting its release wait toward the cap", () async {
    plugin.releaseOutcomes.addAll(
      List.filled(SesoriAgentService.openingNoticeReleaseIdles + 1, PluginSessionRelease.kept),
    );
    notices.dropAfterWaits = 2;
    await handOverPlain();
    await Future<void>.delayed(SesoriAgentService.openingNoticeRetryDelay + const Duration(milliseconds: 200));
    await pumpEventQueue();
    expect(notices.delivered.single.notice.summary, "Sesori made this conversation Docs");
    // The same cap's tries before and after the drop, then the late release.
    expect(plugin.releasedSessions, hasLength(SesoriAgentService.openingNoticeReleaseIdles + 2));
  });

  test("a message to an agent waits for its opening notice", () async {
    final turnEnds = Completer<void>();
    notices.hold = turnEnds.future;
    final docs = await handOverPlain();
    await messages.messageAgent(
      caller: const SesoriToolCaller(sessionId: "orchestrator-a"),
      agentId: docs.id,
      text: "Start with the README.",
      workItem: null,
    );
    await pumpEventQueue();
    expect(notices.delivered, isEmpty);
    turnEnds.complete();
    await pumpEventQueue();
    expect(
      [for (final delivery in notices.delivered) delivery.notice.summary],
      [
        "Sesori made this conversation Docs",
        "Start with the README.",
      ],
    );
  });

  test("an opening notice whose record failed is recorded again, so its messages still go out", () async {
    notices.skipOnSent = true;
    final docs = await handOverPlain();
    expect(notices.delivered.single.notice.summary, "Sesori made this conversation Docs");
    expect(await agents.pendingOpeningNotice(agentId: docs.id), isNull);

    notices.skipOnSent = false;
    await messages.messageAgent(
      caller: const SesoriToolCaller(sessionId: "orchestrator-a"),
      agentId: docs.id,
      text: "Start with the README.",
      workItem: null,
    );
    await pumpEventQueue();
    expect(notices.delivered.last.notice.summary, "Start with the README.");
  });

  test("a dropped opening notice is tried again while it waits", () async {
    notices.dropNext = 1;
    final docs = await handOverPlain();
    expect(notices.delivered, isEmpty);
    await Future<void>.delayed(SesoriAgentService.openingNoticeRetryDelay + const Duration(milliseconds: 200));
    await pumpEventQueue();
    expect(notices.delivered.single.notice.summary, "Sesori made this conversation Docs");
    expect(await agents.pendingOpeningNotice(agentId: docs.id), isNull);
  });

  group("move_agent", () {
    late List<Future<void>> decided;

    setUp(() {
      decided = [];
      inbox.actionDecisions.listen((decision) => decided.add(service.decideMove(decision: decision)));
    });

    Future<QuestionPage> requestMove({required SesoriAgent agent}) async {
      await succeeded(
        tool: "move_agent",
        sessionId: "orchestrator-a",
        arguments: {"agent_id": agent.id, "to_profile_id": profileB},
      );
      return (await pages.pending(profileId: profileA, query: null)).single;
    }

    Future<void> decide({required QuestionPage page, required QuestionPageActionOption option}) async {
      notices.delivered.clear();
      await inbox.submitPage(
        pageId: page.page.id,
        revision: page.revision,
        answers: [
          PageAnswer(
            questionId: InboxService.actionQuestionId,
            value: PageAnswerValue.choice(optionId: option.name),
            note: null,
          ),
        ],
        note: null,
      );
      await pumpEventQueue();
      await Future.wait(decided);
      // The notices go out on their own after the decision.
      await pumpEventQueue();
    }

    Future<SesoriDuty> dutyOf({required SesoriAgent owner}) => duties.create(
      profileId: profileA,
      ownerAgentId: owner.id,
      name: "Audit pages",
      category: null,
      projects: const [],
      cadence: const DutyCadence.scheduled(
        schedule: TaskSchedule.daily(time: TaskTimeOfDay(hour: 9, minute: 0)),
        timeZone: "Europe/Bucharest",
      ),
      template: const WorkTemplate(name: "Audit pages", summary: null, details: null, subtasks: [], command: null),
      enabled: true,
      nextDueAt: null,
      needsReassignment: false,
      now: DateTime.utc(2026, 12, 8, 8),
      secretId: null,
    );

    SesoriSkill skill({required String id, required SesoriSkillAudience audience}) => SesoriSkill(
      id: id,
      name: id,
      description: "When it helps",
      audience: audience,
      learnedByAgentId: null,
      createdAt: 1,
      text: "Steps",
    );

    Future<Map<String, SesoriSkillAudience>> skillsOf({required String profileId}) async => {
      for (final skill in await learning.skillsOfProfile(profileId: profileId)) skill.id: skill.audience,
    };

    test("list_profiles lists every profile with its id, marking the caller's and archived ones", () async {
      await db.customStatement("UPDATE sesori_profiles SET archived_at = 1 WHERE id = ?", [profileB]);
      // Both profiles are created in the same millisecond, so either may list first.
      expect(
        (await succeeded(tool: "list_profiles", sessionId: "orchestrator-a")).split("\n"),
        unorderedEquals(["- A (id: $profileA), yours", "- B (id: $profileB), archived"]),
      );
      final seo = await createAgent(name: "SEO");
      expect(
        await refused(tool: "list_profiles", sessionId: seo.sessionId),
        "Only Sesori, the orchestrator, can do this.",
      );
    });

    test("refuses an agent or profile it cannot move to, and asks nothing", () async {
      final seo = await createAgent(name: "SEO");
      Future<String> move({required String sessionId, required String agentId, required String toProfileId}) => refused(
        tool: "move_agent",
        sessionId: sessionId,
        arguments: {"agent_id": agentId, "to_profile_id": toProfileId},
      );

      expect(
        await move(sessionId: "orchestrator-b", agentId: seo.id, toProfileId: profileB),
        "Your profile has no agent of that id. Find ids with list_agents.",
      );
      expect(
        await move(sessionId: seo.sessionId, agentId: seo.id, toProfileId: profileB),
        "Only Sesori, the orchestrator, can do this.",
      );
      expect(
        await move(sessionId: "orchestrator-a", agentId: seo.id, toProfileId: "profile-missing"),
        "No profile has that id. Find ids with list_profiles.",
      );
      expect(
        await move(sessionId: "orchestrator-a", agentId: seo.id, toProfileId: profileA),
        "That agent is in that profile already.",
      );
      await agents.addAgent(
        profileId: profileB,
        role: SesoriAgentRole.agent,
        name: "seo",
        label: null,
        sessionId: "plain",
        pluginId: "fake",
      );
      expect(
        await move(sessionId: "orchestrator-a", agentId: seo.id, toProfileId: profileB),
        "A member of that profile has the agent's name already. Agents of one profile need distinct names.",
      );
      await db.customStatement("UPDATE sesori_profiles SET archived_at = 1 WHERE id = ?", [profileB]);
      expect(
        await move(sessionId: "orchestrator-a", agentId: seo.id, toProfileId: profileB),
        "That profile is archived, so it takes no agents.",
      );
      await agents.retire(agentId: seo.id);
      expect(
        await move(sessionId: "orchestrator-a", agentId: seo.id, toProfileId: profileB),
        "Your profile has no agent of that id. Find ids with list_agents.",
      );
      expect(await pages.pending(profileId: profileA, query: null), isEmpty);
    });

    test("files a bridge page Sesori cannot change or dismiss, and moves nothing yet", () async {
      final seo = await createAgent(name: "SEO");
      final page = await requestMove(agent: seo);

      expect(page.forAgentId, seo.id);
      expect(page.action, QuestionPageAction.moveAgent(agentId: seo.id, toProfileId: profileB));
      expect(page.page.title, "Move SEO to B?");
      final question = page.page.sections.single.questions.single;
      expect(question.title, "Move SEO from A to B?");
      expect(question.isRequired, isTrue);
      expect(
        (question.kind as PageSingleChoice).options.map((option) => (option.id, option.label)),
        [("approve", "Approve"), ("reject", "Reject")],
      );
      expect((await agents.agentById(agentId: seo.id))?.profileId, profileA);

      final inboxTools = InboxToolGroup(
        canPersistSecrets: false,
        inbox: inbox,
        reports: UnusedIssueReportService(),
        notifications: UnusedUserNotificationService(),
      );
      Future<SesoriToolResult> inboxCall({required String tool, required Map<String, Object?> arguments}) =>
          inboxTools.call(
            tool: tool,
            caller: const SesoriToolCaller(sessionId: "orchestrator-a"),
            arguments: arguments,
          );
      const bridgePage =
          "The bridge filed that page to ask the user's approval, so only the user can answer it; you cannot "
          "update, extend or dismiss it. You get a notice once they decide.";
      for (final (tool, arguments) in [
        ("add_to_question_page", {"page_id": page.page.id, "sections": <Object?>[]}),
        ("update_question_page", {"page_id": page.page.id, "title": "Other", "sections": <Object?>[]}),
        ("dismiss_question_page", {"page_id": page.page.id, "reason": "Not needed"}),
      ]) {
        final result = await inboxCall(tool: tool, arguments: arguments);
        expect(result, isA<SesoriToolFailure>(), reason: tool);
        expect(result.text, bridgePage, reason: tool);
      }
      expect((await pages.find(id: page.page.id))?.state, isA<QuestionPagePending>());
    });

    test("an approval moves the agent, its duties, instructions and own skills, and tells everyone", () async {
      final seo = await createAgent(name: "SEO");
      final docs = await createAgent(name: "Docs");
      final duty = await dutyOf(owner: seo);
      final statePath = await dutyStates.prepare(profileId: profileA, dutyId: duty.id);
      File(p.join(statePath, "seen.json")).writeAsStringSync("[]");
      await learning.writeSkill(
        profileId: profileA,
        skill: skill(
          id: "rankings",
          audience: SesoriSkillAudience.agents(agentIds: [seo.id]),
        ),
      );
      await learning.writeSkill(
        profileId: profileA,
        skill: skill(
          id: "titles",
          audience: SesoriSkillAudience.agents(agentIds: [seo.id]),
        ),
      );
      await learning.writeSkill(
        profileId: profileA,
        skill: skill(
          id: "shared",
          audience: SesoriSkillAudience.agents(agentIds: [seo.id, docs.id]),
        ),
      );
      await learning.writeSkill(
        profileId: profileA,
        skill: skill(
          id: "everyone",
          audience: SesoriSkillAudience.everyone(returnToAgentIds: [seo.id, docs.id]),
        ),
      );
      // B has a skill of that id already, so the moved one gets a fresh id.
      await learning.writeSkill(
        profileId: profileB,
        skill: skill(id: "rankings", audience: const SesoriSkillAudience.sesori()),
      );
      final skillsOfA = await skillsOf(profileId: profileA);
      final skillsOfB = await skillsOf(profileId: profileB);

      await decide(
        page: await requestMove(agent: seo),
        option: QuestionPageActionOption.approve,
      );

      final moved = await agents.agentById(agentId: seo.id);
      expect(moved?.profileId, profileB);
      expect(
        (await agents.membersOfProfile(profileId: profileA)).map((member) => member.name),
        unorderedEquals(["Sesori", "Docs"]),
      );
      expect((await duties.ofProfile(profileId: profileB)).single.id, duty.id);
      expect(await duties.ofProfile(profileId: profileA), isEmpty);
      expect(Directory(statePath).existsSync(), isFalse);
      final movedState = await dutyStates.prepare(profileId: profileB, dutyId: duty.id);
      expect(File(p.join(movedState, "seen.json")).readAsStringSync(), "[]");
      expect(await learning.readInstructions(member: seo), isNull);
      expect(await learning.readInstructions(member: moved ?? seo), "Write the SEO pages.");

      final afterA = await skillsOf(profileId: profileA);
      expect(afterA.keys, unorderedEquals(skillsOfA.keys.where((id) => id != "rankings" && id != "titles")));
      expect(afterA["shared"], SesoriSkillAudience.agents(agentIds: [docs.id]));
      expect(afterA["everyone"], SesoriSkillAudience.everyone(returnToAgentIds: [docs.id]));
      final afterB = await skillsOf(profileId: profileB);
      final freshId = afterB.keys.singleWhere((id) => !skillsOfB.containsKey(id) && id != "titles");
      expect(freshId, isNot("rankings"));
      expect(afterB["rankings"], const SesoriSkillAudience.sesori());
      expect(afterB[freshId], SesoriSkillAudience.agents(agentIds: [seo.id]));
      expect(afterB["titles"], SesoriSkillAudience.agents(agentIds: [seo.id]));

      final bySession = {for (final sent in notices.delivered) sent.sessionId: sent.notice};
      expect(bySession.keys, unorderedEquals(["orchestrator-a", "orchestrator-b", seo.sessionId]));
      expect(bySession["orchestrator-a"]?.summary, "Moved SEO to B, as the user approved.");
      expect(bySession["orchestrator-a"]?.guidance, contains("Its duties went along: Audit pages."));
      expect(
        bySession["orchestrator-b"]?.summary,
        "SEO (id: ${seo.id}) joined your profile from A, as the user approved.",
      );
      expect(bySession[seo.sessionId]?.guidance, contains("Call get_brief"));
      expect(await pages.pending(profileId: profileA, query: null), isEmpty);
    });

    test("an item about the user's answer stays with the old profile's Sesori when its agent moves", () async {
      final seo = await createAgent(name: "SEO");
      final answered = await work.addInboxItem(
        inboxItemId: "page-1",
        profileId: profileA,
        forAgentId: seo.id,
        name: "The user answered “Launch”",
      );
      await decide(
        page: await requestMove(agent: seo),
        option: QuestionPageActionOption.approve,
      );

      final (:owner, :item) = (await work.openInboxItems())["page-1"] ?? fail("The item is gone");
      expect((owner.sessionId, item.id), ("orchestrator-a", answered?.id));
      expect(await work.openItemsOf(member: seo), isEmpty);
    });

    test("a move that cannot be stored leaves the item with its agent", () async {
      final seo = await createAgent(name: "SEO");
      await work.addInboxItem(inboxItemId: "page-1", profileId: profileA, forAgentId: seo.id, name: "Answered");
      final page = await requestMove(agent: seo);
      await db.customStatement(
        "CREATE TRIGGER no_items BEFORE INSERT ON sesori_tool_session_records BEGIN SELECT RAISE(ABORT, 'full'); END",
      );
      await decide(page: page, option: QuestionPageActionOption.approve);

      expect((await agents.agentById(agentId: seo.id))?.profileId, profileA);
      expect((await work.openInboxItems())["page-1"]?.owner.id, seo.id);
    });

    test("an approval whose re-check fails moves nothing and tells Sesori why", () async {
      final seo = await createAgent(name: "SEO");
      final duty = await dutyOf(owner: seo);
      final page = await requestMove(agent: seo);
      await agents.addAgent(
        profileId: profileB,
        role: SesoriAgentRole.agent,
        name: "SEO",
        label: null,
        sessionId: "plain",
        pluginId: "fake",
      );

      await decide(page: page, option: QuestionPageActionOption.approve);

      expect((await agents.agentById(agentId: seo.id))?.profileId, profileA);
      expect((await duties.ofProfile(profileId: profileA)).single.id, duty.id);
      expect(await learning.readInstructions(member: seo), "Write the SEO pages.");
      final sent = notices.delivered.single;
      expect(sent.sessionId, "orchestrator-a");
      expect(sent.notice.summary, "SEO wasn't moved to B.\n\nB has a member named SEO now. Nothing changed.");
      expect(
        sent.notice.guidance,
        "The user approved it, but it did not move. B has a member named SEO now. Nothing moved.",
      );
      expect(sent.notice.detail, const SesoriNotice.failure());
    });

    test("an approval whose move throws still tells Sesori it failed", () async {
      final seo = await createAgent(name: "SEO");
      final page = await requestMove(agent: seo);
      duties.beforeTransaction = () async => throw StateError("disk full");

      await decide(page: page, option: QuestionPageActionOption.approve);

      expect((await agents.agentById(agentId: seo.id))?.profileId, profileA);
      final sent = notices.delivered.single;
      expect(sent.sessionId, "orchestrator-a");
      expect(
        sent.notice.summary,
        "Moving SEO to B failed.\n\n"
        "Sesori checks where SEO is now. The bridge log on your computer has the details.",
      );
    });

    test("a target Sesori that waits on the user holds up neither the outcome nor the agent's notice", () async {
      final seo = await createAgent(name: "SEO");
      final page = await requestMove(agent: seo);
      notices.stuckSessionIds.add("orchestrator-b");

      await decide(page: page, option: QuestionPageActionOption.approve);

      expect((await agents.agentById(agentId: seo.id))?.profileId, profileB);
      expect(notices.delivered.map((sent) => sent.sessionId), unorderedEquals(["orchestrator-a", seo.sessionId]));
      expect(
        notices.delivered.singleWhere((sent) => sent.sessionId == "orchestrator-a").notice.summary,
        "Moved SEO to B, as the user approved.",
      );
    });

    test("a note without a pick decides nothing and leaves the page waiting", () async {
      final seo = await createAgent(name: "SEO");
      final page = await requestMove(agent: seo);
      notices.delivered.clear();

      expect(
        await inbox.submitPage(
          pageId: page.page.id,
          revision: page.revision,
          answers: const [
            PageAnswer(questionId: InboxService.actionQuestionId, value: null, note: "Yes, go ahead"),
          ],
          note: null,
        ),
        const PageSubmitInvalid(questionIds: [InboxService.actionQuestionId]),
      );
      await pumpEventQueue();

      expect((await pages.pending(profileId: profileA, query: null)).single.page.id, page.page.id);
      expect(notices.delivered, isEmpty);
    });

    test("a rejection moves nothing and tells Sesori", () async {
      final seo = await createAgent(name: "SEO");

      await decide(
        page: await requestMove(agent: seo),
        option: QuestionPageActionOption.reject,
      );

      expect((await agents.agentById(agentId: seo.id))?.profileId, profileA);
      final sent = notices.delivered.single;
      expect(sent.sessionId, "orchestrator-a");
      expect(sent.notice.summary, "The user rejected moving SEO to B.");
    });

    test("a decision no one acted on before a restart runs once at resume", () async {
      final seo = await createAgent(name: "SEO");
      final page = await requestMove(agent: seo);
      // As if the bridge stopped before acting on the answer.
      await inbox.dispose();
      final secretService = await loadTestSecretService(database: db);
      final restarted = InboxService(
        agents: agents,
        profiles: profiles,
        pages: pages,
        todos: TodoRepository(
          dao: SesoriTodoDao(database: db),
          clock: clock,
        ),
        pageDrafts: buildTestPageDraftService(imagesRoot: Directory.systemTemp.path, secrets: secretService),
        validator: const PageSubmissionValidator(),
        notices: notices,
        answerNotices: const InboxAnswerNoticeBuilder(text: PageAnswerTextBuilder()),
        work: work,
        messages: messages,
        secrets: secretService,
        mcp: FakeMcpRepository(),
        relays: InboxRelayRepository(
          dao: SesoriToolRecordDao(database: db),
          clock: clock,
        ),
      );
      addTearDown(restarted.dispose);
      await pages.answer(
        id: page.page.id,
        revision: page.revision,
        answers: [
          const PageAnswer(
            questionId: InboxService.actionQuestionId,
            value: PageAnswerValue.choice(optionId: "approve"),
            note: null,
          ),
        ],
        note: null,
      );
      restarted.actionDecisions.listen((decision) => decided.add(service.decideMove(decision: decision)));

      for (var i = 0; i < 2; i++) {
        await restarted.resumePending();
        await pumpEventQueue();
        await Future.wait(decided);
        await pumpEventQueue();
      }

      expect((await agents.agentById(agentId: seo.id))?.profileId, profileB);
      expect(notices.delivered.where((sent) => sent.sessionId == "orchestrator-a"), hasLength(1));
    });
  });
}

/// Stores each agent's session as the real service does: the session row and
/// what `register` records, in one transaction.
class _SessionCreation({required final AppDatabase db}) implements SessionCreationService {
  final List<({String pluginId, String? projectId, PromptModel? model})> created = [];

  /// The session each new one was asked to share its folder with.
  final List<String?> inFoldersOf = [];
  final List<String?> accountIds = [];

  /// Runs while the harness creates the session, before its account is set.
  Future<void> Function()? whileCreating;

  /// Runs in the session's transaction after what Sesori records about it.
  Future<void> Function()? afterRegister;

  @override
  Future<Session> createSesoriSession({
    required String pluginId,
    required String? accountId,
    required String? projectId,
    required PromptModel? model,
    required StoredSession? inFolderOf,
    required Future<void> Function({required String sessionId}) register,
  }) async {
    if (accountId == "missing") throw HarnessAccountNotFoundException(pluginId: pluginId, accountId: "missing");
    created.add((pluginId: pluginId, projectId: projectId, model: model));
    inFoldersOf.add(inFolderOf?.id);
    accountIds.add(accountId);
    String? resolvedAccountId;
    final sessionId = "agent-session-${created.length}";
    final project = projectId ?? "/scratch";
    await db.transaction(() async {
      await insertTestSession(
        db: db,
        sessionId: sessionId,
        backendSessionId: "backend-$sessionId",
        pluginId: pluginId,
        projectId: project,
        isDedicated: false,
        createdAt: created.length + 1,
        worktreePath: null,
        baseBranch: null,
        baseCommit: null,
        agent: null,
        agentModel: null,
      );
      await whileCreating?.call();
      // As the session repository does: an account removed meanwhile leaves the session on the computer's login.
      if (accountId != null && await db.sessionDao.harnessAccountExists(accountId: accountId)) {
        await db.sessionDao.setAccount(sessionId: sessionId, accountId: accountId);
        resolvedAccountId = accountId;
      }
      await register(sessionId: sessionId);
      await afterRegister?.call();
    });
    return Session(
      approvalOverride: null,
      autoContinuation: null,
      branchName: null,
      id: sessionId,
      pluginId: pluginId,
      projectID: project,
      directory: project,
      parentID: null,
      title: null,
      time: null,
      promptDefaults: null,
      lastUserActivityAt: null,
      pinOrder: null,
      scheduledTask: null,
      interruption: null,
      forkedFrom: null,
      accountId: resolvedAccountId,
    );
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

/// A second harness an agent can move to.
class _OtherPlugin() extends FakeBridgePlugin {
  @override
  String get id => "other";
}

class _Projects() implements ProjectMutationService {
  final Map<String, OpenProjectOutcome> outcomes = {};
  final List<String> opened = [];

  @override
  Future<OpenProjectOutcome> openProject({required String path, required OpenProjectGitAction gitAction}) async {
    expect(gitAction, OpenProjectGitAction.openWithoutGit);
    opened.add(path);
    return outcomes[path] ?? fail("unexpected folder $path");
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

/// A harness whose list offers `provider/model/large` only, at low effort by default.
const _offering = SessionOptionsAvailable(
  response: SessionOptionsResponse(
    agents: Agents(agents: []),
    providers: ProviderListResponse(
      items: [
        ProviderInfo(
          id: "provider",
          name: "Provider",
          models: {
            "model/large": ProviderModel(
              id: "model/large",
              providerID: "provider",
              name: "Large",
              variants: ["low", "high"],
              defaultVariant: "low",
              family: null,
              fastMode: null,
              releaseDate: null,
            ),
          },
          defaultModelID: null,
        ),
      ],
      connectedOnly: true,
    ),
    commands: CommandListResponse(items: []),
    lastUsedPromptDefaults: null,
    stale: false,
    lastUsedAccountId: null,
  ),
);

/// The harness's models as it lists them in a session's own folder.
class _Providers() implements ProviderRepository {
  ProviderListResponse folderProviders = _offering.response.providers;
  final asked = <({String pluginId, String? directory})>[];

  @override
  Future<ProviderListResponse> getFolderProviders({required String pluginId, required String directory}) async {
    asked.add((pluginId: pluginId, directory: directory));
    return folderProviders;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _UnusedNotices() implements SessionNoticeService {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _UnusedLegacyTasks() implements LegacyTaskAdoptionService {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _RecordingImports() implements CatalogImportService {
  int rescans = 0;

  /// Completes the rescans; left open, they outlast the wait.
  Completer<void> finish = Completer<void>()..complete();

  @override
  Future<void> rescanAll() {
    rescans++;
    return finish.future;
  }

  @override
  bool knowsPlugin({required String pluginId}) => const {"fake", "other"}.contains(pluginId);

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _RecordingApprovals() implements PermissionAutoApprovalService {
  int approvePendingCalls = 0;

  @override
  Future<void> approvePending() async => approvePendingCalls++;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _WakeUpAdoption() implements WakeUpAdoptionService {
  final List<String> adoptedSessions = [];

  @override
  Future<void> adoptSession({required String sessionId}) async => adoptedSessions.add(sessionId);

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Aborts() implements SessionAbortService {
  final List<String> aborted = [];

  /// What a stop answers; unset, no stop is expected.
  SessionAbortResult? outcome;

  /// Runs at each stop, before it answers.
  void Function()? onAbort;

  @override
  Future<SessionAbortResult> abortSession({
    required String sessionId,
    required SessionAbortSubAgentPolicy subAgents,
    required bool useAtomicStop,
    required SessionStopSource source,
  }) async {
    aborted.add(sessionId);
    onAbort?.call();
    return outcome ?? (throw StateError("no stop expected for $sessionId"));
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

/// Hands off with [outcome], once [hold] completes when set.
class _Handoffs() implements HarnessHandoffService {
  final List<({String memberName, String previousSessionId, String newSessionId})> calls = [];
  HarnessHandoff outcome = const HarnessHandoff.summarized(summary: "They shipped the fix.", transcriptPath: "/t/a.md");
  Future<void>? hold;

  /// Holds for the next hand-offs, one each, in order, before [hold].
  final List<Future<void>> nextHolds = [];

  @override
  Future<HarnessHandoff> handOff({
    required String memberName,
    required String previousSessionId,
    required String previousHarnessName,
    required String newSessionId,
  }) async {
    calls.add((memberName: memberName, previousSessionId: previousSessionId, newSessionId: newSessionId));
    if (nextHolds.isNotEmpty) await nextHolds.removeAt(0);
    if (hold case final hold?) await hold;
    return outcome;
  }
}

/// Stores hand-offs in [_records], the next save waiting for [holdNextSave]
/// when set.
class _GatedHandoffRecords({required final HarnessHandoffRepository _records}) implements HarnessHandoffRepository {
  Future<void>? holdNextSave;

  @override
  Future<void> save({required String sessionId, required HarnessHandoff handoff}) async {
    final held = holdNextSave;
    holdNextSave = null;
    if (held != null) await held;
    await _records.save(sessionId: sessionId, handoff: handoff);
  }

  @override
  Future<HarnessHandoff?> forSession({required String sessionId}) => _records.forSession(sessionId: sessionId);

  @override
  Future<void> clear({required String sessionId}) => _records.clear(sessionId: sessionId);
}

/// The harness the agents start on, with the sessions it reports at work.
class _ActivePlugin() extends FakeBridgePlugin {
  List<PluginProjectActivitySummary> summaries = const [];

  @override
  List<PluginProjectActivitySummary> getActiveSessionsSummary() => summaries;
}

class _Continuations() implements SessionContinuationService {
  final List<String> disabledSessions = [];
  final List<String> cancelledSessions = [];

  /// Makes the stop that a pause runs fail.
  bool failCancel = false;

  @override
  Future<void> cancelPending({required String sessionId}) async {
    if (failCancel) throw StateError("the harness is gone");
    cancelledSessions.add(sessionId);
  }

  @override
  Future<Session> setEnabled({required String sessionId, required bool enabled}) async {
    if (!enabled) disabledSessions.add(sessionId);
    throw UnimplementedError("retirement ignores the session it returns");
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

/// Records the duty approvals withdrawn.
class _SecretCommands() implements SecretCommandRepository {
  final List<Map<String, String>> environments = [];

  @override
  Future<SecretCommandResult> run({
    required String command,
    required String workingDirectory,
    required Map<String, String> environment,
    required Duration timeout,
    required int captureLimit,
    required Future<void> stop,
  }) async {
    environments.add(environment);
    return const SecretCommandExited(
      exitCode: 0,
      stdout: CapturedOutput(text: "", cut: false, malformed: false),
      stderr: CapturedOutput(text: "", cut: false, malformed: false),
    );
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _SecretRuns() implements SecretRunService {
  final List<String> withdrawn = [];

  /// The sessions that received each secret, by id.
  final Map<String, Set<String>> given = {};

  @override
  bool wasGiven({required String secretId, required String sessionId}) => given[secretId]?.contains(sessionId) ?? false;

  /// Each session move it heard of.
  final List<({String from, String to})> moves = [];

  @override
  void sessionMoved({required String from, required String to}) => moves.add((from: from, to: to));

  @override
  Future<void> withdrawDutyApproval({required String todoId, required String reason}) async => withdrawn.add(todoId);

  /// The agents retired, by id.
  final List<String> retired = [];

  /// Hears of a retired agent too, when set.
  SecretRunService? waiting;

  @override
  Future<void> agentRetired({required String agentId}) async {
    retired.add(agentId);
    await waiting?.agentRetired(agentId: agentId);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Duties({required super.dao}) extends DutyRepository {
  /// When set, runs right before the next transaction starts, once.
  Future<void> Function()? beforeTransaction;

  /// When set, every reassignment fails with it.
  Object? reassignFailure;

  @override
  Future<void> reassign({required List<SesoriDuty> handed}) async {
    if (reassignFailure case final failure?) throw failure;
    await super.reassign(handed: handed);
  }

  @override
  Future<T> transaction<T>({required Future<T> Function() action}) async {
    final before = beforeTransaction;
    beforeTransaction = null;
    await before?.call();
    return await super.transaction(action: action);
  }
}

class _Sends() implements SessionSendService {
  final List<(String, String)> calls = [];

  /// When set, the next send completes with it.
  Future<void>? next;

  /// When set, every send fails with it.
  SessionSendRejectedException? failure;

  /// When set, runs once the caller's target check let the handoff through.
  Future<void> Function()? afterTargetCheck;

  @override
  Future<void> send({
    required String sourceSessionId,
    required String targetSessionId,
    required Future<String?> Function()? targetRefusal,
  }) async {
    calls.add((sourceSessionId, targetSessionId));
    if (failure case final failure?) throw failure;
    if (next case final next?) await next;
    if (await targetRefusal?.call() case final reason?) {
      throw SessionSendRejectedException(
        code: SendToSessionErrorCode.targetRefused,
        userFacingReason: reason,
        cause: null,
        causeStackTrace: null,
      );
    }
    await afterTargetCheck?.call();
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _UnusedAgentWorktreeService() implements AgentWorktreeService {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

/// Records the starts the tool asks for.
class _OneOffTasks() implements OneOffTaskService {
  final List<
    ({String caller, String name, String prompt, String pluginId, PromptModel? model, SessionVariant? variant})
  >
  started = [];
  OneOffTaskLimitException? limit;

  @override
  Future<Session> start({
    required SesoriToolCaller caller,
    required String name,
    required String prompt,
    required String pluginId,
    required String? accountId,
    required PromptModel? model,
    required SessionVariant? variant,
    required String? folder,
  }) async {
    if (limit case final limit?) throw limit;
    started.add((
      caller: caller.sessionId,
      name: name,
      prompt: prompt,
      pluginId: pluginId,
      model: model,
      variant: variant,
    ));
    return Session(
      approvalOverride: null,
      autoContinuation: null,
      branchName: null,
      id: "task-session",
      pluginId: pluginId,
      projectID: "/scratch",
      directory: "/scratch",
      parentID: null,
      title: name,
      time: null,
      promptDefaults: null,
      lastUserActivityAt: null,
      pinOrder: null,
      scheduledTask: null,
      interruption: null,
      forkedFrom: null,
      accountId: null,
    );
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
