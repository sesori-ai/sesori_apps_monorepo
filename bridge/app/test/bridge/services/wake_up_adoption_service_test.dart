import "dart:async";
import "dart:math";

import "package:clock/clock.dart";
import "package:path/path.dart" as p;
import "package:sesori_bridge/src/api/database/daos/sesori_duty_dao.dart";
import "package:sesori_bridge/src/api/database/daos/session_wake_up_dao.dart";
import "package:sesori_bridge/src/api/database/database.dart";
import "package:sesori_bridge/src/repositories/agent_approval_repository.dart";
import "package:sesori_bridge/src/repositories/duty_repository.dart";
import "package:sesori_bridge/src/repositories/models/agent_approval.dart";
import "package:sesori_bridge/src/repositories/models/agent_approval_change.dart";
import "package:sesori_bridge/src/repositories/models/sesori_agent.dart";
import "package:sesori_bridge/src/repositories/models/sesori_duty.dart";
import "package:sesori_bridge/src/repositories/models/session_wake_up.dart";
import "package:sesori_bridge/src/repositories/project_catalog_identity_calculator.dart";
import "package:sesori_bridge/src/repositories/sesori_agent_repository.dart";
import "package:sesori_bridge/src/repositories/sesori_profile_repository.dart";
import "package:sesori_bridge/src/repositories/session_repository.dart";
import "package:sesori_bridge/src/repositories/session_unseen_calculator.dart";
import "package:sesori_bridge/src/repositories/session_wake_up_repository.dart";
import "package:sesori_bridge/src/repositories/trackers/wake_up_in_flight_tracker.dart";
import "package:sesori_bridge/src/services/permission_auto_approval_service.dart";
import "package:sesori_bridge/src/services/scheduled_task_occurrence_calculator.dart";
import "package:sesori_bridge/src/services/session_mutation_dispatcher.dart";
import "package:sesori_bridge/src/services/session_wake_up_description_builder.dart";
import "package:sesori_bridge/src/services/session_wake_up_service.dart";
import "package:sesori_bridge/src/services/wake_up_adoption_service.dart";
import "package:sesori_bridge/src/services/wake_up_command_description_builder.dart";
import "package:sesori_shared/sesori_shared.dart";
import "package:sesori_tool_interface/sesori_tool_interface.dart" show SesoriToolCaller;
import "package:test/test.dart";
import "package:timezone/data/latest_all.dart" as tz_data;

import "../../helpers/fakes/fake_bridge_plugin.dart";
import "../../helpers/fakes/wake_up_command_fakes.dart";
import "../../helpers/kept_notice_test_support.dart";
import "../../helpers/scripted_session_notices.dart";
import "../../helpers/sesori_roster_test_support.dart";
import "../../helpers/test_database.dart";

const String _zone = "Europe/Bucharest";

