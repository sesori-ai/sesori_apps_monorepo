import "dart:async";
import "dart:convert";
import "dart:io";

import "package:clock/clock.dart";
import "package:path/path.dart" as p;
import "package:sesori_bridge/src/api/database/daos/sesori_duty_dao.dart";
import "package:sesori_bridge/src/api/database/daos/sesori_question_page_dao.dart";
import "package:sesori_bridge/src/api/database/daos/sesori_todo_dao.dart";
import "package:sesori_bridge/src/api/database/daos/sesori_tool_record_dao.dart";
import "package:sesori_bridge/src/api/database/database.dart";
import "package:sesori_bridge/src/api/filesystem_api.dart";
import "package:sesori_bridge/src/repositories/duty_repository.dart";
import "package:sesori_bridge/src/repositories/learning_repository.dart";
import "package:sesori_bridge/src/repositories/models/sesori_agent.dart";
import "package:sesori_bridge/src/repositories/models/sesori_duty.dart";
import "package:sesori_bridge/src/repositories/models/session_notice.dart";
import "package:sesori_bridge/src/repositories/models/stored_session.dart";
import "package:sesori_bridge/src/repositories/models/work_item.dart";
import "package:sesori_bridge/src/repositories/project_catalog_identity_calculator.dart";
import "package:sesori_bridge/src/repositories/question_page_repository.dart";
import "package:sesori_bridge/src/repositories/sesori_agent_repository.dart";
import "package:sesori_bridge/src/repositories/sesori_message_repository.dart";
import "package:sesori_bridge/src/repositories/session_repository.dart";
import "package:sesori_bridge/src/repositories/todo_repository.dart";
import "package:sesori_bridge/src/repositories/trackers/sesori_message_hold_tracker.dart";
import "package:sesori_bridge/src/repositories/work_list_repository.dart";
import "package:sesori_bridge/src/routing/get_calendar_handler.dart";
import "package:sesori_bridge/src/routing/sesori_mcp/groups/duties/duty_tool_group.dart";
import "package:sesori_bridge/src/services/duty_service.dart";
import "package:sesori_bridge/src/services/learning_service.dart";
import "package:sesori_bridge/src/services/scheduled_task_occurrence_calculator.dart";
import "package:sesori_bridge/src/services/secret_run_service.dart";
import "package:sesori_bridge/src/services/sesori_message_service.dart";
import "package:sesori_bridge/src/services/session_notice_service.dart";
import "package:sesori_bridge/src/services/work_list_service.dart";
import "package:sesori_bridge_foundation/sesori_bridge_foundation.dart" show parseSesoriToolDetail;
import "package:sesori_shared/sesori_shared.dart";
import "package:sesori_tool_interface/sesori_tool_interface.dart";
import "package:test/test.dart";
import "package:timezone/data/latest_all.dart" as tz_data;

import "../../helpers/check_in_test_support.dart";
import "../../helpers/fake_pull_request_watch_service.dart";
import "../../helpers/fakes/wake_up_command_fakes.dart";
import "../../helpers/scripted_session_notices.dart";
import "../../helpers/secret_test_support.dart";
import "../../helpers/sesori_roster_test_support.dart";
import "../../helpers/test_database.dart";
import "../routing/routing_test_helpers.dart";

const SesoriToolCaller _sesori = SesoriToolCaller(sessionId: "orchestrator-a");
const SesoriToolCaller _seoCaller = SesoriToolCaller(sessionId: "seo");

/// Every day at 09:00 in Bucharest, which is 07:00 UTC in December.
const TaskSchedule _daily = TaskSchedule.daily(time: TaskTimeOfDay(hour: 9, minute: 0));
const String _zone = "Europe/Bucharest";

const WorkTemplate _audit = WorkTemplate(
  name: "Audit pricing",
  summary: "Every plan's price matches the site",
  details: null,
  subtasks: ["Pro plan", "Team plan"],
  command: null,
);

/// The SEO agent's project.
const String _site = "/projects/site";

const DutyEdit _noEdit = DutyEdit(
  name: null,
  category: null,
  projects: null,
  owner: null,
  cadence: null,
  itemName: null,
  itemSummary: null,
  itemDetails: null,
  itemSubtasks: null,
  enabled: null,
  secret: null,
  command: null,
);

