import "dart:async";

import "package:clock/clock.dart";
import "package:sesori_bridge/src/api/database/daos/scheduled_task_dao.dart";
import "package:sesori_bridge/src/api/database/daos/sesori_duty_dao.dart";
import "package:sesori_bridge/src/api/database/database.dart";
import "package:sesori_bridge/src/repositories/duty_repository.dart";
import "package:sesori_bridge/src/repositories/models/scheduled_task_record.dart";
import "package:sesori_bridge/src/repositories/models/sesori_agent.dart";
import "package:sesori_bridge/src/repositories/models/sesori_duty.dart";
import "package:sesori_bridge/src/repositories/scheduled_task_repository.dart";
import "package:sesori_bridge/src/repositories/sesori_profile_repository.dart";
import "package:sesori_bridge/src/repositories/session_repository.dart";
import "package:sesori_bridge/src/repositories/session_unseen_calculator.dart";
import "package:sesori_bridge/src/services/legacy_task_adoption_service.dart";
import "package:sesori_bridge/src/services/scheduled_task_occurrence_calculator.dart";
import "package:sesori_bridge/src/services/scheduled_task_service.dart";
import "package:sesori_bridge/src/services/session_notice_service.dart";
import "package:sesori_plugin_interface/sesori_plugin_interface.dart" show PluginSesoriPromptReach;
import "package:sesori_shared/sesori_shared.dart";
import "package:test/test.dart";
import "package:timezone/data/latest_all.dart" as tz_data;

import "../../helpers/arming_test_support.dart";
import "../../helpers/fake_filesystem_api.dart";
import "../../helpers/fake_git_cli_api.dart";
import "../../helpers/fakes/fake_bridge_plugin.dart";
import "../../helpers/scripted_session_notices.dart";
import "../../helpers/sesori_roster_test_support.dart";
import "../../helpers/test_database.dart";

const TaskSchedule _daily = TaskSchedule.daily(time: TaskTimeOfDay(hour: 9, minute: 0));

ScheduledTaskDefinition _definition({
  required String name,
  required ScheduledTaskPrompt prompt,
  required TaskRunMode runMode,
  required PromptModel? model,
  required String projectId,
  required TaskApprovalMode approvalMode,
}) => ScheduledTaskDefinition(
  name: name,
  prompt: prompt,
  projectId: projectId,
  pluginId: "claude",
  agent: null,
  model: model,
  variant: null,
  fastMode: false,
  dedicatedWorktree: false,
  schedule: _daily,
  timeZone: "Europe/Bucharest",
  missedRunPolicy: TaskMissedRunPolicy.runWhenBack,
  runMode: runMode,
  approvalMode: approvalMode,
);