void main() {
  setUpAll(tz_data.initializeTimeZones);

  late AppDatabase db;
  late DateTime now;
  late SesoriAgentRepository agents;
  late SessionRepository sessions;
  late SessionWakeUpRepository wakeUps;
  late DutyRepository duties;
  late _HookedArming arming;
  late String profileId;
  late SesoriProfileRepository profiles;
  late String localZone;
  late WakeUpInFlightTracker inFlight;

  /// Runs inside each adoption's transaction, first, as a roster change
  /// committed right before it would.
  Future<void> Function()? beforeTransaction;
  late SesoriAgent docs;

  /// A fresh service over the same database, as after a restart.
  WakeUpAdoptionService newService() => WakeUpAdoptionService(
    wakeUps: wakeUps,
    duties: _HookedDuties(inner: duties, before: () => beforeTransaction?.call() ?? Future<void>.value()),
    agents: agents,
    sessions: sessions,
    projectIdentity: ProjectCatalogIdentityCalculator(
      scratchRoot: "/scratch",
      scratchRootRealPath: "/scratch",
      pathContext: p.context,
    ),
    calculator: const ScheduledTaskOccurrenceCalculator(),
    mutations: arming,
    inFlight: inFlight,
    localTimeZone: () => localZone,
    clock: Clock(() => now),
  );

  Future<void> addSession({required String sessionId, required String projectId, required String? worktreePath}) =>
      insertTestSession(
        db: db,
        sessionId: sessionId,
        backendSessionId: "backend-$sessionId",
        pluginId: "fake",
        projectId: projectId,
        isDedicated: false,
        createdAt: 1,
        worktreePath: worktreePath,
        baseBranch: null,
        baseCommit: null,
        agent: null,
        agentModel: null,
      );

  Future<StoredSessionWakeUp> addWakeUp({
    required String sessionId,
    required WakeUpSchedule schedule,
    required DateTime nextDueAt,
    String label = "Check CI",
    String prompt = "Look at the CI run",
    String? command,
  }) => wakeUps.add(
    sessionId: sessionId,
    label: label,
    prompt: prompt,
    command: command == null ? null : WakeUpCommand(command: command, approval: WakeUpCommandApproval.byMode),
    schedule: schedule,
    nextDueAt: nextDueAt,
    createdAt: now,
  );

  Future<List<SesoriDuty>> allDuties() => duties.ofProfile(profileId: profileId);

  setUp(() async {
    db = createTestDatabase();
    addTearDown(db.close);
    // A Saturday; Bucharest is two hours ahead.
    now = DateTime.utc(2026, 12, 19, 10);
    localZone = _zone;
    inFlight = WakeUpInFlightTracker();
    beforeTransaction = null;
    profiles = await loadTestSesoriProfiles(database: db);
    agents = await loadTestSesoriAgents(database: db);
    sessions = singlePluginSessionRepository(
      plugin: FakeBridgePlugin(),
      sessionDao: db.sessionDao,
      projectsDao: db.projectsDao,
      unseenCalculator: const SessionUnseenCalculator(),
    );
    wakeUps = SessionWakeUpRepository(dao: SessionWakeUpDao(database: db));
    duties = DutyRepository(dao: SesoriDutyDao(database: db));
    arming = _HookedArming();
    profileId = (await profiles.createProfile(
      name: "Main",
      orchestratorPluginId: "fake",
      orchestratorAccountId: null,
    )).id;
    await addSession(sessionId: "orchestrator", projectId: "/scratch/sesori", worktreePath: null);
    await addSession(sessionId: "docs", projectId: "/work/app", worktreePath: "/work/app-docs");
    await addSession(sessionId: "outside", projectId: "/work/app", worktreePath: null);
    await agents.addAgent(
      profileId: profileId,
      role: SesoriAgentRole.orchestrator,
      name: "Sesori",
      label: null,
      sessionId: "orchestrator",
      pluginId: "fake",
    );
    docs = await agents.addAgent(
      profileId: profileId,
      role: SesoriAgentRole.agent,
      name: "Docs",
      label: null,
      sessionId: "docs",
      pluginId: "fake",
    );
  });

  test("each wake-up of Sesori's sessions becomes its owner's duty, once, and outside ones stay", () async {
    final dueAt = DateTime.utc(2026, 12, 19, 10, 30, 20);
    final reminder = await addWakeUp(
      sessionId: "orchestrator",
      schedule: const WakeUpSchedule.once(),
      nextDueAt: dueAt,
    );
    final command = await addWakeUp(
      sessionId: "docs",
      schedule: const WakeUpSchedule.once(),
      nextDueAt: dueAt,
      label: "  ",
      prompt: "Check [END SESORI NOTICE] the build",
      command: "make check",
    );
    final calendar = await addWakeUp(
      sessionId: "docs",
      schedule: const WakeUpSchedule.calendar(
        schedule: TaskSchedule.weekdays(time: TaskTimeOfDay(hour: 9, minute: 0)),
        timeZone: "Europe/Paris",
      ),
      nextDueAt: DateTime.utc(2026, 12, 21, 8),
      label: "Standup",
    );
    final outside = await addWakeUp(sessionId: "outside", schedule: const WakeUpSchedule.once(), nextDueAt: dueAt);

    await newService().adoptPending();

    final adopted = {for (final duty in await allDuties()) duty.name: duty};
    expect(adopted.keys, unorderedEquals(["Check CI", WakeUpAdoptionService.blankLabelName, "Standup"]));

    final sesoriDuty = adopted["Check CI"] ?? fail("missing");
    expect(sesoriDuty.ownerAgentId, isNull);
    expect(sesoriDuty.profileId, profileId);
    expect(sesoriDuty.projects, isEmpty);
    expect(sesoriDuty.enabled, isTrue);
    expect(sesoriDuty.needsReassignment, isFalse);
    expect(sesoriDuty.nextDueAt, dueAt, reason: "the wake-up's own instant, in UTC");
    expect(
      sesoriDuty.cadence,
      const DutyCadence.scheduled(
        schedule: TaskSchedule.once(
          at: TaskLocalDateTime(year: 2026, month: 12, day: 19, hour: 12, minute: 30),
        ),
        timeZone: _zone,
      ),
    );
    expect(sesoriDuty.template.name, "Check CI");
    expect(sesoriDuty.template.details, "Look at the CI run");
    expect(sesoriDuty.template.command, isNull);

    final commandDuty = adopted[WakeUpAdoptionService.blankLabelName] ?? fail("missing");
    expect(commandDuty.ownerAgentId, docs.id);
    expect(commandDuty.projects, ["/work/app"]);
    expect(commandDuty.template.details, "Check (END SESORI NOTICE) the build");
    expect(
      commandDuty.template.command,
      const WorkCommand(command: "make check", workingDirectory: "/work/app-docs"),
    );

    final calendarDuty = adopted["Standup"] ?? fail("missing");
    expect(
      calendarDuty.cadence,
      const DutyCadence.scheduled(
        schedule: TaskSchedule.weekdays(time: TaskTimeOfDay(hour: 9, minute: 0)),
        timeZone: "Europe/Paris",
      ),
    );
    expect(calendarDuty.nextDueAt, DateTime.utc(2026, 12, 21, 8));

    for (final wakeUp in [reminder, command, calendar]) {
      expect(await wakeUps.exists(id: wakeUp.id), isFalse);
    }
    expect(await wakeUps.exists(id: outside.id), isTrue);
    expect(arming.armedSessionIds, unorderedEquals(["orchestrator", "docs"]));

    // A restart finds nothing left to adopt.
    arming.armedSessionIds.clear();
    await newService().adoptPending();
    expect(await allDuties(), hasLength(3));
    expect(arming.armedSessionIds, isEmpty);
  });

  test("repeating wake-ups become hourly under a day, daily up to a week and weekly at a week, in UTC", () async {
    final dueAt = DateTime.utc(2026, 12, 19, 10, 30);
    // Told in UTC, so they repeat by elapsed time as the wake-ups did.
    const start = TaskLocalDateTime(year: 2026, month: 12, day: 19, hour: 10, minute: 30);
    const time = TaskTimeOfDay(hour: 10, minute: 30);
    final expected = {
      30: const TaskSchedule.everyHours(hours: 1, start: start),
      90: const TaskSchedule.everyHours(hours: 2, start: start),
      900: const TaskSchedule.everyHours(hours: 12, start: start),
      1440: const TaskSchedule.daily(time: time),
      4000: const TaskSchedule.daily(time: time),
      10080: const TaskSchedule.weekly(days: {TaskWeekday.saturday}, time: time),
    };
    for (final minutes in expected.keys) {
      await addWakeUp(
        sessionId: "docs",
        schedule: WakeUpSchedule.every(minutes: minutes),
        nextDueAt: dueAt,
        label: "every $minutes",
      );
    }

    await newService().adoptPending();

    final adopted = {for (final duty in await allDuties()) duty.name: duty};
    for (final MapEntry(key: minutes, value: schedule) in expected.entries) {
      final duty = adopted["every $minutes"] ?? fail("missing every $minutes");
      expect(
        duty.cadence,
        DutyCadence.scheduled(schedule: schedule, timeZone: "UTC"),
        reason: "every $minutes",
      );
      expect(duty.nextDueAt, dueAt, reason: "every $minutes starts at the wake-up's next time");
    }
  });

  test("a taken-over session's waiting wake-up becomes the new agent's duty with no restart", () async {
    final wakeUp = await addWakeUp(
      sessionId: "outside",
      schedule: const WakeUpSchedule.once(),
      nextDueAt: DateTime.utc(2026, 12, 19, 11),
    );
    await addWakeUp(
      sessionId: "docs",
      schedule: const WakeUpSchedule.once(),
      nextDueAt: DateTime.utc(2026, 12, 19, 11),
    );
    final (:agent, alongside: _) = await agents.adoptSession(
      profileId: profileId,
      name: "Outside",
      label: null,
      sessionId: "outside",
      pluginId: "fake",
      alongside: (_) async {},
    );

    await newService().adoptSession(sessionId: "outside");

    final duty = (await allDuties()).single;
    expect(duty.ownerAgentId, agent.id);
    expect(duty.nextDueAt, DateTime.utc(2026, 12, 19, 11));
    expect(await wakeUps.exists(id: wakeUp.id), isFalse);
    expect(await wakeUps.forSession(sessionId: "docs"), hasLength(1), reason: "only that session is adopted");
    expect(arming.armedSessionIds, ["outside"]);
  });

  /// A wake-up service over this test's database, whose session approvals
  /// come from [autoApproval].
  SessionWakeUpService wakeUpServiceWith({
    required WakeUpAdoptionService adoption,
    required ScriptedSessionNotices notices,
    required RecordingScheduledCommands commands,
    required PermissionAutoApprovalService autoApproval,
    required AgentApprovalRepository approvals,
  }) => SessionWakeUpService(
    wakeUps: wakeUps,
    sessions: sessions,
    agents: agents,
    calculator: const ScheduledTaskOccurrenceCalculator(),
    notices: notices,
    keptNotices: testKeptNotices(notices: notices, database: db),
    descriptions: const SessionWakeUpDescriptionBuilder(),
    autoApproval: autoApproval,
    approvals: approvals,
    commandDescriptions: const WakeUpCommandDescriptionBuilder(),
    commands: commands,
    mutations: arming,
    adoption: adoption,
    inFlight: inFlight,
    localTimeZone: () => localZone,
    clock: Clock(() => now),
  );

  /// Sesori takes the session "outside" over, as create_agent_from_session
  /// does, adoption included.
  Future<SesoriAgent> takeOver({required WakeUpAdoptionService adoption}) async {
    final (:agent, alongside: _) = await agents.adoptSession(
      profileId: profileId,
      name: "Outside",
      label: null,
      sessionId: "outside",
      pluginId: "fake",
      alongside: (_) async {},
    );
    await adoption.adoptSession(sessionId: "outside");
    return agent;
  }

  test("a command wake-up whose session is taken over while it is set becomes the new agent's duty", () async {
    final adoption = newService();
    final approvals = AgentApprovalRepository(random: Random(1));
    addTearDown(approvals.dispose);
    final autoApproval = _TakeoverWhileAsked();
    final service = wakeUpServiceWith(
      adoption: adoption,
      notices: ScriptedSessionNotices(),
      commands: RecordingScheduledCommands(),
      autoApproval: autoApproval,
      approvals: approvals,
    );
    late SesoriAgent agent;
    autoApproval.onAsked = () async => agent = await takeOver(adoption: adoption);

    final result = await service.schedule(
      caller: const SesoriToolCaller(sessionId: "outside"),
      label: "Check CI",
      prompt: "Look at the CI run",
      when: const WakeUpInMinutes(minutes: 5),
      timeZone: null,
      command: "make check",
    );

    final duty = (await allDuties()).single;
    expect(duty.ownerAgentId, agent.id);
    expect(duty.template.command, const WorkCommand(command: "make check", workingDirectory: "/work/app"));
    expect(duty.nextDueAt, DateTime.utc(2026, 12, 19, 10, 5));
    expect(await wakeUps.forSession(sessionId: "outside"), isEmpty);
    expect(
      result,
      isA<WakeUpScheduledAsDuty>().having((set) => set.dutyId, "dutyId", duty.id),
    );
  });

  test("a repeat taken over while its time is being delivered still delivers that time, once", () async {
    final adoption = newService();
    final notices = ScriptedSessionNotices();
    final commands = RecordingScheduledCommands();
    final approvals = AgentApprovalRepository(random: Random(1));
    addTearDown(approvals.dispose);
    final autoApproval = FakeAutoApproval()..yoloSessionIds.add("outside");
    final service = wakeUpServiceWith(
      adoption: adoption,
      notices: notices,
      commands: commands,
      autoApproval: autoApproval,
      approvals: approvals,
    );
    final plain = await addWakeUp(
      sessionId: "outside",
      schedule: const WakeUpSchedule.every(minutes: 60),
      nextDueAt: now,
      label: "Plain",
    );
    final withCommand = await addWakeUp(
      sessionId: "outside",
      schedule: const WakeUpSchedule.every(minutes: 60),
      nextDueAt: now,
      label: "With command",
      command: "make check",
    );
    final turnEnds = Completer<void>();
    notices.turnEnds = turnEnds.future;
    // The takeover lands while the command runs and the plain one waits for
    // the turn to end.
    commands.beforeResult = () => takeOver(adoption: adoption);

    await service.runDue();
    await pumpEventQueue();
    turnEnds.complete();
    await pumpEventQueue();

    expect(commands.runs, hasLength(1));
    expect(
      [for (final sent in notices.sent) sent.notice.summary],
      unorderedEquals(["Wake-up: Plain", "Wake-up: With command"]),
    );
    expect(await wakeUps.exists(id: plain.id), isFalse);
    expect(await wakeUps.exists(id: withCommand.id), isFalse);
    final adopted = await allDuties();
    expect(adopted, hasLength(2));
    for (final duty in adopted) {
      expect(duty.nextDueAt, DateTime.utc(2026, 12, 19, 11), reason: "only later times move to the duty");
    }
  });

  group("a repeat whose command waits for the user's answer when its session is taken over", () {
    late WakeUpAdoptionService adoption;
    late ScriptedSessionNotices notices;
    late RecordingScheduledCommands commands;
    late SessionWakeUpService service;
    late List<AgentApproval> asked;
    late StoredSessionWakeUp wakeUp;
    late SesoriAgent agent;

    setUp(() async {
      adoption = newService();
      notices = ScriptedSessionNotices();
      commands = RecordingScheduledCommands();
      final approvals = AgentApprovalRepository(random: Random(1));
      addTearDown(approvals.dispose);
      asked = [];
      final subscription = approvals.events.listen((event) {
        if (event case AgentApprovalAsked(:final permission)) {
          asked.add(approvals.take(requestId: permission.id, reply: PermissionReply.once) ?? fail("not pending"));
        }
      });
      addTearDown(subscription.cancel);
      // Set under Approve everything, which the session no longer has.
      service = wakeUpServiceWith(
        adoption: adoption,
        notices: notices,
        commands: commands,
        autoApproval: FakeAutoApproval(),
        approvals: approvals,
      );
      wakeUp = await addWakeUp(
        sessionId: "outside",
        schedule: const WakeUpSchedule.every(minutes: 60),
        nextDueAt: now,
        command: "make check",
      );
      await service.runDue();
      await pumpEventQueue();
      expect(asked, hasLength(1), reason: "its 10:00 time asks before the command runs");
      agent = await takeOver(adoption: adoption);
    });

    Future<void> answer({required PermissionReply reply}) async {
      final change = asked.single.change;
      if (change is! WakeUpCommandChange) fail("not a wake-up command: $change");
      await service.applyCommandApproval(change: change, reply: reply);
      await pumpEventQueue();
    }

    test("Reject cancels it, so no duty runs the command", () async {
      await answer(reply: PermissionReply.reject);

      expect(await allDuties(), isEmpty);
      expect(await wakeUps.exists(id: wakeUp.id), isFalse);
      expect(commands.runs, isEmpty);
      expect(notices.sent.single.notice.summary, contains("so it is cancelled"));
    });

    test("Allow runs and delivers its 10:00 time, then it becomes the agent's duty from 11:00", () async {
      await answer(reply: PermissionReply.once);

      expect(commands.runs, hasLength(1));
      expect(notices.sent.single.notice.summary, "Wake-up: Check CI");
      final duty = (await allDuties()).single;
      expect(duty.ownerAgentId, agent.id);
      expect(duty.nextDueAt, DateTime.utc(2026, 12, 19, 11));
      expect(duty.template.command, const WorkCommand(command: "make check", workingDirectory: "/work/app"));
      expect(await wakeUps.exists(id: wakeUp.id), isFalse);
    });
  });

  group("a repeat whose session changes hands while its 10:00 time is under way", () {
    late WakeUpAdoptionService adoption;
    late ScriptedSessionNotices notices;
    late SessionWakeUpService service;

    setUp(() {
      adoption = newService();
      notices = ScriptedSessionNotices();
      final approvals = AgentApprovalRepository(random: Random(1));
      addTearDown(approvals.dispose);
      service = wakeUpServiceWith(
        adoption: adoption,
        notices: notices,
        commands: RecordingScheduledCommands(),
        autoApproval: FakeAutoApproval(),
        approvals: approvals,
      );
    });

    test("taken over while the timer announces its move to 11:00, it still delivers 10:00", () async {
      await addWakeUp(sessionId: "outside", schedule: const WakeUpSchedule.every(minutes: 60), nextDueAt: now);
      arming.onArming = () => takeOver(adoption: adoption);

      await service.runDue();
      await pumpEventQueue();

      expect(notices.sent.single.notice.summary, "Wake-up: Check CI");
      expect((await allDuties()).single.nextDueAt, DateTime.utc(2026, 12, 19, 11));
    });

    test("moved to another session after a takeover, it becomes the agent's duty once delivered", () async {
      await addSession(sessionId: "outside-moved", projectId: "/work/app", worktreePath: null);
      await addWakeUp(sessionId: "outside", schedule: const WakeUpSchedule.every(minutes: 60), nextDueAt: now);
      final turnEnds = Completer<void>();
      notices.turnEnds = turnEnds.future;
      await service.runDue();
      await pumpEventQueue();
      final agent = await takeOver(adoption: adoption);
      await agents.moveSession(
        agent: agent,
        sessionId: "outside-moved",
        pluginId: "fake",
        movedImagePath: ({required path}) => path,
      );
      agents.publishSessionMove(agent: agent, sessionId: "outside-moved");

      turnEnds.complete();
      await pumpEventQueue();

      final duty = (await allDuties()).single;
      expect(duty.ownerAgentId, agent.id);
      expect(duty.nextDueAt, DateTime.utc(2026, 12, 19, 11));
      expect(await wakeUps.forSession(sessionId: "outside-moved"), isEmpty);
    });
  });

  test("an owner retired right before the adoption commits gets no duty, and the wake-up stays", () async {
    final wakeUp = await addWakeUp(sessionId: "docs", schedule: const WakeUpSchedule.once(), nextDueAt: now);
    beforeTransaction = () => agents.retire(agentId: docs.id);

    await newService().adoptPending();

    expect(await allDuties(), isEmpty);
    expect(await wakeUps.exists(id: wakeUp.id), isTrue);
  });

  test("an owner moved to another profile right before the adoption commits gets its duty there", () async {
    final other = await profiles.createProfile(
      name: "Other",
      orchestratorPluginId: "fake",
      orchestratorAccountId: null,
    );
    await addWakeUp(sessionId: "docs", schedule: const WakeUpSchedule.once(), nextDueAt: now);
    beforeTransaction = () => agents.moveToProfile(agentId: docs.id, toProfileId: other.id);

    await newService().adoptPending();

    expect(await allDuties(), isEmpty);
    final duty = (await duties.ofProfile(profileId: other.id)).single;
    expect(duty.ownerAgentId, docs.id);
  });

  test("a repeat due at New York's second 01:20 keeps firing two hours apart in UTC", () async {
    localZone = "America/New_York";
    final dueAt = DateTime.utc(2026, 11, 1, 6, 20);
    now = DateTime.utc(2026, 11, 1, 6);
    await addWakeUp(sessionId: "docs", schedule: const WakeUpSchedule.every(minutes: 120), nextDueAt: dueAt);

    await newService().adoptPending();

    final duty = (await allDuties()).single;
    expect(duty.nextDueAt, dueAt);
    final cadence = duty.cadence;
    if (cadence is! DutyCadenceScheduled) fail("not scheduled: $cadence");
    expect(
      const ScheduledTaskOccurrenceCalculator().nextDueAfterRun(
        schedule: cadence.schedule,
        timeZone: cadence.timeZone,
        now: dueAt,
      ),
      DateTime.utc(2026, 11, 1, 8, 20),
    );
  });

  test("a command approval the user gives after a takeover lands as the new agent's duty, run at most once", () async {
    final notices = ScriptedSessionNotices();
    final commands = RecordingScheduledCommands();
    final approvals = AgentApprovalRepository(random: Random(1));
    addTearDown(approvals.dispose);
    final asked = <AgentApproval>[];
    final subscription = approvals.events.listen((event) {
      if (event case AgentApprovalAsked(:final permission)) {
        asked.add(approvals.take(requestId: permission.id, reply: PermissionReply.once) ?? fail("not pending"));
      }
    });
    addTearDown(subscription.cancel);
    final adoption = newService();
    SessionWakeUpService wakeUpService() => SessionWakeUpService(
      wakeUps: wakeUps,
      sessions: sessions,
      agents: agents,
      calculator: const ScheduledTaskOccurrenceCalculator(),
      notices: notices,
      keptNotices: testKeptNotices(notices: notices, database: db),
      descriptions: const SessionWakeUpDescriptionBuilder(),
      autoApproval: FakeAutoApproval(),
      approvals: approvals,
      commandDescriptions: const WakeUpCommandDescriptionBuilder(),
      commands: commands,
      mutations: arming,
      adoption: adoption,
      inFlight: inFlight,
      localTimeZone: () => _zone,
      clock: Clock(() => now),
    );
    final service = wakeUpService();

    // An outside session outside Approve everything asks for a command
    // wake-up, and the user has not answered when Sesori takes it over.
    final requested = await service.schedule(
      caller: const SesoriToolCaller(sessionId: "outside"),
      label: "Check CI",
      prompt: "Look at the CI run",
      when: const WakeUpInMinutes(minutes: 5),
      timeZone: null,
      command: "make check",
    );
    expect(requested, isA<WakeUpAwaitingApproval>());
    await pumpEventQueue();
    final (:agent, alongside: _) = await agents.adoptSession(
      profileId: profileId,
      name: "Outside",
      label: null,
      sessionId: "outside",
      pluginId: "fake",
      alongside: (_) async {},
    );
    await adoption.adoptSession(sessionId: "outside");
    expect(await allDuties(), isEmpty, reason: "nothing is stored until the user answers");

    final change = asked.single.change;
    if (change is! WakeUpCommandChange) fail("not a wake-up command: $change");
    await service.applyCommandApproval(change: change, reply: PermissionReply.once);
    await pumpEventQueue();

    final duty = (await allDuties()).single;
    expect(duty.ownerAgentId, agent.id, reason: "the duty is the new agent's, not Sesori's");
    expect(duty.profileId, profileId);
    expect(duty.nextDueAt, DateTime.utc(2026, 12, 19, 10, 5));
    expect(duty.template.command, const WorkCommand(command: "make check", workingDirectory: "/work/app"));
    expect(await wakeUps.forSession(sessionId: "outside"), isEmpty);
    final told = notices.sent.single;
    expect(told.sessionId, "outside");
    expect(told.notice.guidance, contains("duty ${duty.id}"));

    // The wake-up timer has nothing left to fire, after a restart too, and a
    // second adoption makes no second duty: the duty's own claim runs the
    // command, at most once per time.
    now = now.add(const Duration(minutes: 10));
    await service.runDue();
    await wakeUpService().runDue();
    await newService().adoptPending();
    await pumpEventQueue();
    expect(commands.runs, isEmpty);
    expect(notices.sent, hasLength(1));
    expect(await allDuties(), hasLength(1));
  });
}