void main() {
  setUpAll(tz_data.initializeTimeZones);

  late AppDatabase db;
  late DateTime now;
  late SesoriAgentRepository agents;
  late WorkListRepository work;
  late _PausingDuties duties;
  late ScriptedSessionNotices notices;
  late RecordingScheduledCommands commands;
  late FakeCheckIns checkIns;
  late FakeAutoApproval autoApproval;

  /// The bridge computer's zone as the service reads it; null when unknown.
  late String? localZone;

  /// A fresh service over the same database, as after a restart.
  late DutyService Function() newService;
  late WorkListService Function() newWorkList;
  late WorkListService workList;
  late SesoriMessageService messages;
  late LearningService learning;
  late DutyService service;
  late SesoriAgent orchestrator;
  late SesoriAgent seo;
  late SesoriAgent billing;

  Future<void> addSession({required String sessionId}) => insertTestSession(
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

  Future<SesoriDuty> createDaily({required DutyOwner owner}) => service.createDuty(
    caller: _sesori,
    name: "Daily audit",
    category: null,
    projects: null,
    owner: owner,
    cadence: const DutyCadenceRequestFixed(
      cadence: DutyCadence.scheduled(schedule: _daily, timeZone: _zone),
    ),
    template: _audit,
    secretId: null,
    command: null,
  );

  Future<void> runDueAt({required DateTime at}) async {
    now = at;
    await service.runDue();
    // Notices start after the pass, unawaited.
    await pumpEventQueue();
  }

  Future<DutyRefusal> refusal(Future<Object?> Function() call) async {
    try {
      await call();
    } on DutyRefusedException catch (error) {
      return error.reason;
    }
    fail("The call was not refused");
  }

  setUp(() async {
    db = createTestDatabase();
    addTearDown(db.close);
    now = DateTime.utc(2026, 12, 8, 6);
    final testClock = Clock(() => now);
    final profiles = await loadTestSesoriProfiles(database: db);
    agents = await loadTestSesoriAgents(database: db);
    work = WorkListRepository(dao: SesoriToolRecordDao(database: db));
    duties = _PausingDuties(dao: SesoriDutyDao(database: db));
    notices = ScriptedSessionNotices();
    commands = RecordingScheduledCommands();
    checkIns = FakeCheckIns();
    newWorkList = () => WorkListService(
      agents: agents,
      work: work,
      pages: QuestionPageRepository(
        dao: SesoriQuestionPageDao(database: db),
        clock: testClock,
      ),
      todos: TodoRepository(
        dao: SesoriTodoDao(database: db),
        clock: testClock,
      ),
      pullRequests: FakePullRequestWatchService(),
      notices: notices,
      clock: testClock,
    );
    workList = newWorkList();
    messages = SesoriMessageService(
      agents: agents,
      messages: SesoriMessageRepository(
        dao: SesoriToolRecordDao(database: db),
        clock: testClock,
      ),
      notices: notices,
      work: workList,
      holds: SesoriMessageHoldTracker(),
    );
    final learningRoot = Directory.systemTemp.createTempSync("duty_service_test_");
    addTearDown(() => learningRoot.deleteSync(recursive: true));
    learning = LearningService(
      agents: agents,
      learning: LearningRepository(
        files: const FilesystemApi(),
        directoryOf: ({required profileId}) => p.join(learningRoot.path, profileId),
      ),
      notices: notices,
      clock: testClock,
    );
    autoApproval = FakeAutoApproval();
    localZone = _zone;
    final secrets = await loadTestSecretService(database: db);
    newService = () => DutyService(
      agents: agents,
      sessions: const _Sessions(
        directories: {
          "orchestrator-a": "/scratch/orchestrator-a",
          "orchestrator-b": "/scratch/orchestrator-b",
          "seo": _site,
          "billing": "/projects/billing",
        },
      ),
      projectIdentity: ProjectCatalogIdentityCalculator(
        scratchRoot: "/scratch",
        scratchRootRealPath: "/scratch",
        pathContext: p.context,
      ),
      duties: duties,
      workList: workList,
      notices: notices,
      learning: learning,
      autoApproval: autoApproval,
      calculator: const ScheduledTaskOccurrenceCalculator(),
      commands: commands,
      checkIns: checkIns,
      secrets: secrets,
      // No duty here has a secret, so none waits on an approval.
      secretRuns: _NoSecretRuns(),
      localTimeZone: () => localZone,
      clock: testClock,
    );
    service = newService();

    for (final (name, sessionId, agentName, agentSessionId) in [
      ("A", "orchestrator-a", "SEO", "seo"),
      ("B", "orchestrator-b", "Billing", "billing"),
    ]) {
      final profile = await profiles.createProfile(
        name: name,
        orchestratorPluginId: "fake",
        orchestratorAccountId: null,
      );
      await addSession(sessionId: sessionId);
      final member = await agents.addAgent(
        profileId: profile.id,
        role: SesoriAgentRole.orchestrator,
        name: "Sesori",
        label: null,
        sessionId: sessionId,
        pluginId: "fake",
      );
      await addSession(sessionId: agentSessionId);
      final agent = await agents.addAgent(
        profileId: profile.id,
        role: SesoriAgentRole.agent,
        name: agentName,
        label: null,
        sessionId: agentSessionId,
        pluginId: "fake",
      );
      // Told who it is already, so it hears its work-list changes.
      await agents.markOpeningNoticeSent(agentId: agent.id, sessionId: agent.sessionId);
      if (name == "A") {
        orchestrator = member;
        seo = agent;
      } else {
        billing = agent;
      }
    }
  });

  test(
    "the orchestrator creates, lists, edits and deletes duties; an agent lists, edits and deletes only its own",
    () async {
      final seoDuty = await createDaily(owner: DutyOwnerAgent(agentId: seo.id));
      // A later creation time, so the list order is the creation order.
      now = now.add(const Duration(milliseconds: 1));
      final ownDuty = await service.createDuty(
        caller: _sesori,
        name: "  Weekly review ",
        category: "ops",
        projects: null,
        owner: const DutyOwnerSesori(),
        cadence: const DutyCadenceRequestFixed(
          cadence: DutyCadence.scheduled(
            schedule: TaskSchedule.weekly(days: {TaskWeekday.monday}, time: TaskTimeOfDay(hour: 8, minute: 30)),
            timeZone: _zone,
          ),
        ),
        template: const WorkTemplate(
          name: "Review the week",
          summary: null,
          details: null,
          subtasks: [],
          command: null,
        ),
        secretId: null,
        command: null,
      );
      expect(seoDuty.ownerAgentId, seo.id);
      expect(seoDuty.nextDueAt, DateTime.utc(2026, 12, 8, 7));
      expect(ownDuty.name, "Weekly review");
      expect(ownDuty.ownerAgentId, isNull);
      expect(ownDuty.nextDueAt, DateTime.utc(2026, 12, 14, 6, 30));

      expect([for (final duty in await service.listDuties(caller: _sesori)) duty.id], [seoDuty.id, ownDuty.id]);
      expect([for (final duty in await service.listDuties(caller: _seoCaller)) duty.id], [seoDuty.id]);
      expect(await service.listDuties(caller: const SesoriToolCaller(sessionId: "billing")), isEmpty);

      final renamed = await service.updateDuty(
        caller: _seoCaller,
        dutyId: seoDuty.id,
        edit: const DutyEdit(
          name: "Morning audit",
          category: null,
          projects: null,
          owner: null,
          cadence: null,
          itemName: null,
          itemSummary: null,
          itemDetails: "Check the EU prices too",
          itemSubtasks: null,
          enabled: null,
          secret: null,
          command: null,
        ),
      );
      expect(renamed.name, "Morning audit");
      expect(renamed.template.details, "Check the EU prices too");
      expect(renamed.template.subtasks, _audit.subtasks);
      expect(renamed.nextDueAt, seoDuty.nextDueAt, reason: "an edit that keeps the schedule keeps the next time");
      expect((await duties.get(dutyId: seoDuty.id))?.name, "Morning audit");

      expect(
        await refusal(() => service.updateDuty(caller: _seoCaller, dutyId: ownDuty.id, edit: _noEdit)),
        DutyRefusal.unknownDuty,
      );
      expect(
        await refusal(
          () => service.updateDuty(
            caller: _seoCaller,
            dutyId: seoDuty.id,
            edit: const DutyEdit(
              name: null,
              category: null,
              projects: null,
              owner: DutyOwnerSesori(),
              cadence: null,
              itemName: null,
              itemSummary: null,
              itemDetails: null,
              itemSubtasks: null,
              enabled: null,
              secret: null,
              command: null,
            ),
          ),
        ),
        DutyRefusal.orchestratorOnly,
      );
      expect(await refusal(() => createDaily(owner: DutyOwnerAgent(agentId: billing.id))), DutyRefusal.unknownAgent);
      expect(
        await refusal(
          () => service.createDuty(
            caller: _seoCaller,
            name: "Mine",
            category: null,
            projects: null,
            owner: const DutyOwnerSesori(),
            cadence: const DutyCadenceRequestFixed(
              cadence: DutyCadence.scheduled(schedule: _daily, timeZone: _zone),
            ),
            template: _audit,
            secretId: null,
            command: null,
          ),
        ),
        DutyRefusal.orchestratorOnly,
      );
      expect(
        await refusal(() => service.deleteDuty(caller: _seoCaller, dutyId: ownDuty.id)),
        DutyRefusal.unknownDuty,
        reason: "an agent deletes only the duties it owns",
      );
      expect(
        await refusal(() => service.listDuties(caller: const SesoriToolCaller(sessionId: "plain"))),
        DutyRefusal.notSesori,
      );
      expect(
        await refusal(
          () => service.updateDuty(
            caller: const SesoriToolCaller(sessionId: "orchestrator-b"),
            dutyId: seoDuty.id,
            edit: _noEdit,
          ),
        ),
        DutyRefusal.unknownDuty,
      );

      expect((await service.deleteDuty(caller: _seoCaller, dutyId: seoDuty.id)).id, seoDuty.id);
      expect([for (final duty in await service.listDuties(caller: _sesori)) duty.id], [ownDuty.id]);
      expect((await service.deleteDuty(caller: _sesori, dutyId: ownDuty.id)).id, ownDuty.id);
      expect(await service.listDuties(caller: _sesori), isEmpty);
    },
  );

  test("a duty with no owner given goes to its creator, and an agent may give one only to itself", () async {
    Future<SesoriDuty> create({required SesoriToolCaller caller, required DutyOwner? owner}) => service.createDuty(
      caller: caller,
      name: "Check the deploy",
      category: null,
      projects: null,
      owner: owner,
      cadence: const DutyCadenceRequestFixed(
        cadence: DutyCadence.scheduled(schedule: _daily, timeZone: _zone),
      ),
      template: _audit,
      secretId: null,
      command: null,
    );

    final agentOwn = await create(caller: _seoCaller, owner: null);
    expect(agentOwn.ownerAgentId, seo.id);
    expect(agentOwn.profileId, seo.profileId);
    expect(agentOwn.projects, [_site], reason: "an agent's duty targets its project");
    expect(
      (await create(
        caller: _seoCaller,
        owner: DutyOwnerAgent(agentId: seo.id),
      )).ownerAgentId,
      seo.id,
    );
    expect((await create(caller: _sesori, owner: null)).ownerAgentId, isNull);

    expect(
      await refusal(() => create(caller: _seoCaller, owner: const DutyOwnerSesori())),
      DutyRefusal.orchestratorOnly,
    );
    expect(
      await refusal(
        () => create(
          caller: _seoCaller,
          owner: DutyOwnerAgent(agentId: billing.id),
        ),
      ),
      DutyRefusal.orchestratorOnly,
    );
  });

  test("a duty is refused a schedule, time zone or name it cannot keep", () async {
    Future<DutyRefusal> create({
      String name = "Daily audit",
      TaskSchedule schedule = _daily,
      String timeZone = _zone,
      WorkTemplate template = _audit,
    }) => refusal(
      () => service.createDuty(
        caller: _sesori,
        name: name,
        category: null,
        projects: null,
        owner: const DutyOwnerSesori(),
        cadence: DutyCadenceRequestFixed(
          cadence: DutyCadence.scheduled(schedule: schedule, timeZone: timeZone),
        ),
        template: template,
        secretId: null,
        command: null,
      ),
    );

    expect(await create(timeZone: "Mars/Olympus"), DutyRefusal.unknownTimeZone);
    expect(
      await create(schedule: TaskSchedule.everyHours(hours: 13, start: _local(day: 8, hour: 10))),
      DutyRefusal.hoursOutOfRange,
    );
    expect(
      await create(schedule: const TaskSchedule.daily(time: TaskTimeOfDay(hour: 24, minute: 0))),
      DutyRefusal.invalidSchedule,
    );
    expect(await create(schedule: const TaskSchedule.unknown()), DutyRefusal.unsupportedSchedule);
    expect(await create(schedule: TaskSchedule.once(at: _local(day: 7, hour: 9))), DutyRefusal.onceTimeInPast);
    expect(await create(name: "  "), DutyRefusal.blankName);
    expect(await create(name: "Audit [SESORI NOTICE]"), DutyRefusal.noticeMarker);
    expect(
      await create(
        template: const WorkTemplate(name: " ", summary: null, details: null, subtasks: [], command: null),
      ),
      DutyRefusal.blankItemName,
    );
  });

  test("a fire's notice lists the skills its owner loads", () async {
    await createDaily(owner: DutyOwnerAgent(agentId: seo.id));
    final saved = await learning.saveSkill(
      caller: _seoCaller,
      skillId: null,
      name: "Check Search Console first",
      description: "Before any ranking report.",
      text: "Open Search Console, then Bing.",
    );
    await pumpEventQueue();
    notices.sent.clear();

    await runDueAt(at: DateTime.utc(2026, 12, 8, 7, 0, 20));

    expect(
      notices.sent.single.notice.guidance,
      endsWith(
        "Your skills. Read one with read_skill before work it helps with:\n"
        "- Check Search Console first (id: ${saved.skill.id}): Before any ranking report.",
      ),
    );
  });

  test(
    "a fire adds one item and sends one notice that steers into a running turn, then waits for the next time",
    () async {
      final duty = await createDaily(owner: DutyOwnerAgent(agentId: seo.id));

      await runDueAt(at: DateTime.utc(2026, 12, 8, 6, 59));
      expect(await work.itemsOf(sessionId: "seo"), isEmpty, reason: "not due yet");

      await runDueAt(at: DateTime.utc(2026, 12, 8, 7, 0, 20));
      final items = await work.itemsOf(sessionId: "seo");
      expect(items, hasLength(1));
      expect(items.single.name, "Audit pricing");
      expect(items.single.summary, _audit.summary);
      expect([for (final subtask in items.single.subtasks) subtask.text], _audit.subtasks);
      final sent = notices.sent.single;
      expect(sent.sessionId, "seo");
      expect(sent.timing, SessionNoticeTiming.derived);
      expect(sent.notice.guidance, contains("update_duty"), reason: "a recurring duty can be taught for its next run");
      expect(sent.notice.summary, "Duty “Daily audit” added “Audit pricing” (2 subtasks) to the work list.");
      expect(sent.notice.guidance, contains("(id: ${items.single.id})"));
      expect(sent.notice.guidance, isNot(contains("skills")), reason: "the owner has no skills");
      expect(
        sent.notice.detail,
        const SesoriNotice.dutyFired(dutyName: "Daily audit", itemName: "Audit pricing", subtaskCount: 2),
      );
      expect(
        sent.notice,
        isA<DutySessionNotice>().having((notice) => notice.itemId, "itemId", items.single.id),
      );
      expect((await duties.get(dutyId: duty.id))?.nextDueAt, DateTime.utc(2026, 12, 9, 7));

      await runDueAt(at: DateTime.utc(2026, 12, 8, 7, 1));
      expect(await work.itemsOf(sessionId: "seo"), hasLength(1), reason: "a fire happens once per time");

      // Three days off: one fire, then the next time after now.
      await runDueAt(at: DateTime.utc(2026, 12, 12, 8));
      expect(await work.itemsOf(sessionId: "seo"), hasLength(2));
      expect(notices.sent, hasLength(2));
      expect((await duties.get(dutyId: duty.id))?.nextDueAt, DateTime.utc(2026, 12, 13, 7));
    },
  );

  test("a duty with a command claims its time, runs it once and appends its result to the item", () async {
    final duty = await duties.create(
      profileId: orchestrator.profileId,
      ownerAgentId: null,
      name: "Triage CI",
      category: null,
      projects: const [],
      cadence: const DutyCadence.scheduled(schedule: _daily, timeZone: _zone),
      template: const WorkTemplate(
        name: "Triage CI",
        summary: null,
        details: "Triage the failures below.",
        subtasks: [],
        command: WorkCommand(command: "gh run list", workingDirectory: "/work/app"),
      ),
      enabled: true,
      nextDueAt: DateTime.utc(2026, 12, 8, 7),
      needsReassignment: true,
      now: now,
      secretId: null,
    );
    final commandEnds = Completer<void>();
    commands.beforeResult = () => commandEnds.future;
    commands.result = "exit 0\n2 failed runs";

    await runDueAt(at: DateTime.utc(2026, 12, 8, 7, 0, 20));
    await runDueAt(at: DateTime.utc(2026, 12, 8, 7, 0, 50));
    expect(commands.runs, [(outputKey: "duty-${duty.id}", command: "gh run list", workingDirectory: "/work/app")]);
    expect(await work.itemsOf(sessionId: "orchestrator-a"), isEmpty, reason: "the item waits for the command");
    expect(
      (await duties.get(dutyId: duty.id))?.nextDueAt,
      DateTime.utc(2026, 12, 9, 7),
      reason: "claimed before the command ran",
    );

    commandEnds.complete();
    await pumpEventQueue();

    final item = (await work.itemsOf(sessionId: "orchestrator-a")).single;
    expect(
      item.details,
      "Triage the failures below.\n\n"
      "Before this item was added, Sesori ran the duty's command in /work/app:\n"
      "  gh run list\n\n"
      "Its result:\n"
      "  exit 0\n"
      "  2 failed runs",
    );
    expect(notices.sent.single.sessionId, "orchestrator-a");
    expect((await duties.get(dutyId: duty.id))?.nextDueAt, DateTime.utc(2026, 12, 9, 7));
  });

  test("an adopted duty whose command a shutdown stops loses that time and never runs it again", () async {
    final duty = await duties.create(
      profileId: orchestrator.profileId,
      ownerAgentId: null,
      name: "Triage CI",
      category: null,
      projects: const [],
      cadence: const DutyCadence.scheduled(schedule: _daily, timeZone: _zone),
      template: const WorkTemplate(
        name: "Triage CI",
        summary: null,
        details: null,
        subtasks: [],
        command: WorkCommand(command: "gh run list", workingDirectory: "/work/app"),
      ),
      enabled: true,
      nextDueAt: DateTime.utc(2026, 12, 8, 7),
      needsReassignment: false,
      now: now,
      secretId: null,
    );
    final commandEnds = Completer<void>();
    commands.beforeResult = () => commandEnds.future;
    await runDueAt(at: DateTime.utc(2026, 12, 8, 7, 0, 20));

    final disposed = service.dispose();
    commandEnds.complete();
    await disposed;

    expect(await work.itemsOf(sessionId: "orchestrator-a"), isEmpty);
    expect(notices.sent, isEmpty);
    expect((await duties.get(dutyId: duty.id))?.nextDueAt, DateTime.utc(2026, 12, 9, 7));

    // The bridge starts again the same minute.
    commands.beforeResult = null;
    service = newService();
    await runDueAt(at: DateTime.utc(2026, 12, 8, 7, 1));
    expect(commands.runs, hasLength(1), reason: "the command ran once for that time");
    expect(await work.itemsOf(sessionId: "orchestrator-a"), isEmpty);
  });

  test("a command duty a restart interrupts runs its command at most once, one-off or recurring", () async {
    autoApproval.yoloSessionIds.add("seo");
    Future<SesoriDuty> create({required String name, required TaskSchedule schedule}) => service.createDuty(
      caller: _seoCaller,
      name: name,
      category: null,
      projects: null,
      owner: null,
      cadence: DutyCadenceRequestFixed(
        cadence: DutyCadence.scheduled(schedule: schedule, timeZone: _zone),
      ),
      template: WorkTemplate(name: name, summary: null, details: null, subtasks: const [], command: null),
      secretId: null,
      command: "./deploy.sh",
    );
    final once = await create(
      name: "Deploy once",
      schedule: TaskSchedule.once(at: _local(day: 8, hour: 9)),
    );
    final daily = await create(name: "Deploy daily", schedule: _daily);
    expect(once.template.command, const WorkCommand(command: "./deploy.sh", workingDirectory: _site));

    final effects = <String>[];
    final stop = Completer<void>();
    commands.beforeResult = () {
      // The command did its work before the bridge stopped.
      effects.add("deployed");
      return stop.future;
    };
    await runDueAt(at: DateTime.utc(2026, 12, 8, 7, 0, 20));
    expect(effects, hasLength(2));
    expect(await duties.get(dutyId: once.id), isNull, reason: "a one-off is claimed by its delete");
    expect((await duties.get(dutyId: daily.id))?.nextDueAt, DateTime.utc(2026, 12, 9, 7));

    final disposed = service.dispose();
    stop.complete();
    await disposed;

    commands.beforeResult = null;
    service = newService();
    await runDueAt(at: DateTime.utc(2026, 12, 8, 7, 1));
    expect(commands.runs, hasLength(2), reason: "neither command runs again for that time");
    expect(effects, hasLength(2));
    expect(await work.itemsOf(sessionId: "seo"), isEmpty, reason: "the interrupted times are lost, not replayed");

    await runDueAt(at: DateTime.utc(2026, 12, 9, 7, 0, 20));
    expect(commands.runs, hasLength(3), reason: "the recurring one runs at its next time");
    expect([for (final item in await work.itemsOf(sessionId: "seo")) item.name], ["Deploy daily"]);
  });

  test("a relative one-off fires the given minutes from now, rounded up to a whole minute, shown in a zone", () async {
    now = DateTime.utc(2026, 12, 8, 6, 0, 20);
    Future<SesoriDuty> createIn({required int minutes, required String? timeZone}) => service.createDuty(
      caller: _seoCaller,
      name: "Check the deploy",
      category: null,
      projects: null,
      owner: null,
      cadence: DutyCadenceRequestRelative(minutes: minutes, timeZone: timeZone),
      template: _audit,
      secretId: null,
      command: null,
    );

    final inZone = await createIn(minutes: 30, timeZone: null);
    expect(inZone.nextDueAt, DateTime.utc(2026, 12, 8, 6, 31));
    expect(
      inZone.cadence,
      const DutyCadence.scheduled(
        schedule: TaskSchedule.once(
          at: TaskLocalDateTime(year: 2026, month: 12, day: 8, hour: 8, minute: 31),
        ),
        timeZone: _zone,
      ),
      reason: "this computer's zone by default",
    );

    localZone = null;
    final inUtc = await createIn(minutes: 1, timeZone: null);
    expect(inUtc.nextDueAt, DateTime.utc(2026, 12, 8, 6, 2));
    expect((inUtc.cadence as DutyCadenceScheduled).timeZone, "UTC", reason: "UTC when this computer's is unknown");

    expect(await refusal(() => createIn(minutes: 0, timeZone: null)), DutyRefusal.minutesOutOfRange);
    expect(await refusal(() => createIn(minutes: 10081, timeZone: null)), DutyRefusal.minutesOutOfRange);
    expect(await refusal(() => createIn(minutes: 5, timeZone: "Mars/Olympus")), DutyRefusal.unknownTimeZone);
    expect((await createIn(minutes: 10080, timeZone: null)).nextDueAt, DateTime.utc(2026, 12, 15, 6, 1));

    await runDueAt(at: DateTime.utc(2026, 12, 8, 6, 31));
    expect([for (final item in await work.itemsOf(sessionId: "seo")) item.name], ["Audit pricing", "Audit pricing"]);
    expect(await duties.get(dutyId: inZone.id), isNull);
    expect(await duties.get(dutyId: inUtc.id), isNull);
  });

  test("a relative one-off in the repeated hour of a fall-back keeps its exact time", () async {
    // 05:50 UTC is 01:50 EDT; 30 minutes on is 06:20 UTC, the second 01:20 (EST).
    now = DateTime.utc(2026, 11, 1, 5, 50);
    final duty = await service.createDuty(
      caller: _seoCaller,
      name: "Check the deploy",
      category: null,
      projects: null,
      owner: null,
      cadence: const DutyCadenceRequestRelative(minutes: 30, timeZone: "America/New_York"),
      template: _audit,
      secretId: null,
      command: null,
    );
    expect(duty.nextDueAt, DateTime.utc(2026, 11, 1, 6, 20));
    expect(
      duty.cadence,
      const DutyCadence.scheduled(
        schedule: TaskSchedule.once(at: TaskLocalDateTime(year: 2026, month: 11, day: 1, hour: 1, minute: 20)),
        timeZone: "America/New_York",
      ),
    );
  });

  test("update_duty moves a duty to a relative one-off, script duties included", () async {
    autoApproval.yoloSessionIds.add("orchestrator-a");
    final script = await service.createDuty(
      caller: _sesori,
      name: "Price watch",
      category: null,
      projects: null,
      owner: null,
      cadence: const DutyCadenceRequestFixed(cadence: DutyCadence.script(script: "./watch.sh", everyMinutes: 5)),
      template: _audit,
      secretId: null,
      command: null,
    );
    now = DateTime.utc(2026, 12, 8, 6, 0, 20);
    final moved = await service.updateDuty(
      caller: _sesori,
      dutyId: script.id,
      edit: const DutyEdit(
        name: null,
        category: null,
        projects: null,
        owner: null,
        cadence: DutyCadenceEditRelative(minutes: 90, timeZone: "America/New_York"),
        itemName: null,
        itemSummary: null,
        itemDetails: null,
        itemSubtasks: null,
        enabled: null,
        secret: null,
        command: null,
      ),
    );
    expect(moved.nextDueAt, DateTime.utc(2026, 12, 8, 7, 31));
    expect(
      moved.cadence,
      const DutyCadence.scheduled(
        schedule: TaskSchedule.once(at: TaskLocalDateTime(year: 2026, month: 12, day: 8, hour: 2, minute: 31)),
        timeZone: "America/New_York",
      ),
    );
  });

  test("a scheduled duty keeps a command in its owner's folder; a script duty cannot have one", () async {
    autoApproval.yoloSessionIds.addAll({"orchestrator-a", "seo"});
    DutyEdit edit({
      DutyOwner? owner,
      DutyCadenceEdit? cadence,
      DutyCommandEdit? command,
    }) => DutyEdit(
      name: null,
      category: null,
      projects: null,
      owner: owner,
      cadence: cadence,
      itemName: null,
      itemSummary: null,
      itemDetails: null,
      itemSubtasks: null,
      enabled: null,
      secret: null,
      command: command,
    );

    final duty = await service.createDuty(
      caller: _sesori,
      name: "Triage CI",
      category: null,
      projects: null,
      owner: null,
      cadence: const DutyCadenceRequestFixed(
        cadence: DutyCadence.scheduled(schedule: _daily, timeZone: _zone),
      ),
      template: _audit,
      secretId: null,
      command: "  gh run list  ",
    );
    expect(
      duty.template.command,
      const WorkCommand(command: "gh run list", workingDirectory: "/scratch/orchestrator-a"),
      reason: "Sesori's folder",
    );

    final handed = await service.updateDuty(
      caller: _sesori,
      dutyId: duty.id,
      edit: edit(owner: DutyOwnerAgent(agentId: seo.id)),
    );
    expect(handed.template.command?.workingDirectory, _site, reason: "a new owner's folder");

    final changed = await service.updateDuty(
      caller: _seoCaller,
      dutyId: duty.id,
      edit: edit(command: const DutyCommandSet(command: "gh pr list")),
    );
    expect(changed.template.command, const WorkCommand(command: "gh pr list", workingDirectory: _site));

    final cleared = await service.updateDuty(
      caller: _seoCaller,
      dutyId: duty.id,
      edit: edit(command: const DutyCommandCleared()),
    );
    expect(cleared.template.command, isNull);

    await service.updateDuty(
      caller: _seoCaller,
      dutyId: duty.id,
      edit: edit(command: const DutyCommandSet(command: "gh pr list")),
    );
    final toScript = await service.updateDuty(
      caller: _seoCaller,
      dutyId: duty.id,
      edit: edit(cadence: const DutyCadenceEditScript(script: "./watch.sh", everyMinutes: 5)),
    );
    expect(toScript.template.command, isNull, reason: "a script duty drops its command");

    expect(
      await refusal(
        () => service.updateDuty(
          caller: _seoCaller,
          dutyId: duty.id,
          edit: edit(command: const DutyCommandSet(command: "gh pr list")),
        ),
      ),
      DutyRefusal.commandNeedsSchedule,
    );
    expect(
      await refusal(
        () => service.createDuty(
          caller: _sesori,
          name: "Watch",
          category: null,
          projects: null,
          owner: null,
          cadence: const DutyCadenceRequestFixed(cadence: DutyCadence.script(script: "./watch.sh", everyMinutes: 5)),
          template: _audit,
          secretId: null,
          command: "gh run list",
        ),
      ),
      DutyRefusal.commandNeedsSchedule,
    );
    expect(
      await refusal(
        () => service.updateDuty(
          caller: _seoCaller,
          dutyId: duty.id,
          edit: edit(command: DutyCommandSet(command: "x" * (DutyService.maxScriptLength + 1))),
        ),
      ),
      DutyRefusal.commandTooLong,
    );

    autoApproval.yoloSessionIds.remove("orchestrator-a");
    expect(
      await refusal(
        () => service.createDuty(
          caller: _sesori,
          name: "Triage",
          category: null,
          projects: null,
          owner: null,
          cadence: const DutyCadenceRequestFixed(
            cadence: DutyCadence.scheduled(schedule: _daily, timeZone: _zone),
          ),
          template: _audit,
          secretId: null,
          command: "gh run list",
        ),
      ),
      DutyRefusal.scriptNeedsApproveEverything,
    );
  });

  test("a one-off duty fires once and is then gone, and a disabled duty fires not at all", () async {
    final once = await service.createDuty(
      caller: _sesori,
      name: "Renew the domain",
      category: null,
      projects: null,
      owner: const DutyOwnerSesori(),
      cadence: DutyCadenceRequestFixed(
        cadence: DutyCadence.scheduled(
          schedule: TaskSchedule.once(at: _local(day: 8, hour: 10)),
          timeZone: _zone,
        ),
      ),
      template: const WorkTemplate(name: "Renew sesori.ai", summary: null, details: null, subtasks: [], command: null),
      secretId: null,
      command: null,
    );
    final daily = await createDaily(owner: const DutyOwnerSesori());
    final disabled = await service.updateDuty(
      caller: _sesori,
      dutyId: daily.id,
      edit: const DutyEdit(
        name: null,
        category: null,
        projects: null,
        owner: null,
        cadence: null,
        itemName: null,
        itemSummary: null,
        itemDetails: null,
        itemSubtasks: null,
        enabled: false,
        secret: null,
        command: null,
      ),
    );
    expect(disabled.nextDueAt, isNull);

    await runDueAt(at: DateTime.utc(2026, 12, 9, 12));
    expect([for (final item in await work.itemsOf(sessionId: "orchestrator-a")) item.name], ["Renew sesori.ai"]);
    expect(await duties.get(dutyId: once.id), isNull, reason: "a fired one-off deletes itself; its item stays");
    expect(notices.sent.single.notice.guidance, isNot(contains("update_duty")), reason: "it has no next run");

    await runDueAt(at: DateTime.utc(2026, 12, 10, 12));
    expect(await work.itemsOf(sessionId: "orchestrator-a"), hasLength(1));

    final enabled = await service.updateDuty(
      caller: _sesori,
      dutyId: daily.id,
      edit: const DutyEdit(
        name: null,
        category: null,
        projects: null,
        owner: null,
        cadence: null,
        itemName: null,
        itemSummary: null,
        itemDetails: null,
        itemSubtasks: null,
        enabled: true,
        secret: null,
        command: null,
      ),
    );
    expect(enabled.nextDueAt, DateTime.utc(2026, 12, 11, 7), reason: "enabling starts over from now");
  });

  test("an agent's delete is refused when Sesori takes the duty over while it is checked", () async {
    final duty = await createDaily(owner: DutyOwnerAgent(agentId: seo.id));
    final paused = Completer<void>();
    final resume = Completer<void>();
    duties.beforeDelete = () {
      paused.complete();
      return resume.future;
    };

    final deleting = refusal(() => service.deleteDuty(caller: _seoCaller, dutyId: duty.id));
    await paused.future;
    duties.beforeDelete = null;
    await service.updateDuty(
      caller: _sesori,
      dutyId: duty.id,
      edit: const DutyEdit(
        name: null,
        category: null,
        projects: null,
        owner: DutyOwnerSesori(),
        cadence: null,
        itemName: null,
        itemSummary: null,
        itemDetails: null,
        itemSubtasks: null,
        enabled: null,
        secret: null,
        command: null,
      ),
    );
    resume.complete();

    expect(await deleting, DutyRefusal.unknownDuty);
    expect((await duties.get(dutyId: duty.id))?.ownerAgentId, isNull, reason: "Sesori's duty is kept");
  });

  test("the cleanup keeps a fired one-off that was rescheduled while it was checked", () async {
    final duty = await duties.create(
      profileId: orchestrator.profileId,
      ownerAgentId: null,
      name: "Duty",
      category: null,
      projects: const [],
      cadence: DutyCadence.scheduled(
        schedule: TaskSchedule.once(at: _local(day: 7, hour: 9)),
        timeZone: _zone,
      ),
      template: _audit,
      enabled: true,
      nextDueAt: null,
      needsReassignment: false,
      now: now,
      secretId: null,
    );
    final paused = Completer<void>();
    final resume = Completer<void>();
    duties.beforeDelete = () {
      paused.complete();
      return resume.future;
    };

    final cleaning = service.deleteFiredOneOffs();
    await paused.future;
    duties.beforeDelete = null;
    final daily = await service.updateDuty(
      caller: _sesori,
      dutyId: duty.id,
      edit: const DutyEdit(
        name: null,
        category: null,
        projects: null,
        owner: null,
        cadence: DutyCadenceEditScheduled(schedule: _daily, timeZone: _zone),
        itemName: null,
        itemSummary: null,
        itemDetails: null,
        itemSubtasks: null,
        enabled: null,
        secret: null,
        command: null,
      ),
    );
    expect(daily.nextDueAt, DateTime.utc(2026, 12, 8, 7));
    resume.complete();
    await cleaning;

    expect((await duties.get(dutyId: duty.id))?.nextDueAt, DateTime.utc(2026, 12, 8, 7), reason: "now daily, kept");
  });

  test("an agent's one-off waits out quiet hours; Sesori's one-offs and recurring duties do not", () async {
    Future<SesoriDuty> createOnce({required SesoriToolCaller caller, required String name}) => service.createDuty(
      caller: caller,
      name: name,
      category: null,
      projects: null,
      owner: null,
      cadence: DutyCadenceRequestFixed(
        cadence: DutyCadence.scheduled(
          schedule: TaskSchedule.once(at: _local(day: 8, hour: 10)),
          timeZone: _zone,
        ),
      ),
      template: WorkTemplate(name: name, summary: null, details: null, subtasks: const [], command: null),
      secretId: null,
      command: null,
    );
    final agentOnce = await createOnce(caller: _seoCaller, name: "Check the deploy");
    await createOnce(caller: _sesori, name: "Renew the domain");
    await createDaily(owner: DutyOwnerAgent(agentId: seo.id));

    checkIns.quiet = true;
    await runDueAt(at: DateTime.utc(2026, 12, 8, 9));
    expect([for (final item in await work.itemsOf(sessionId: "orchestrator-a")) item.name], ["Renew the domain"]);
    expect([for (final item in await work.itemsOf(sessionId: "seo")) item.name], ["Audit pricing"]);
    expect((await duties.get(dutyId: agentOnce.id))?.nextDueAt, DateTime.utc(2026, 12, 8, 8), reason: "still due");

    checkIns.quiet = false;
    await runDueAt(at: DateTime.utc(2026, 12, 8, 9, 5));
    expect([for (final item in await work.itemsOf(sessionId: "seo")) item.name], ["Audit pricing", "Check the deploy"]);
    expect(await duties.get(dutyId: agentOnce.id), isNull);
  });

  test("a one-off handed to an agent in its quiet hours after the pass listed it stays due", () async {
    final once = await service.createDuty(
      caller: _sesori,
      name: "Renew the domain",
      category: null,
      projects: null,
      owner: null,
      cadence: DutyCadenceRequestFixed(
        cadence: DutyCadence.scheduled(
          schedule: TaskSchedule.once(at: _local(day: 8, hour: 10)),
          timeZone: _zone,
        ),
      ),
      template: _audit,
      secretId: null,
      command: null,
    );
    checkIns.quiet = true;
    duties.afterDue = () async {
      duties.afterDue = null;
      await service.updateDuty(
        caller: _sesori,
        dutyId: once.id,
        edit: DutyEdit(
          name: null,
          category: null,
          projects: null,
          owner: DutyOwnerAgent(agentId: seo.id),
          cadence: null,
          itemName: null,
          itemSummary: null,
          itemDetails: null,
          itemSubtasks: null,
          enabled: null,
          secret: null,
          command: null,
        ),
      );
    };
    await runDueAt(at: DateTime.utc(2026, 12, 8, 9));
    expect(await work.itemsOf(sessionId: "seo"), isEmpty);
    expect(await work.itemsOf(sessionId: "orchestrator-a"), isEmpty);
    expect((await duties.get(dutyId: once.id))?.nextDueAt, DateTime.utc(2026, 12, 8, 8), reason: "still due");
  });

  test("a fire runs the command the duty has when it is claimed, not when the pass listed it", () async {
    autoApproval.yoloSessionIds.add("orchestrator-a");
    DutyEdit commandEdit({required DutyCommandEdit command}) => DutyEdit(
      name: null,
      category: null,
      projects: null,
      owner: null,
      cadence: null,
      itemName: null,
      itemSummary: null,
      itemDetails: null,
      itemSubtasks: null,
      enabled: null,
      secret: null,
      command: command,
    );
    final duty = await createDaily(owner: const DutyOwnerSesori());
    commands.result = "exit 0";

    duties.afterDue = () async {
      duties.afterDue = null;
      await service.updateDuty(
        caller: _sesori,
        dutyId: duty.id,
        edit: commandEdit(command: const DutyCommandSet(command: "gh run list")),
      );
    };
    await runDueAt(at: DateTime.utc(2026, 12, 8, 7, 0, 20));
    expect(commands.runs.map((run) => run.command), ["gh run list"], reason: "a command added meanwhile runs");
    expect((await work.itemsOf(sessionId: "orchestrator-a")).single.details, contains("Its result:\n  exit 0"));

    duties.afterDue = () async {
      duties.afterDue = null;
      await service.updateDuty(
        caller: _sesori,
        dutyId: duty.id,
        edit: commandEdit(command: const DutyCommandCleared()),
      );
    };
    await runDueAt(at: DateTime.utc(2026, 12, 9, 7, 0, 20));
    expect(commands.runs, hasLength(1), reason: "a command cleared meanwhile does not run");
    expect(await work.itemsOf(sessionId: "orchestrator-a"), hasLength(2), reason: "and the item is still added");
  });

  test("a command's item goes to whoever owns the duty when the command ends", () async {
    autoApproval.yoloSessionIds.add("seo");
    Future<SesoriDuty> create({required String name, required TaskSchedule schedule}) => service.createDuty(
      caller: _seoCaller,
      name: name,
      category: null,
      projects: null,
      owner: null,
      cadence: DutyCadenceRequestFixed(
        cadence: DutyCadence.scheduled(schedule: schedule, timeZone: _zone),
      ),
      template: WorkTemplate(name: name, summary: null, details: null, subtasks: const [], command: null),
      secretId: null,
      command: "./deploy.sh",
    );
    final daily = await create(name: "Deploy daily", schedule: _daily);
    await create(
      name: "Deploy once",
      schedule: TaskSchedule.once(at: _local(day: 8, hour: 9)),
    );
    final commandEnds = Completer<void>();
    commands.beforeResult = () => commandEnds.future;
    await runDueAt(at: DateTime.utc(2026, 12, 8, 7, 0, 20));
    expect(commands.runs, hasLength(2));

    // As retire_agent does: the agent leaves the roster, its duties go to Sesori.
    await agents.retire(agentId: seo.id);
    final current = await duties.get(dutyId: daily.id);
    if (current == null) fail("The daily duty is gone");
    await duties.reassign(
      handed: [
        current.handedTo(
          ownerAgentId: null,
          secret: (secretId: null, approval: const DutySecretApprovalNone()),
          command: current.template.command,
          updatedAt: now,
        ),
      ],
    );
    commandEnds.complete();
    await pumpEventQueue();

    expect(
      [for (final item in await work.itemsOf(sessionId: "orchestrator-a")) item.name]..sort(),
      ["Deploy daily", "Deploy once"],
    );
  });

  test("one-offs that fired before they deleted themselves are cleaned up; other duties stay", () async {
    Future<SesoriDuty> store({required TaskSchedule schedule, required bool enabled, required DateTime? nextDueAt}) =>
        duties.create(
          profileId: orchestrator.profileId,
          ownerAgentId: null,
          name: "Duty",
          category: null,
          projects: const [],
          cadence: DutyCadence.scheduled(schedule: schedule, timeZone: _zone),
          template: _audit,
          enabled: enabled,
          nextDueAt: nextDueAt,
          needsReassignment: false,
          now: now,
          secretId: null,
        );
    final fired = await store(schedule: TaskSchedule.once(at: _local(day: 7, hour: 9)), enabled: true, nextDueAt: null);
    final off = await store(schedule: TaskSchedule.once(at: _local(day: 9, hour: 9)), enabled: false, nextDueAt: null);
    final waiting = await store(
      schedule: TaskSchedule.once(at: _local(day: 9, hour: 9)),
      enabled: true,
      nextDueAt: DateTime.utc(2026, 12, 9, 7),
    );
    final daily = await store(schedule: _daily, enabled: false, nextDueAt: null);

    await service.deleteFiredOneOffs();

    expect(await duties.get(dutyId: fired.id), isNull);
    expect([
      for (final duty in await duties.ofProfile(profileId: orchestrator.profileId)) duty.id,
    ], unorderedEquals([off.id, waiting.id, daily.id]));
  });

  test("changing the owner moves the next fire to the new owner's list", () async {
    final duty = await createDaily(owner: DutyOwnerAgent(agentId: seo.id));
    await service.updateDuty(
      caller: _sesori,
      dutyId: duty.id,
      edit: const DutyEdit(
        name: null,
        category: null,
        projects: null,
        owner: DutyOwnerSesori(),
        cadence: null,
        itemName: null,
        itemSummary: null,
        itemDetails: null,
        itemSubtasks: null,
        enabled: null,
        secret: null,
        command: null,
      ),
    );

    await runDueAt(at: DateTime.utc(2026, 12, 8, 7, 0, 5));
    expect(await work.itemsOf(sessionId: "seo"), isEmpty);
    expect(await work.itemsOf(sessionId: "orchestrator-a"), hasLength(1));
    expect(notices.sent.single.sessionId, "orchestrator-a");

    await service.updateDuty(
      caller: _sesori,
      dutyId: duty.id,
      edit: DutyEdit(
        name: null,
        category: null,
        projects: null,
        owner: DutyOwnerAgent(agentId: seo.id),
        cadence: null,
        itemName: null,
        itemSummary: null,
        itemDetails: null,
        itemSubtasks: null,
        enabled: null,
        secret: null,
        command: null,
      ),
    );
    await runDueAt(at: DateTime.utc(2026, 12, 9, 7, 0, 5));
    expect(await work.itemsOf(sessionId: "seo"), hasLength(1));
    expect(notices.sent.last.sessionId, "seo");
  });

  test("deleting the owner hands the duty to the orchestrator", () async {
    final duty = await createDaily(owner: DutyOwnerAgent(agentId: seo.id));
    await db.customStatement("DELETE FROM sesori_agents WHERE id = ?", [seo.id]);
    expect((await duties.get(dutyId: duty.id))?.ownerAgentId, isNull);

    await runDueAt(at: DateTime.utc(2026, 12, 8, 7, 0, 5));
    expect(await work.itemsOf(sessionId: "orchestrator-a"), hasLength(1));
    expect(notices.sent.single.sessionId, orchestrator.sessionId);
  });

  test("a paused owner gets the item without a notice and hears about it once resumed", () async {
    await createDaily(owner: DutyOwnerAgent(agentId: seo.id));
    await agents.setPause(
      agentId: seo.id,
      pause: SesoriAgentPause(
        pausedAt: DateTime.utc(2026, 12, 8, 6),
        reason: "waiting on access",
        pausedBy: SesoriAgentPauser.self,
      ),
    );

    await runDueAt(at: DateTime.utc(2026, 12, 8, 7, 0, 5));
    expect(await work.itemsOf(sessionId: "seo"), hasLength(1));
    expect(notices.sent, isEmpty);

    await agents.setPause(agentId: seo.id, pause: null);
    await workList.resumePending(agentId: seo.id);
    final notice = notices.sent.single;
    expect(notice.sessionId, "seo");
    expect(notice.notice.summary, "Sesori changed SEO's work list:\n- duty “Daily audit” added “Audit pricing”");
    expect(notice.notice.detail, isA<SesoriNoticeWorkChanged>());
  });

  test("the pass never waits for a notice, and an owner that pauses meanwhile hears about it once resumed", () async {
    await createDaily(owner: DutyOwnerAgent(agentId: seo.id));
    final turnEnds = Completer<void>();
    notices.turnEnds = turnEnds.future;

    await runDueAt(at: DateTime.utc(2026, 12, 8, 7, 0, 5));
    expect(notices.waiting, 1, reason: "the pass ended while the notice waits for SEO's turn");
    expect(await work.itemsOf(sessionId: "seo"), hasLength(1));

    await agents.setPause(
      agentId: seo.id,
      pause: SesoriAgentPause(
        pausedAt: DateTime.utc(2026, 12, 8, 7, 1),
        reason: "out of budget",
        pausedBy: SesoriAgentPauser.self,
      ),
    );
    turnEnds.complete();
    await pumpEventQueue();
    expect(notices.sent, isEmpty);
    expect(notices.outcomes, [SessionNoticeOutcome.nothingToSend]);

    notices.turnEnds = null;
    await agents.setPause(agentId: seo.id, pause: null);
    await workList.resumePending(agentId: seo.id);
    expect(notices.sent.single.notice.summary, contains("duty “Daily audit” added “Audit pricing”"));
  });

  group("a duty whose owner's harness refuses its notice", () {
    const heldAudit = "Sesori changed SEO's work list:\n- duty “Daily audit” added “Audit pricing”";
    List<String> summaries() => [for (final delivery in notices.sent) delivery.notice.summary];

    Future<void> messageSeo({required String text}) async {
      await messages.messageAgent(caller: _sesori, agentId: seo.id, text: text, workItem: null);
      await pumpEventQueue();
    }

    /// What the delivery listener does at startup and when a harness becomes ready.
    Future<void> harnessReady({required WorkListService work}) async {
      await Future.wait([messages.resumePending(agentId: null), work.resumePending(agentId: null)]);
      await pumpEventQueue();
    }

    Future<WorkItem> fireRefused() async {
      await createDaily(owner: DutyOwnerAgent(agentId: seo.id));
      notices.mode = ScriptedNoticeMode.drop;
      await runDueAt(at: DateTime.utc(2026, 12, 8, 7, 0, 5));
      expect(notices.sent, isEmpty);
      return (await work.itemsOf(sessionId: "seo")).single;
    }

    test("tells it once when the harness is ready again, after the messages that waited with it", () async {
      await fireRefused();
      await messageSeo(text: "Check the EU plan too.");

      notices.mode = ScriptedNoticeMode.send;
      await harnessReady(work: workList);
      expect(summaries(), ["Check the EU plan too.", heldAudit]);

      await harnessReady(work: workList);
      expect(notices.sent, hasLength(2));
    });

    test("tells it after a restart", () async {
      await fireRefused();

      notices.mode = ScriptedNoticeMode.send;
      await harnessReady(work: newWorkList());
      expect(summaries(), [heldAudit]);
    });

    test("tells it with the next message, which is what tries a failed start again", () async {
      await fireRefused();
      await messageSeo(text: "First.");

      notices.mode = ScriptedNoticeMode.send;
      await messageSeo(text: "Second.");
      expect(summaries(), ["First.\n\n---\n\nSecond.", heldAudit]);
    });

    test("tells every refused fire in one notice", () async {
      await fireRefused();
      await runDueAt(at: DateTime.utc(2026, 12, 9, 7, 0, 5));
      await runDueAt(at: DateTime.utc(2026, 12, 10, 7, 0, 5));

      notices.mode = ScriptedNoticeMode.send;
      await harnessReady(work: workList);
      const line = "- duty “Daily audit” added “Audit pricing”";
      expect(summaries(), ["Sesori changed SEO's work list:\n$line\n$line\n$line"]);
    });

    test("tells it after the next fire that goes through", () async {
      await fireRefused();

      notices.mode = ScriptedNoticeMode.send;
      await runDueAt(at: DateTime.utc(2026, 12, 9, 7, 0, 5));
      expect(summaries(), ["Duty “Daily audit” added “Audit pricing” (2 subtasks) to the work list.", heldAudit]);
    });

    test("tells a script's repeated output to one item once", () async {
      autoApproval.yoloSessionIds.add("seo");
      final duty = await service.createDuty(
        caller: _seoCaller,
        name: "Watch the site",
        category: null,
        projects: null,
        owner: null,
        cadence: const DutyCadenceRequestFixed(
          cadence: DutyCadence.script(script: "./watch.sh", everyMinutes: 5),
        ),
        template: _audit,
        secretId: null,
        command: null,
      );
      notices.mode = ScriptedNoticeMode.drop;
      for (var run = 0; run < 4; run++) {
        now = now.add(const Duration(minutes: 5));
        await service.fire(dutyId: duty.id, output: "down $run");
        await pumpEventQueue();
      }

      notices.mode = ScriptedNoticeMode.send;
      await harnessReady(work: workList);
      expect(
        summaries().single,
        "Sesori changed SEO's work list:\n"
        "- duty “Watch the site” added “Audit pricing”\n"
        "- duty “Watch the site” added new output to “Audit pricing”",
      );
    });

    test("tells nothing once the item is completed or deleted", () async {
      final completed = await fireRefused();
      await workList.completeItems(caller: _seoCaller, agentId: null, itemIds: [completed.id], note: null);
      await runDueAt(at: DateTime.utc(2026, 12, 9, 7, 0, 5));
      final deleted = (await workList.openItemsOf(member: seo)).single;
      await workList.deleteItem(caller: _seoCaller, agentId: null, itemId: deleted.id);

      notices.mode = ScriptedNoticeMode.send;
      await harnessReady(work: workList);
      expect(notices.sent, isEmpty);
    });

    test("tells Sesori of its own duty with the next message from an agent", () async {
      await createDaily(owner: const DutyOwnerSesori());
      notices.mode = ScriptedNoticeMode.drop;
      await runDueAt(at: DateTime.utc(2026, 12, 8, 7, 0, 5));

      notices.mode = ScriptedNoticeMode.send;
      await messages.messageSesori(caller: _seoCaller, text: "Done.");
      await pumpEventQueue();
      expect(summaries(), ["Done.", "Your work list changed:\n- duty “Daily audit” added “Audit pricing”"]);
    });
  });

  test("an item deleted while its notice waited for the owner's turn needs no notice", () async {
    await createDaily(owner: DutyOwnerAgent(agentId: seo.id));
    final turnEnds = Completer<void>();
    notices.turnEnds = turnEnds.future;
    await runDueAt(at: DateTime.utc(2026, 12, 8, 7, 0, 5));
    final item = (await work.itemsOf(sessionId: "seo")).single;
    await workList.deleteItem(caller: _seoCaller, agentId: null, itemId: item.id);

    turnEnds.complete();
    await pumpEventQueue();
    expect(notices.sent, isEmpty);
  });

  test("a duty due while its profile has no orchestrator stays due until one is back", () async {
    final duty = await createDaily(owner: const DutyOwnerSesori());
    final dueAt = DateTime.utc(2026, 12, 8, 7);
    await db.customStatement("DELETE FROM sesori_agents WHERE id = ?", [orchestrator.id]);

    await runDueAt(at: DateTime.utc(2026, 12, 8, 7, 0, 5));
    expect((await duties.get(dutyId: duty.id))?.nextDueAt, dueAt);

    await addSession(sessionId: "orchestrator-a2");
    await agents.addAgent(
      profileId: orchestrator.profileId,
      role: SesoriAgentRole.orchestrator,
      name: "Sesori",
      label: null,
      sessionId: "orchestrator-a2",
      pluginId: "fake",
    );
    await runDueAt(at: DateTime.utc(2026, 12, 8, 7, 0, 35));
    expect(await work.itemsOf(sessionId: "orchestrator-a2"), hasLength(1));
    expect(notices.sent.single.sessionId, "orchestrator-a2");
    expect((await duties.get(dutyId: duty.id))?.nextDueAt, DateTime.utc(2026, 12, 9, 7));
  });

  test("a duty targets its owner's project unless given projects, and an update keeps what it leaves out", () async {
    final seoDuty = await createDaily(owner: DutyOwnerAgent(agentId: seo.id));
    expect(seoDuty.projects, [_site]);
    expect((await createDaily(owner: const DutyOwnerSesori())).projects, isEmpty);

    final given = await service.createDuty(
      caller: _sesori,
      name: "Weekly SEO",
      category: " SEO ",
      projects: [_site, _site],
      owner: const DutyOwnerSesori(),
      cadence: const DutyCadenceRequestFixed(
        cadence: DutyCadence.scheduled(schedule: _daily, timeZone: _zone),
      ),
      template: _audit,
      secretId: null,
      command: null,
    );
    expect(given.category, "SEO");
    expect(given.projects, [_site]);

    final recategorized = await service.updateDuty(
      caller: _sesori,
      dutyId: given.id,
      edit: const DutyEdit(
        name: null,
        category: "Growth",
        projects: null,
        owner: null,
        cadence: null,
        itemName: null,
        itemSummary: null,
        itemDetails: null,
        itemSubtasks: null,
        enabled: null,
        secret: null,
        command: null,
      ),
    );
    expect(recategorized.category, "Growth");
    expect(recategorized.projects, [_site]);
    final cleared = await service.updateDuty(
      caller: _sesori,
      dutyId: given.id,
      edit: const DutyEdit(
        name: null,
        category: null,
        projects: [],
        owner: null,
        cadence: null,
        itemName: null,
        itemSummary: null,
        itemDetails: null,
        itemSubtasks: null,
        enabled: null,
        secret: null,
        command: null,
      ),
    );
    expect(cleared.category, "Growth");
    expect(cleared.projects, isEmpty);
    final stored = await duties.get(dutyId: given.id);
    expect(stored?.category, "Growth");
    expect(stored?.projects, isEmpty);

    // The billing agent is of another profile, so its project is unknown here.
    await expectLater(
      service.createDuty(
        caller: _sesori,
        name: "Billing check",
        category: null,
        projects: ["/projects/billing"],
        owner: const DutyOwnerSesori(),
        cadence: const DutyCadenceRequestFixed(
          cadence: DutyCadence.scheduled(schedule: _daily, timeZone: _zone),
        ),
        template: _audit,
        secretId: null,
        command: null,
      ),
      throwsA(
        isA<UnknownDutyProjectException>().having((error) => error.project, "project", "/projects/billing").having(
          (error) => error.knownProjects,
          "knownProjects",
          [_site],
        ),
      ),
    );
    expect(await service.knownProjects(caller: _sesori), [_site]);
  });

  test("create_duty takes a schedule when the script is blank, ignoring every_minutes", () async {
    // As a caller that fills every field sends it.
    final created = await DutyToolGroup(duties: service).call(
      tool: "create_duty",
      caller: _sesori,
      arguments: {
        "name": "Checkout tests",
        "schedule": {
          "kind": "daily",
          "time": {"hour": 9, "minute": 0},
        },
        "time_zone": _zone,
        "script": "  ",
        "every_minutes": 1,
      },
    );
    expect(created, isA<SesoriToolSuccess>());
    final duty = (await duties.ofProfile(profileId: orchestrator.profileId)).single;
    expect(duty.cadence, const DutyCadence.scheduled(schedule: _daily, timeZone: _zone));
  });

  test("create_duty still refuses a script together with a schedule", () async {
    await expectLater(
      DutyToolGroup(duties: service).call(
        tool: "create_duty",
        caller: _sesori,
        arguments: {
          "name": "Checkout tests",
          "schedule": {
            "kind": "daily",
            "time": {"hour": 9, "minute": 0},
          },
          "time_zone": _zone,
          "script": "npm test",
          "every_minutes": 30,
        },
      ),
      throwsA(isA<InvalidToolArguments>().having((error) => error.reason, "reason", contains("not both"))),
    );
  });

  test("update_duty takes a schedule when the script is blank, ignoring every_minutes", () async {
    final group = DutyToolGroup(duties: service);
    await group.call(
      tool: "create_duty",
      caller: _sesori,
      arguments: {
        "name": "Checkout tests",
        "schedule": {
          "kind": "daily",
          "time": {"hour": 9, "minute": 0},
        },
        "time_zone": _zone,
      },
    );
    final given = (await duties.ofProfile(profileId: orchestrator.profileId)).single;
    final updated = await group.call(
      tool: "update_duty",
      caller: _sesori,
      arguments: {
        "duty_id": given.id,
        "schedule": {
          "kind": "daily",
          "time": {"hour": 10, "minute": 30},
        },
        "time_zone": _zone,
        "script": "",
        "every_minutes": 1,
      },
    );
    expect(updated, isA<SesoriToolSuccess>());
    final stored = await duties.get(dutyId: given.id);
    expect(
      stored?.cadence,
      const DutyCadence.scheduled(
        schedule: TaskSchedule.daily(time: TaskTimeOfDay(hour: 10, minute: 30)),
        timeZone: _zone,
      ),
    );
  });

  test("the tools create, list, update and delete a duty; only Sesori reassigns one", () async {
    final group = DutyToolGroup(duties: service);
    Future<SesoriToolResult> call({
      required SesoriToolCaller caller,
      required String tool,
      required Map<String, Object?> arguments,
    }) => group.call(tool: tool, caller: caller, arguments: arguments);

    final created = await call(
      caller: _sesori,
      tool: "create_duty",
      arguments: {
        "name": "Daily audit",
        "owner": seo.id,
        "schedule": {
          "kind": "daily",
          "time": {"hour": 9, "minute": 0},
        },
        "time_zone": _zone,
        "item_subtasks": ["Pro plan"],
      },
    );
    expect(created, isA<SesoriToolSuccess>());
    expect(created.text, contains("Next fire: 2026-12-08T07:00:00.000Z."));
    // The app labels the call with the duty's name.
    final createdDetail = parseSesoriToolDetail(output: created.text)?.detail;
    expect(createdDetail?.kind, "createdDuty");
    expect(createdDetail?.payload, {"name": "Daily audit"});
    final duty = (await duties.ofProfile(profileId: orchestrator.profileId)).single;
    expect(duty.ownerAgentId, seo.id);
    expect(
      duty.template,
      const WorkTemplate(name: "Daily audit", summary: null, details: null, subtasks: ["Pro plan"], command: null),
    );

    await expectLater(
      call(caller: _seoCaller, tool: "list_duties", arguments: {"agent_id": seo.id}),
      throwsA(isA<InvalidToolArguments>()),
    );
    final listed = await call(caller: _seoCaller, tool: "list_duties", arguments: {});
    expect(listed.text, contains("- Daily audit (id: ${duty.id})"));
    expect(listed.text, contains("owner: ${seo.id}"));
    expect(listed.text, contains("item: Daily audit (1 subtasks)"));
    expect(listed.text, contains("projects: $_site"));
    expect(listed.text, contains("Categories in use: none."));
    expect(listed.text, contains("Known projects: $_site."));

    // An empty list, as a caller that fills every field sends, keeps the
    // stored projects.
    await call(
      caller: _sesori,
      tool: "update_duty",
      arguments: {
        "duty_id": duty.id,
        "schedule": {
          "kind": "daily",
          "time": {"hour": 10, "minute": 0},
        },
        "time_zone": _zone,
        "projects": <String>[],
      },
    );
    expect((await duties.get(dutyId: duty.id))?.projects, [_site]);

    final categorized = await call(
      caller: _sesori,
      tool: "update_duty",
      arguments: {"duty_id": duty.id, "category": "Maintenance"},
    );
    expect(categorized, isA<SesoriToolSuccess>());
    final relisted = await call(caller: _sesori, tool: "list_duties", arguments: {});
    expect(relisted.text, contains("category: Maintenance"));
    expect(relisted.text, contains("Categories in use: Maintenance."));
    final unknownProject = await call(
      caller: _sesori,
      tool: "update_duty",
      arguments: {
        "duty_id": duty.id,
        "projects": ["/projects/elsewhere"],
      },
    );
    expect(unknownProject, isA<SesoriToolFailure>());
    expect(unknownProject.text, "/projects/elsewhere is not a known project. Known projects: $_site.");

    final reassigned = await call(
      caller: _seoCaller,
      tool: "update_duty",
      arguments: {"duty_id": duty.id, "owner": "sesori"},
    );
    expect(reassigned, isA<SesoriToolFailure>());
    expect(reassigned.text, "Only Sesori, the orchestrator, can do that.");

    final turnedOff = await call(
      caller: _seoCaller,
      tool: "update_duty",
      arguments: {"duty_id": duty.id, "enabled": false},
    );
    expect(turnedOff.text, "Updated duty “Daily audit”. It is off.");

    await call(caller: _sesori, tool: "update_duty", arguments: {"duty_id": duty.id, "owner": "sesori"});
    expect((await duties.get(dutyId: duty.id))?.ownerAgentId, isNull);

    expect(
      await call(caller: _seoCaller, tool: "delete_duty", arguments: {"duty_id": duty.id}),
      isA<SesoriToolFailure>(),
    );
    final deleted = await call(caller: _sesori, tool: "delete_duty", arguments: {"duty_id": duty.id});
    expect(deleted.text, "Deleted duty “Daily audit”.");
    expect(await duties.get(dutyId: duty.id), isNull);

    // An agent's own duty, with no owner given, which it deletes itself.
    final own = await call(
      caller: _seoCaller,
      tool: "create_duty",
      arguments: {
        "name": "Check the deploy",
        "schedule": {
          "kind": "once",
          "at": {"year": 2026, "month": 12, "day": 8, "hour": 10, "minute": 0},
        },
        "time_zone": _zone,
      },
    );
    expect(own, isA<SesoriToolSuccess>());
    final ownDuty = (await duties.ofProfile(profileId: orchestrator.profileId)).single;
    expect(ownDuty.ownerAgentId, seo.id);
    final ownDeleted = await call(caller: _seoCaller, tool: "delete_duty", arguments: {"duty_id": ownDuty.id});
    expect(ownDeleted.text, "Deleted duty “Check the deploy”.");
    expect(
      (await call(
        caller: _seoCaller,
        tool: "create_duty",
        arguments: {
          "name": "For Sesori",
          "owner": "sesori",
          "schedule": {
            "kind": "daily",
            "time": {"hour": 9, "minute": 0},
          },
          "time_zone": _zone,
        },
      )).text,
      "Only Sesori, the orchestrator, can do that.",
    );
  });

  test("the tools set a relative one-off with a command, move it and take the command away", () async {
    autoApproval.yoloSessionIds.add("seo");
    final group = DutyToolGroup(duties: service);
    Future<SesoriToolResult> call({required String tool, required Map<String, Object?> arguments}) =>
        group.call(tool: tool, caller: _seoCaller, arguments: arguments);

    // As a caller that fills every field sends it: the other kinds' fields
    // and time_zone empty.
    final created = await call(
      tool: "create_duty",
      arguments: {
        "name": "Check the deploy",
        "schedule": {"kind": "in", "minutes": 90, "at": null},
        "time_zone": "",
        "command": "gh run list",
      },
    );
    expect(created, isA<SesoriToolSuccess>());
    expect(created.text, contains("Next fire: 2026-12-08T07:30:00.000Z."));
    final duty = (await duties.ownedBy(agentId: seo.id)).single;
    expect((duty.cadence as DutyCadenceScheduled).timeZone, _zone, reason: "this computer's zone");
    expect(duty.template.command, const WorkCommand(command: "gh run list", workingDirectory: _site));

    final listed = await call(tool: "list_duties", arguments: {});
    expect(listed.text, contains("runs a command first, in $_site: gh run list"));

    final moved = await call(
      tool: "update_duty",
      arguments: {
        "duty_id": duty.id,
        "schedule": {"kind": "in", "minutes": 10},
        "command": "none",
      },
    );
    expect(moved.text, contains("Next fire: 2026-12-08T06:10:00.000Z."));
    expect((await duties.get(dutyId: duty.id))?.template.command, isNull);

    expect(
      (await call(
        tool: "update_duty",
        arguments: {
          "duty_id": duty.id,
          "schedule": {"kind": "in", "minutes": 10081},
        },
      )).text,
      contains("schedule.minutes takes 1 to 10080 minutes"),
    );
    expect(
      (await call(
        tool: "create_duty",
        arguments: {
          "name": "Watch",
          "script": "./watch.sh",
          "every_minutes": 5,
          "command": "gh run list",
        },
      )).text,
      contains("command is only for a scheduled duty"),
    );
    await expectLater(
      call(
        tool: "create_duty",
        arguments: {
          "name": "Check",
          "schedule": {"kind": "in"},
        },
      ),
      throwsA(
        isA<InvalidToolArguments>().having(
          (error) => error.reason,
          "reason",
          "schedule.minutes is required when schedule.kind is in.",
        ),
      ),
    );
    await expectLater(
      call(
        tool: "create_duty",
        arguments: {
          "name": "Check",
          "schedule": {"kind": "in", "minutes": "30"},
        },
      ),
      throwsA(
        isA<InvalidToolArguments>().having(
          (error) => error.reason,
          "reason",
          "schedule.minutes is not valid; see its input schema.",
        ),
      ),
    );
  });

  test("GET /calendar lists a profile's duties and every fire of the next 14 days, soonest first", () async {
    // Each duty a millisecond later, so the list order is the creation order.
    final daily = await createDaily(owner: DutyOwnerAgent(agentId: seo.id));
    now = now.add(const Duration(milliseconds: 1));
    final once = await service.createDuty(
      caller: _sesori,
      name: "Launch check",
      category: "launch",
      projects: null,
      owner: const DutyOwnerSesori(),
      cadence: DutyCadenceRequestFixed(
        cadence: DutyCadence.scheduled(
          schedule: TaskSchedule.once(at: _local(day: 10, hour: 12)),
          timeZone: _zone,
        ),
      ),
      template: _audit,
      secretId: null,
      command: null,
    );
    now = now.add(const Duration(milliseconds: 1));
    final off = await createDaily(owner: const DutyOwnerSesori());
    await service.updateDuty(
      caller: _sesori,
      dutyId: off.id,
      edit: const DutyEdit(
        name: null,
        category: null,
        projects: null,
        owner: null,
        cadence: null,
        itemName: null,
        itemSummary: null,
        itemDetails: null,
        itemSubtasks: null,
        enabled: false,
        secret: null,
        command: null,
      ),
    );
    await service.createDuty(
      caller: const SesoriToolCaller(sessionId: "orchestrator-b"),
      name: "Other profile",
      category: null,
      projects: null,
      owner: const DutyOwnerSesori(),
      cadence: const DutyCadenceRequestFixed(
        cadence: DutyCadence.scheduled(schedule: _daily, timeZone: _zone),
      ),
      template: _audit,
      secretId: null,
      command: null,
    );

    final handler = GetCalendarHandler(duties: service);
    final path = "/calendar?profile=${orchestrator.profileId}";
    final request = makeRequest("GET", path);
    expect(handler.canHandle(request), isTrue);
    final response = await handler.handleInternal(
      request: request,
      targetParams: handler.extractTargetParams(target: Uri.parse(path)),
    );
    expect(response.status, 200);
    final calendar = SesoriCalendar.fromJson(jsonDecode(response.body ?? "") as Map<String, dynamic>);

    expect(calendar.from, now.millisecondsSinceEpoch);
    expect(calendar.until, now.add(const Duration(days: 14)).millisecondsSinceEpoch);
    expect([for (final duty in calendar.duties) duty.id], [daily.id, once.id, off.id]);
    expect(calendar.duties[0].ownerAgentId, seo.id);
    expect(calendar.duties[0].cadence, const SesoriDutyCadence.scheduled(schedule: _daily, timeZone: _zone));
    expect(calendar.duties[0].projects, [_site]);
    expect(calendar.duties[1].itemName, "Audit pricing");
    expect(calendar.duties[1].category, "launch");
    expect(calendar.duties[1].projects, isEmpty);
    expect(calendar.duties[2].enabled, isFalse);
    expect(calendar.duties[2].nextDueAt, isNull);
    // Daily at 07:00 UTC from today, through Dec 21, and the one-off on
    // Dec 10 at 10:00 UTC.
    expect(calendar.occurrences, [
      for (var day = 8; day <= 21; day++) ...[
        SesoriDutyOccurrence(dutyId: daily.id, at: DateTime.utc(2026, 12, day, 7).millisecondsSinceEpoch),
        if (day == 10) SesoriDutyOccurrence(dutyId: once.id, at: DateTime.utc(2026, 12, 10, 10).millisecondsSinceEpoch),
      ],
    ]);

    final missing = await handler.handleInternal(
      request: makeRequest("GET", "/calendar"),
      targetParams: handler.extractTargetParams(target: Uri.parse("/calendar")),
    );
    expect(missing.status, 400);
  });

  test("the calendar lists no fires for a duty that is off but kept a next time", () async {
    // As the takeover of 1.16 tasks stores one it switches off.
    final duty = await createDaily(owner: const DutyOwnerSesori());
    await db.customStatement("UPDATE sesori_duties SET enabled = 0 WHERE id = ?", [duty.id]);

    final calendar = await service.calendar(profileId: orchestrator.profileId);

    expect(calendar.duties.map((duty) => (duty.enabled, duty.nextDueAt != null)), [(false, true)]);
    expect(calendar.occurrences, isEmpty);
  });

  test("the calendar lists an overdue duty's due time once and counts its next fires from now", () async {
    final duty = await createDaily(owner: const DutyOwnerSesori());
    // Three days on and the timer has not run: Dec 8 07:00 is overdue.
    now = DateTime.utc(2026, 12, 11, 8);
    final calendar = await service.calendar(profileId: orchestrator.profileId);
    expect(
      [for (final fire in calendar.occurrences) DateTime.fromMillisecondsSinceEpoch(fire.at, isUtc: true)],
      [
        DateTime.utc(2026, 12, 8, 7),
        for (var day = 12; day <= 25; day++) DateTime.utc(2026, 12, day, 7),
      ],
    );
    expect(calendar.occurrences.map((fire) => fire.dutyId).toSet(), {duty.id});
  });
}

TaskLocalDateTime _local({required int day, required int hour}) =>
    TaskLocalDateTime(year: 2026, month: 12, day: day, hour: hour, minute: 0);

/// Each session in its own folder.
/// The duty repository, able to pause each conditional delete before it
/// runs, so a test can change the duty in between.
class _PausingDuties({required super.dao}) extends DutyRepository {
  /// Awaited before each conditional delete; null deletes at once.
  Future<void> Function()? beforeDelete;

  /// Awaited after a pass lists the due duties, before it fires them.
  Future<void> Function()? afterDue;

  @override
  Future<List<SesoriDuty>> due({required DateTime now}) async {
    final listed = await super.due(now: now);
    await afterDue?.call();
    return listed;
  }

  @override
  Future<bool> deleteEditable({required String dutyId, required String profileId, required String? onlyOwnedBy}) async {
    await beforeDelete?.call();
    return await super.deleteEditable(dutyId: dutyId, profileId: profileId, onlyOwnedBy: onlyOwnedBy);
  }

  @override
  Future<bool> deleteFiredOneOff({required SesoriDuty duty}) async {
    await beforeDelete?.call();
    return await super.deleteFiredOneOff(duty: duty);
  }
}

class const _Sessions({required final Map<String, String> directories}) implements SessionRepository {
  @override
  Future<StoredSession?> getStoredSession({required String sessionId}) async => StoredSession(
    id: sessionId,
    backendSessionId: "backend-$sessionId",
    pluginId: "fake",
    projectId: directories[sessionId] ?? "/scratch",
    parentSessionId: null,
    directory: directories[sessionId] ?? "/scratch/$sessionId",
    worktreePath: null,
    branchName: null,
    isDedicated: false,
    archivedAt: null,
    baseBranch: null,
    baseCommit: null,
  );

  /// Project ids here are their paths.
  @override
  Future<String?> getProjectPath({required String projectId}) async => projectId;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _NoSecretRuns() implements SecretRunService {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