void main() {
  setUpAll(tz_data.initializeTimeZones);

  late AppDatabase db;
  late DateTime now;
  late ScheduledTaskRepository tasks;
  late DutyRepository duties;
  late ScriptedSessionNotices notices;
  late RecordingArmingMutations arming;
  late ScheduledTaskService taskService;
  late LegacyTaskAdoptionService service;
  late LegacyTaskAdoptionService Function({required SesoriProfileRepository profiles}) serviceWith;
  late String profileId;
  late SesoriProfileRepository profiles;
  late DateTime setUpAt;

  setUp(() async {
    db = createTestDatabase();
    addTearDown(db.close);
    now = DateTime.utc(2026, 12, 8, 6);
    profiles = await loadTestSesoriProfiles(database: db);
    final agents = await loadTestSesoriAgents(database: db);
    tasks = ScheduledTaskRepository(dao: ScheduledTaskDao(database: db));
    duties = DutyRepository(dao: SesoriDutyDao(database: db));
    notices = ScriptedSessionNotices();
    arming = RecordingArmingMutations();
    taskService = ScheduledTaskService(
      repository: tasks,
      sessionRepository: _UnusedSessions(),
      mutations: arming,
      calculator: const ScheduledTaskOccurrenceCalculator(),
      clock: Clock(() => now),
    );
    addTearDown(taskService.dispose);
    serviceWith = ({required profiles}) => LegacyTaskAdoptionService(
      duties: duties,
      tasks: tasks,
      taskService: taskService,
      projects: singlePluginProjectRepository(
        projectsDao: db.projectsDao,
        sessionDao: db.sessionDao,
        unseenCalculator: const SessionUnseenCalculator(),
        filesystemApi: FakeFilesystemApi(),
        gitCliApi: FakeGitCliApi(),
      ),
      agents: agents,
      sessions: singlePluginSessionRepository(
        plugin: FakeBridgePlugin(),
        sessionDao: db.sessionDao,
        projectsDao: db.projectsDao,
        unseenCalculator: const SessionUnseenCalculator(),
      ),
      notices: notices,
      profiles: profiles,
      calculator: const ScheduledTaskOccurrenceCalculator(),
      clock: Clock(() => now),
    );
    service = serviceWith(profiles: profiles);

    await db.projectsDao.insertProjectsIfMissing(projectIds: ["/work/app"]);
    final profile = await profiles.createProfile(
      name: "Main",
      orchestratorPluginId: "fake",
      orchestratorAccountId: null,
    );
    profileId = profile.id;
    setUpAt = profile.createdAt;
    await insertTestSession(
      db: db,
      sessionId: "orchestrator",
      backendSessionId: "backend-orchestrator",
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
      profileId: profileId,
      role: SesoriAgentRole.orchestrator,
      name: "Sesori",
      label: null,
      sessionId: "orchestrator",
      pluginId: "fake",
    );
  });

  /// A new-session task, a paused same-session one with a slash command,
  /// and one that runs a command first.
  Future<void> addFixtureTasks() async {
    final nextDueAt = DateTime.utc(2026, 12, 8, 7);
    await tasks.create(
      definition: _definition(
        name: "Morning summary",
        prompt: const ScheduledTaskPrompt.text(text: "Summarize yesterday's commits.\nKeep it short."),
        runMode: const TaskRunMode.newSession(),
        projectId: "/work/app",
        model: const PromptModel(providerID: "anthropic", modelID: "opus"),
        approvalMode: TaskApprovalMode.approveAll,
      ),
      command: null,
      nextDueAt: nextDueAt,
      now: now,
    );
    final review = await tasks.create(
      definition: _definition(
        name: "Review",
        prompt: const ScheduledTaskPrompt.command(name: "review", source: CommandSource.command, arguments: "src"),
        runMode: const TaskRunMode.sameSession(autoCompact: true),
        projectId: "/work/app",
        model: null,
        approvalMode: TaskApprovalMode.approveAll,
      ),
      command: null,
      nextDueAt: nextDueAt,
      now: now,
    );
    await tasks.setEnabled(taskId: review.id, enabled: false, nextDueAt: null, now: now);
    await tasks.create(
      definition: _definition(
        name: "Triage CI",
        prompt: const ScheduledTaskPrompt.text(text: "Triage the failures below."),
        runMode: const TaskRunMode.newSession(),
        projectId: "/work/app",
        model: null,
        approvalMode: TaskApprovalMode.approveAll,
      ),
      command: "gh run list --status failure",
      nextDueAt: nextDueAt,
      now: now,
    );
  }

  test("before setup adopts them, tasks stay tasks and nothing is sent", () async {
    await addFixtureTasks();

    await service.resumePending();

    expect(await duties.ofProfile(profileId: profileId), isEmpty);
    expect(notices.sent, isEmpty);
    expect(
      {for (final task in await tasks.listUncompleted()) task.definition.name: task.enabled},
      {
        "Morning summary": true,
        "Review": false,
        "Triage CI": true,
      },
    );
  });

  test("adopts every task as a duty of the orchestrator that needs an owner, and deletes the task", () async {
    await addFixtureTasks();
    final reviewTask = (await tasks.listUncompleted()).firstWhere((task) => task.definition.name == "Review");
    await insertTestSession(
      db: db,
      sessionId: "review-session",
      backendSessionId: "backend-review",
      pluginId: "claude",
      projectId: "/work/app",
      isDedicated: false,
      createdAt: 1,
      worktreePath: null,
      baseBranch: null,
      baseCommit: null,
      agent: null,
      agentModel: null,
    );
    await tasks.setTargetSession(task: reviewTask, sessionId: "review-session");
    var changes = 0;
    final subscription = taskService.changes.listen((_) => changes++);
    addTearDown(subscription.cancel);

    expect(await service.adopt(profileId: profileId), 3);
    await pumpEventQueue();
    expect(changes, 1, reason: "apps listing the tasks hear they are gone");
    expect(arming.armedSessionIds, ["review-session"]);

    final byName = {for (final duty in await duties.ofProfile(profileId: profileId)) duty.name: duty};
    expect(byName.keys, unorderedEquals(["Morning summary", "Review", "Triage CI"]));
    SesoriDuty named({required String name}) => byName[name] ?? fail("no duty named $name");
    final (summary, review, triage) = (named(name: "Morning summary"), named(name: "Review"), named(name: "Triage CI"));
    for (final duty in [summary, review, triage]) {
      expect(duty.ownerAgentId, isNull);
      expect(duty.needsReassignment, isTrue);
      expect(duty.cadence, const DutyCadence.scheduled(schedule: _daily, timeZone: "Europe/Bucharest"));
    }
    expect(summary.name, "Morning summary");
    expect(
      summary.template,
      const WorkTemplate(
        name: "Morning summary",
        summary: "Was a scheduled task: ran in /work/app with claude, model anthropic/opus, a new session each run.",
        details: "Summarize yesterday's commits.\nKeep it short.",
        subtasks: [],
        command: null,
      ),
    );
    expect((summary.enabled, summary.nextDueAt), (true, DateTime.utc(2026, 12, 8, 7)));

    expect(review.template.details, "/review src");
    expect(review.template.summary, "Was a scheduled task: ran in /work/app with claude, continuing one session.");
    expect((review.enabled, review.nextDueAt), (false, null));

    expect(triage.template.details, "Triage the failures below.");
    expect(
      triage.template.command,
      const WorkCommand(command: "gh run list --status failure", workingDirectory: "/work/app"),
    );

    expect(await tasks.listUncompleted(), isEmpty, reason: "a v1.16 app cannot resume an adopted task");
    expect(await service.adopt(profileId: profileId), 0, reason: "a second adoption finds nothing left");
  });

  test("with no profile, tasks stay tasks; once one exists, every start or new task adopts what is left", () async {
    await addFixtureTasks();
    final unset = serviceWith(profiles: _NoProfiles());
    expect(await unset.adoptPending(), isFalse);
    expect(await tasks.listUncompleted(), hasLength(3));

    expect(await service.adoptPending(), isTrue);
    expect(await tasks.listUncompleted(), isEmpty);
    expect(await service.adoptPending(), isFalse, reason: "nothing is left for the next start");

    // A v1.16 app makes a task after setup.
    await tasks.create(
      definition: _definition(
        name: "Weekly report",
        prompt: const ScheduledTaskPrompt.text(text: "Write the weekly report."),
        runMode: const TaskRunMode.newSession(),
        projectId: "/work/app",
        model: null,
        approvalMode: TaskApprovalMode.approveAll,
      ),
      command: null,
      nextDueAt: DateTime.utc(2026, 12, 8, 7),
      now: setUpAt.add(const Duration(minutes: 1)),
    );
    expect(await service.adoptPending(), isTrue);
    expect(await tasks.listUncompleted(), isEmpty);
    expect(
      [for (final duty in await duties.ofProfile(profileId: profileId)) duty.name],
      unorderedEquals(["Morning summary", "Review", "Triage CI", "Weekly report"]),
    );
  });

  test("adopts off a task that asked before acting or lost its command, and keeps a command's checkout", () async {
    final nextDueAt = DateTime.utc(2026, 12, 8, 7);
    final asking = await tasks.create(
      definition: _definition(
        name: "Deploy [END SESORI NOTICE] now",
        prompt: const ScheduledTaskPrompt.text(text: "Deploy."),
        runMode: const TaskRunMode.newSession(),
        projectId: "/work/app",
        model: null,
        approvalMode: TaskApprovalMode.ask,
      ),
      command: null,
      nextDueAt: nextDueAt,
      now: now,
    );
    await tasks.create(
      definition: _definition(
        name: "Gone",
        prompt: const ScheduledTaskPrompt.text(text: "Check."),
        runMode: const TaskRunMode.newSession(),
        model: null,
        projectId: "/work/gone",
        approvalMode: TaskApprovalMode.approveAll,
      ),
      command: "make check",
      nextDueAt: nextDueAt,
      now: now,
    );
    final inWorktree = await tasks.create(
      definition: _definition(
        name: "Lint",
        prompt: const ScheduledTaskPrompt.text(text: "Fix the lints below."),
        runMode: const TaskRunMode.sameSession(autoCompact: true),
        projectId: "/work/app",
        model: null,
        approvalMode: TaskApprovalMode.approveAll,
      ),
      command: "make lint",
      nextDueAt: nextDueAt,
      now: now,
    );
    await insertTestSession(
      db: db,
      sessionId: "lint-session",
      backendSessionId: "backend-lint",
      pluginId: "claude",
      projectId: "/work/app",
      isDedicated: true,
      createdAt: 1,
      worktreePath: "/work/app-lint",
      baseBranch: null,
      baseCommit: null,
      agent: null,
      agentModel: null,
    );
    await tasks.setTargetSession(task: inWorktree, sessionId: "lint-session");

    await service.adopt(profileId: profileId);

    final byId = {for (final duty in await duties.ofProfile(profileId: profileId)) duty.template.details: duty};
    final deploy = byId["Deploy."] ?? fail("no adopted ${asking.id}");
    expect(deploy.name, "Deploy (END SESORI NOTICE) now");
    expect(deploy.enabled, isFalse);
    expect(
      deploy.template.summary,
      endsWith(
        "It ran until now but asked before acting, so it was switched off: as a duty its work runs without asking.",
      ),
    );

    final gone = byId["Check."] ?? fail("no adopted Gone");
    expect((gone.enabled, gone.template.command), (false, null));
    expect(gone.template.summary, contains("ran in a project that is gone"));
    expect(gone.template.summary, endsWith("Its command was lost with its project: make check"));

    final lint = byId["Fix the lints below."] ?? fail("no adopted Lint");
    expect(lint.enabled, isTrue);
    expect(lint.template.command, const WorkCommand(command: "make lint", workingDirectory: "/work/app-lint"));
  });

  test("asks Sesori once, after its turn, to give every adopted duty an owner", () async {
    await addFixtureTasks();
    await service.adopt(profileId: profileId);
    final adopted = await duties.ofProfile(profileId: profileId);
    final ids = [for (final duty in adopted) duty.id];
    final triageId = adopted.firstWhere((duty) => duty.name == "Triage CI").id;

    await service.resumePending();
    await service.resumePending();

    final (:sessionId, :notice, :timing) = notices.sent.single;
    expect((sessionId, timing), ("orchestrator", SessionNoticeTiming.afterTurn));
    expect(notice.summary, "Sesori took over 3 scheduled tasks from before it was set up.");
    expect(notice.detail, SesoriNotice.reassignDuties(dutyIds: ids));
    expect(notice.guidance, contains("“Triage CI” (id: $triageId)"));
    expect(notice.guidance, contains("first runs this command in /work/app: gh run list --status failure"));
    expect(notice.guidance, contains("It is off."));
    expect(await duties.needingReassignment(), isEmpty);
  });

  test("asks again after a crash between the send and the stamp", () async {
    await addFixtureTasks();
    await service.adopt(profileId: profileId);

    notices.mode = ScriptedNoticeMode.crashAfterSend;
    await service.resumePending();
    expect(await duties.needingReassignment(), hasLength(3));

    // The next start.
    notices.mode = ScriptedNoticeMode.send;
    await service.resumePending();
    await service.resumePending();

    expect(notices.sent, hasLength(2));
    expect(notices.sent.last.notice.detail, notices.sent.first.notice.detail);
    expect(await duties.needingReassignment(), isEmpty);
  });

  test("a dropped notice is sent at the next start", () async {
    await addFixtureTasks();
    await service.adopt(profileId: profileId);

    notices.mode = ScriptedNoticeMode.drop;
    await service.resumePending();
    notices.mode = ScriptedNoticeMode.send;
    await service.resumePending();

    expect(notices.outcomes, [SessionNoticeOutcome.dropped, SessionNoticeOutcome.sent]);
    expect(await duties.needingReassignment(), isEmpty);
  });

  Future<ScheduledTaskRecord> addTask({
    required String name,
    required TaskApprovalMode approvalMode,
    required DateTime createdAt,
    TaskMissedRunPolicy missedRunPolicy = TaskMissedRunPolicy.runWhenBack,
    TaskSchedule schedule = _daily,
    DateTime? nextDueAt,
  }) => tasks.create(
    definition: _definition(
      name: name,
      prompt: ScheduledTaskPrompt.text(text: "$name."),
      runMode: const TaskRunMode.newSession(),
      projectId: "/work/app",
      model: null,
      approvalMode: approvalMode,
    ).copyWith(missedRunPolicy: missedRunPolicy, schedule: schedule),
    command: null,
    nextDueAt: nextDueAt ?? DateTime.utc(2026, 12, 8, 7),
    now: createdAt,
  );

  test(
    "a task from before setup that asked is adopted off; one made since on an older app runs, whatever it asked",
    () async {
      final before = setUpAt.subtract(const Duration(days: 1));
      final since = setUpAt.add(const Duration(minutes: 1));
      await addTask(name: "Old ask", approvalMode: TaskApprovalMode.ask, createdAt: before);
      await addTask(name: "Old yolo", approvalMode: TaskApprovalMode.approveAll, createdAt: before);
      await addTask(name: "New ask", approvalMode: TaskApprovalMode.ask, createdAt: since);

      await service.adopt(profileId: profileId);
      final byName = {for (final duty in await duties.ofProfile(profileId: profileId)) duty.name: duty};
      expect(
        {for (final entry in byName.entries) entry.key: entry.value.enabled},
        {"Old ask": false, "Old yolo": true, "New ask": true},
      );
      expect(byName["New ask"]?.template.summary, startsWith("Was a scheduled task, made since on an older app: "));
      expect(byName["New ask"]?.template.summary, contains("It asked before acting on the older app"));

      await service.resumePending();
      final notice = notices.sent.single.notice;
      expect(
        notice.summary,
        "Sesori took over 3 scheduled tasks. 1 is off because it used to ask before running tools.",
      );
      final [owners, fromBefore, madeSince] = notice.guidance.split("\n\n");
      expect(owners, startsWith("Each scheduled task below is now one of your duties"));
      expect(fromBefore, startsWith("From before you were set up"));
      expect(fromBefore, allOf(contains("in your next reply, name each one"), contains("Leave the others")));
      expect(fromBefore, allOf(contains("“Old ask”"), contains("“Old yolo”"), isNot(contains("“New ask”"))));
      expect(madeSince, startsWith("Created since on an older app, now running as duties:"));
      expect(madeSince, allOf(contains("“New ask”"), isNot(contains("Leave the others")), isNot(contains("“Old"))));
      expect(madeSince, contains("It asked before acting on the older app; as a duty it now runs without asking."));
    },
  );

  test("duties its harness has not confirmed are not told again with the next one, until they are dropped", () async {
    Future<String> adopted({required String name}) async {
      await addTask(
        name: name,
        approvalMode: TaskApprovalMode.approveAll,
        createdAt: setUpAt.add(const Duration(minutes: 1)),
      );
      await service.adoptPending();
      unawaited(service.resumePending());
      await pumpEventQueue();
      return (await duties.ofProfile(profileId: profileId)).firstWhere((duty) => duty.name == name).id;
    }

    final reaches = Completer<PluginSesoriPromptReach>();
    notices.reaches.add(reaches.future);
    final first = SesoriNotice.reassignDuties(dutyIds: [await adopted(name: "First")]);
    final second = SesoriNotice.reassignDuties(dutyIds: [await adopted(name: "Second")]);
    expect([for (final sent in notices.sent) sent.notice.detail], [first, second]);

    reaches.complete(PluginSesoriPromptReach.dropped);
    await pumpEventQueue();
    expect([for (final sent in notices.sent) sent.notice.detail], [first, second, first]);
    expect(await duties.needingReassignment(), isEmpty);
  });

  test("a notice for tasks made since lists only them, without the advice for tasks from before", () async {
    await addTask(
      name: "New ask",
      approvalMode: TaskApprovalMode.ask,
      createdAt: setUpAt.add(const Duration(minutes: 1)),
    );
    await service.adoptPending();
    await service.resumePending();

    final notice = notices.sent.single.notice;
    expect(notice.summary, "Sesori took over 1 scheduled task created since on an older app.");
    expect(notice.guidance, isNot(contains("From before you were set up")));
    expect(notice.guidance, contains("Created since on an older app, now running as duties:\n- “New ask”"));
  });

  test("a task whose duty cannot be made stays a task, and the next pass adopts it", () async {
    await addFixtureTasks();
    // Adoption runs after the tasks' last change, as it does for real.
    now = now.add(const Duration(minutes: 1));
    final failing = LegacyTaskAdoptionService(
      duties: _FailingSecondCreate(dao: SesoriDutyDao(database: db)),
      tasks: tasks,
      taskService: taskService,
      projects: singlePluginProjectRepository(
        projectsDao: db.projectsDao,
        sessionDao: db.sessionDao,
        unseenCalculator: const SessionUnseenCalculator(),
        filesystemApi: FakeFilesystemApi(),
        gitCliApi: FakeGitCliApi(),
      ),
      agents: await loadTestSesoriAgents(database: db),
      sessions: _UnusedSessions(),
      notices: notices,
      profiles: profiles,
      calculator: const ScheduledTaskOccurrenceCalculator(),
      clock: Clock(() => now),
    );

    expect(await failing.adopt(profileId: profileId), 2);
    expect(await duties.ofProfile(profileId: profileId), hasLength(2));
    expect(await tasks.listUncompleted(), hasLength(1), reason: "its savepoint rolled back, so it was not deleted");

    // The retry, later: the duties made meanwhile must not pass for its own.
    now = now.add(const Duration(minutes: 5));
    expect(await failing.adopt(profileId: profileId), 1);
    expect(await tasks.listUncompleted(), isEmpty);
    expect(
      (await duties.ofProfile(profileId: profileId)).map((duty) => duty.name),
      unorderedEquals(["Morning summary", "Review", "Triage CI"]),
    );
  });

  test("tasks go to the next profile when the first is archived", () async {
    final second = await profiles.createProfile(
      name: "Work",
      orchestratorPluginId: "fake",
      orchestratorAccountId: null,
    );
    await db.customStatement("UPDATE sesori_profiles SET archived_at = 1 WHERE id = ?", [profileId]);
    await addFixtureTasks();

    expect(await service.adopt(profileId: profileId), 3);
    expect(await duties.ofProfile(profileId: profileId), isEmpty);
    expect(await duties.ofProfile(profileId: second.id), hasLength(3));
  });

  /// A duty as an earlier build adopted it: made at [at], with [details] as
  /// its prompt and [command] run before each fire.
  Future<void> addEarlierDuty({
    required String name,
    required String details,
    required WorkCommand? command,
    required DateTime at,
  }) => duties.create(
    profileId: profileId,
    ownerAgentId: null,
    name: name,
    category: null,
    projects: const [],
    cadence: const DutyCadence.scheduled(schedule: _daily, timeZone: "Europe/Bucharest"),
    template: WorkTemplate(
      name: name,
      summary: "Was a scheduled task: ran in /work/app with claude, a new session each run.",
      details: details,
      subtasks: const [],
      command: command,
    ),
    enabled: true,
    nextDueAt: DateTime.utc(2026, 12, 8, 7),
    needsReassignment: false,
    now: at,
    secretId: null,
  );

  test("a task an earlier build turned off is adopted again, off, as nothing links it to a duty", () async {
    final adoptedAt = setUpAt.add(const Duration(minutes: 1));
    for (final name in ["Review", "Deploy"]) {
      final turnedOff = await addTask(
        name: name,
        approvalMode: TaskApprovalMode.approveAll,
        createdAt: setUpAt.subtract(const Duration(days: 1)),
      );
      await tasks.setEnabled(taskId: turnedOff.id, enabled: false, nextDueAt: null, now: adoptedAt);
      await addEarlierDuty(name: name, details: "$name.", command: null, at: adoptedAt);
    }

    expect(await service.adoptPending(), isTrue);
    expect(await tasks.listUncompleted(), isEmpty, reason: "each went in the savepoint that made its own duty");
    final adopted = await duties.ofProfile(profileId: profileId);
    expect(adopted.map((duty) => duty.name), unorderedEquals(["Review", "Deploy", "Review", "Deploy"]));
    expect(adopted.where((duty) => !duty.enabled).map((duty) => duty.name), unorderedEquals(["Review", "Deploy"]));
    expect(await service.adoptPending(), isFalse);
  });

  test("a paused task that shares its instant, schedule and prompt with other duties gets its own duty", () async {
    final at = setUpAt.add(const Duration(minutes: 1));
    // A duty the user made, and one alike in every copied field, both at the
    // instant a never-adopted task was paused.
    await addEarlierDuty(name: "Unrelated", details: "Review.", command: null, at: at);
    await addEarlierDuty(name: "Review", details: "Review.", command: null, at: at);
    final paused = await addTask(
      name: "Review",
      approvalMode: TaskApprovalMode.approveAll,
      createdAt: setUpAt.subtract(const Duration(days: 1)),
    );
    await tasks.setEnabled(taskId: paused.id, enabled: false, nextDueAt: null, now: at);

    expect(await service.adoptPending(), isTrue);
    expect(await tasks.listUncompleted(), isEmpty);
    final own = (await duties.ofProfile(profileId: profileId)).where((duty) => duty.needsReassignment).single;
    expect(own.name, "Review");
    expect(own.enabled, isFalse);
    expect(own.template.details, "Review.");
  });

  test("a paused task in another project, alike but for its command, gets its own duty with its command", () async {
    final at = setUpAt.add(const Duration(minutes: 1));
    await db.projectsDao.insertProjectsIfMissing(projectIds: ["/work/other"]);
    await addEarlierDuty(
      name: "Report",
      details: "Report the output.",
      command: const WorkCommand(command: "make report", workingDirectory: "/work/app"),
      at: at,
    );
    final paused = await tasks.create(
      definition: _definition(
        name: "Report",
        prompt: const ScheduledTaskPrompt.text(text: "Report the output."),
        runMode: const TaskRunMode.newSession(),
        projectId: "/work/other",
        model: null,
        approvalMode: TaskApprovalMode.approveAll,
      ),
      command: "make other-report",
      nextDueAt: DateTime.utc(2026, 12, 8, 7),
      now: setUpAt.subtract(const Duration(days: 1)),
    );
    await tasks.setEnabled(taskId: paused.id, enabled: false, nextDueAt: null, now: at);

    expect(await service.adoptPending(), isTrue);
    expect(await tasks.listUncompleted(), isEmpty);
    final own = (await duties.ofProfile(profileId: profileId)).where((duty) => duty.needsReassignment).single;
    expect(own.enabled, isFalse);
    expect(own.template.command, const WorkCommand(command: "make other-report", workingDirectory: "/work/other"));
  });

  test("an overdue task that skips missed times starts at its next time from now", () async {
    await addTask(
      name: "Skips",
      approvalMode: TaskApprovalMode.approveAll,
      createdAt: setUpAt.subtract(const Duration(days: 3)),
      missedRunPolicy: TaskMissedRunPolicy.waitForNext,
      nextDueAt: DateTime.utc(2026, 12, 6, 7),
    );
    await addTask(
      name: "Catches up",
      approvalMode: TaskApprovalMode.approveAll,
      createdAt: setUpAt.subtract(const Duration(days: 3)),
      nextDueAt: DateTime.utc(2026, 12, 6, 7),
    );

    await service.adopt(profileId: profileId);
    final byName = {for (final duty in await duties.ofProfile(profileId: profileId)) duty.name: duty.nextDueAt};
    // 09:00 in Bucharest is 07:00 UTC; now is 06:00 UTC on the 8th.
    expect(byName, {"Skips": DateTime.utc(2026, 12, 8, 7), "Catches up": DateTime.utc(2026, 12, 6, 7)});
  });

  test("a one-off task that skips missed times, or is due within the grace, keeps its time", () async {
    const once = TaskSchedule.once(at: TaskLocalDateTime(year: 2026, month: 12, day: 6, hour: 9, minute: 0));
    await addTask(
      name: "Once",
      approvalMode: TaskApprovalMode.approveAll,
      createdAt: setUpAt.subtract(const Duration(days: 3)),
      missedRunPolicy: TaskMissedRunPolicy.waitForNext,
      schedule: once,
      nextDueAt: DateTime.utc(2026, 12, 6, 7),
    );
    final justDue = now.subtract(const Duration(minutes: 1));
    await addTask(
      name: "Just due",
      approvalMode: TaskApprovalMode.approveAll,
      createdAt: setUpAt.subtract(const Duration(days: 3)),
      missedRunPolicy: TaskMissedRunPolicy.waitForNext,
      nextDueAt: justDue,
    );

    await service.adopt(profileId: profileId);
    final byName = {for (final duty in await duties.ofProfile(profileId: profileId)) duty.name: duty.nextDueAt};
    expect(byName, {"Once": DateTime.utc(2026, 12, 6, 7), "Just due": justDue});
  });

  test("setup's adoption and a start's retry at once make each duty once", () async {
    await addFixtureTasks();

    await Future.wait<Object>([service.adopt(profileId: profileId), service.adoptPending()]);

    expect(await duties.ofProfile(profileId: profileId), hasLength(3));
    expect(await tasks.listUncompleted(), isEmpty);
  });

  test("a change to the tasks adopts once, and the adoption's own change makes one empty pass", () async {
    var changes = 0;
    final counting = taskService.changes.listen((_) => changes++);
    addTearDown(counting.cancel);
    final subscription = service.adoptOnChanges();
    addTearDown(subscription.cancel);
    await addTask(
      name: "New",
      approvalMode: TaskApprovalMode.approveAll,
      createdAt: setUpAt.add(const Duration(minutes: 1)),
    );

    // Any change, as a v1.16 app's create makes.
    await taskService.announceRemoved(targetSessionIds: const {});
    await pumpEventQueue();

    expect(changes, 2, reason: "the trigger, then the adoption's own; the empty pass announces nothing");
    expect(await tasks.listUncompleted(), isEmpty);
    expect(await duties.ofProfile(profileId: profileId), hasLength(1));
    expect(notices.sent, hasLength(1), reason: "Sesori is asked once to give the new duty an owner");
  });
}

class _UnusedSessions() implements SessionRepository {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

/// A computer still on the 1.x app: Sesori is not set up.
class _NoProfiles() implements SesoriProfileRepository {
  @override
  bool get hasProfiles => false;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

/// Fails the second duty it is asked to make.
class _FailingSecondCreate({required super.dao}) extends DutyRepository {
  var _creates = 0;

  @override
  Future<SesoriDuty> create({
    required String profileId,
    required String? ownerAgentId,
    required String name,
    required String? category,
    required List<String> projects,
    required DutyCadence cadence,
    required WorkTemplate template,
    required bool enabled,
    required DateTime? nextDueAt,
    required bool needsReassignment,
    required String? secretId,
    required DateTime now,
  }) {
    if (++_creates == 2) throw StateError("disk full");
    return super.create(
      profileId: profileId,
      ownerAgentId: ownerAgentId,
      name: name,
      category: category,
      projects: projects,
      cadence: cadence,
      template: template,
      enabled: enabled,
      nextDueAt: nextDueAt,
      needsReassignment: needsReassignment,
      secretId: secretId,
      now: now,
    );
  }
}
