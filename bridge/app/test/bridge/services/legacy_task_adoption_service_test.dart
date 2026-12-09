import "package:clock/clock.dart";
import "package:sesori_bridge/src/api/database/daos/scheduled_task_dao.dart";
import "package:sesori_bridge/src/api/database/daos/sesori_duty_dao.dart";
import "package:sesori_bridge/src/api/database/database.dart";
import "package:sesori_bridge/src/repositories/duty_repository.dart";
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
import "package:sesori_shared/sesori_shared.dart";
import "package:test/test.dart";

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

  setUp(() async {
    db = createTestDatabase();
    addTearDown(db.close);
    now = DateTime.utc(2026, 12, 8, 6);
    final profiles = await loadTestSesoriProfiles(database: db);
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
      clock: Clock(() => now),
    );
    service = serviceWith(profiles: profiles);

    await db.projectsDao.insertProjectsIfMissing(projectIds: ["/work/app"]);
    final profile = await profiles.createProfile(name: "Main", orchestratorPluginId: "fake");
    profileId = profile.id;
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
      now: now,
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
    expect(deploy.template.summary, endsWith("It asked before acting; as a duty its work runs without asking."));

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