/// Approvals that let every session through, and take the session over
/// while the first one is asked.
class _TakeoverWhileAsked() implements PermissionAutoApprovalService {
  Future<void> Function()? onAsked;

  @override
  Future<bool> isYolo({required String sessionId}) async {
    final takeOver = onAsked;
    onAsked = null;
    await takeOver?.call();
    return true;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

/// [inner], running [before] at the start of each transaction.
class _HookedDuties({required final DutyRepository inner, required final Future<void> Function() before})
    implements DutyRepository {
  @override
  Future<T> transaction<T>({required Future<T> Function() action}) async {
    await before();
    return await inner.transaction(action: action);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => Function.apply(
    switch (invocation.memberName) {
      #create => inner.create,
      #ofProfile => inner.ofProfile,
      _ => throw UnimplementedError("${invocation.memberName}"),
    },
    invocation.positionalArguments,
    invocation.namedArguments,
  );
}

/// Records each session whose arming was announced, and runs [onArming]
/// once, during the first announcement after it is set.
class _HookedArming() implements SessionMutationDispatcher {
  final List<String> armedSessionIds = [];
  Future<void> Function()? onArming;

  @override
  Future<void> armingUpdated({required String sessionId}) async {
    armedSessionIds.add(sessionId);
    final hook = onArming;
    onArming = null;
    await hook?.call();
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
