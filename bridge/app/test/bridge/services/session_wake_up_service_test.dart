import "dart:async";
import "dart:math";

import "package:clock/clock.dart";
import "package:sesori_bridge/src/api/database/daos/session_wake_up_dao.dart";
import "package:sesori_bridge/src/api/database/database.dart";
import "package:sesori_bridge/src/repositories/agent_approval_repository.dart";
import "package:sesori_bridge/src/repositories/models/agent_approval.dart";
import "package:sesori_bridge/src/repositories/models/agent_approval_change.dart";
import "package:sesori_bridge/src/repositories/models/session_notice.dart";
import "package:sesori_bridge/src/repositories/models/session_wake_up.dart";
import "package:sesori_bridge/src/repositories/session_repository.dart";
import "package:sesori_bridge/src/repositories/session_unseen_calculator.dart";
import "package:sesori_bridge/src/repositories/session_wake_up_repository.dart";
import "package:sesori_bridge/src/repositories/trackers/wake_up_in_flight_tracker.dart";
import "package:sesori_bridge/src/services/scheduled_task_occurrence_calculator.dart";
import "package:sesori_bridge/src/services/session_notice_service.dart";
import "package:sesori_bridge/src/services/session_wake_up_description_builder.dart";
import "package:sesori_bridge/src/services/session_wake_up_service.dart";
import "package:sesori_bridge/src/services/wake_up_adoption_service.dart";
import "package:sesori_bridge/src/services/wake_up_command_description_builder.dart";
import "package:sesori_shared/sesori_shared.dart";
import "package:sesori_tool_interface/sesori_tool_interface.dart" show SesoriToolCaller;
import "package:test/test.dart";
import "package:timezone/data/latest_all.dart" as tz_data;

import "../../helpers/arming_test_support.dart";
import "../../helpers/fakes/fake_bridge_plugin.dart";
import "../../helpers/fakes/wake_up_command_fakes.dart";
import "../../helpers/kept_notice_test_support.dart";
import "../../helpers/sesori_roster_test_support.dart";
import "../../helpers/stored_as_plain_notices.dart";
import "../../helpers/test_database.dart";

const _caller = SesoriToolCaller(sessionId: "s1");

void main() {
  late AppDatabase db;
  late SessionRepository sessions;
  late SessionWakeUpRepository wakeUps;
  late _Notices notices;
  late FakeAutoApproval autoApproval;
  late AgentApprovalRepository approvals;
  late List<AgentApproval> asked;
  late RecordingScheduledCommands commands;
  late RecordingArmingMutations mutations;
  late RetiredSessionAgents agents;
  late DateTime now;

  setUpAll(tz_data.initializeTimeZones);

  SessionWakeUpService buildService({String? Function()? localTimeZone}) => SessionWakeUpService(
    mutations: mutations,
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
    adoption: const _UnusedAdoption(),
    inFlight: WakeUpInFlightTracker(),
    localTimeZone: localTimeZone ?? () => "Europe/Bucharest",
    clock: Clock(() => now),
  );

  setUp(() async {
    db = createTestDatabase();
    addTearDown(db.close);
    sessions = singlePluginSessionRepository(
      plugin: FakeBridgePlugin(),
      sessionDao: db.sessionDao,
      projectsDao: db.projectsDao,
      unseenCalculator: const SessionUnseenCalculator(),
    );
    wakeUps = SessionWakeUpRepository(dao: SessionWakeUpDao(database: db));
    agents = RetiredSessionAgents();
    notices = _Notices();
    autoApproval = FakeAutoApproval();
    approvals = AgentApprovalRepository(random: Random(1));
    addTearDown(approvals.dispose);
    asked = [];
    final subscription = approvals.events.listen((event) {
      if (event case AgentApprovalAsked(:final permission)) {
        // Takes the approval as the reply handler would, keeping it to answer.
        asked.add(approvals.take(requestId: permission.id, reply: PermissionReply.once) ?? fail("not pending"));
      }
    });
    addTearDown(subscription.cancel);
    commands = RecordingScheduledCommands();
    mutations = RecordingArmingMutations();
    now = DateTime.utc(2026, 11, 15, 10);
    await insertTestSession(
      db: db,
      sessionId: "s1",
      backendSessionId: "backend-s1",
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

  Future<StoredSessionWakeUp> schedule({
    required SessionWakeUpService service,
    required WakeUpRequestedTime when,
    String? command,
  }) async {
    final result = await service.schedule(
      caller: _caller,
      label: "Check",
      prompt: "Look at CI",
      when: when,
      timeZone: null,
      command: command,
    );
    return switch (result) {
      WakeUpScheduled(:final wakeUp) => wakeUp,
      WakeUpAwaitingApproval() => fail("awaits approval"),
      WakeUpScheduledAsDuty() => fail("set as a duty"),
      WakeUpRefused(:final reason) => fail("refused: $reason"),
    };
  }

  test("a due one-shot is sent with the derived timing and removed by its claim", () async {
    final service = buildService();
    final wakeUp = await schedule(service: service, when: const WakeUpInMinutes(minutes: 5));

    await service.runDue();
    await pumpEventQueue();
    expect(notices.sent, isEmpty);

    now = now.add(const Duration(minutes: 5));
    await service.runDue();
    await pumpEventQueue();

    final sent = notices.sent.single;
    expect(sent.sessionId, "s1");
    expect(sent.timing, SessionNoticeTiming.derived);
    expect(sent.notice.summary, "Wake-up: Check");
    expect(sent.notice.guidance, contains("It does not repeat."));
    expect(sent.notice.guidance, endsWith("Your prompt:\nLook at CI"));
    expect(sent.notice.guidance, isNot(contains("late")));
    expect(await wakeUps.exists(id: wakeUp.id), isFalse);
  });

  test("a one-shot waiting while its agent moves session is sent to the new session, not the old one", () async {
    final service = buildService();
    final wakeUp = await schedule(service: service, when: const WakeUpInMinutes(minutes: 5));
    now = now.add(const Duration(minutes: 5));
    final gate = notices.gate = Completer<void>();
    await service.runDue();

    await insertTestSession(
      db: db,
      sessionId: "s2",
      backendSessionId: "backend-s2",
      pluginId: "fake",
      projectId: "/repo",
      isDedicated: false,
      createdAt: 2,
      worktreePath: null,
      baseBranch: null,
      baseCommit: null,
      agent: null,
      agentModel: null,
    );
    // The agent's harness move takes its wake-ups to its new session.
    await db.customStatement("UPDATE session_wake_ups SET session_id = 's2' WHERE id = ?", [wakeUp.id]);
    gate.complete();
    await pumpEventQueue();
    expect(notices.sent, isEmpty);
    expect(notices.outcomes, [SessionNoticeOutcome.nothingToSend]);

    await service.runDue();
    await pumpEventQueue();
    expect(notices.sent.single.sessionId, "s2");
    expect(await wakeUps.exists(id: wakeUp.id), isFalse);
  });

  test("the timer leaves a wake-up of Sesori's sessions due and unclaimed, for the adoption", () async {
    autoApproval.yoloSessionIds.add("s1");
    final service = buildService();
    final once = await schedule(service: service, when: const WakeUpInMinutes(minutes: 5), command: "make check");
    final repeating = await schedule(service: service, when: const WakeUpEveryMinutes(minutes: 10));
    // The session is taken over, or the bridge restarts before the adoption.
    agents.pivotSessionIds.add("s1");
    mutations.armedSessionIds.clear();

    now = now.add(const Duration(minutes: 30));
    await buildService().runDue();
    await pumpEventQueue();

    expect(commands.runs, isEmpty);
    expect(notices.sent, isEmpty);
    expect(mutations.armedSessionIds, isEmpty);
    expect(await wakeUps.exists(id: once.id), isTrue);
    final kept = (await wakeUps.forSession(sessionId: "s1")).firstWhere((wakeUp) => wakeUp.id == repeating.id);
    expect(kept.nextDueAt, repeating.nextDueAt, reason: "not moved on past the time the adoption reads");
  });

  test("a session of Sesori's is refused a wake-up and pointed at duties", () async {
    agents.pivotSessionIds.add("s1");
    final result = await buildService().schedule(
      caller: _caller,
      label: "Check",
      prompt: "Look at CI",
      when: const WakeUpInMinutes(minutes: 5),
      timeZone: null,
      command: null,
    );

    expect(result, isA<WakeUpRefused>().having((refused) => refused.reason, "reason", WakeUpRefusal.sesoriSession));
    expect(await wakeUps.forSession(sessionId: "s1"), isEmpty);
  });

  test("scheduling, firing, advancing and cancelling each announce the session's arming", () async {
    final service = buildService();
    await schedule(service: service, when: const WakeUpInMinutes(minutes: 5));
    expect(mutations.armedSessionIds, ["s1"]);

    final repeating = await schedule(service: service, when: const WakeUpEveryMinutes(minutes: 10));
    mutations.armedSessionIds.clear();
    now = now.add(const Duration(minutes: 10));
    await service.runDue();
    await pumpEventQueue();
    // The repeating one advanced, then each delivery settled.
    expect(mutations.armedSessionIds, ["s1", "s1", "s1"]);

    mutations.armedSessionIds.clear();
    await service.cancel(sessionId: "s1", wakeUpId: repeating.id);
    expect(mutations.armedSessionIds, ["s1"]);
  });

  test("a repeating wake-up moves past the times it missed and fires once", () async {
    final service = buildService();
    final wakeUp = await schedule(service: service, when: const WakeUpEveryMinutes(minutes: 10));

    // Three times passed while the bridge was off.
    now = now.add(const Duration(minutes: 35));
    await service.runDue();
    await pumpEventQueue();

    expect(notices.sent, hasLength(1));
    expect(notices.sent.single.notice.guidance, contains("25 minutes late"));
    expect(notices.sent.single.notice.guidance, contains("cancel_wakeup with wakeup_id ${wakeUp.id}"));
    final stored = (await wakeUps.forSession(sessionId: "s1")).single;
    expect(stored.nextDueAt, DateTime.utc(2026, 11, 15, 10, 40));
  });

  test("an occurrence is skipped while the previous one still waits for the turn", () async {
    final service = buildService();
    await schedule(service: service, when: const WakeUpEveryMinutes(minutes: 1));
    notices.gate = Completer<void>();

    now = now.add(const Duration(minutes: 1));
    await service.runDue();
    now = now.add(const Duration(minutes: 1));
    await service.runDue();
    notices.gate?.complete();
    await pumpEventQueue();

    expect(notices.sent, hasLength(1));
  });

  test("a cancel while the delivery waits sends nothing", () async {
    final service = buildService();
    final wakeUp = await schedule(service: service, when: const WakeUpInMinutes(minutes: 1));
    notices.gate = Completer<void>();
    now = now.add(const Duration(minutes: 1));
    await service.runDue();
    await pumpEventQueue();

    expect(await service.cancel(sessionId: _caller.sessionId, wakeUpId: wakeUp.id), WakeUpCancelResult.cancelled);
    notices.gate?.complete();
    await pumpEventQueue();

    expect(notices.sent, isEmpty);
    expect(notices.outcomes, [SessionNoticeOutcome.nothingToSend]);
  });

  test("a one-shot whose delivery a shutdown dropped fires again after a restart", () async {
    final first = buildService();
    final wakeUp = await schedule(service: first, when: const WakeUpInMinutes(minutes: 1));
    notices.outcomeBeforeBuild = SessionNoticeOutcome.dropped;
    now = now.add(const Duration(minutes: 1));
    await first.runDue();
    await pumpEventQueue();
    expect(await wakeUps.exists(id: wakeUp.id), isTrue);

    notices.outcomeBeforeBuild = null;
    await buildService().runDue();
    await pumpEventQueue();

    expect(notices.sent, hasLength(1));
    expect(await wakeUps.exists(id: wakeUp.id), isFalse);
  });

  test("a one-shot whose send the harness defers stays stored until it is really sent", () async {
    final service = buildService();
    final wakeUp = await schedule(service: service, when: const WakeUpInMinutes(minutes: 1));
    notices.deferrals = 1;
    now = now.add(const Duration(minutes: 1));

    await service.runDue();
    await pumpEventQueue();

    expect(notices.sent, hasLength(1));
    expect(await wakeUps.exists(id: wakeUp.id), isFalse);
  });

  test("a one-shot deferred and then dropped by a shutdown fires again after a restart", () async {
    final wakeUp = await schedule(service: buildService(), when: const WakeUpInMinutes(minutes: 1));
    notices
      ..deferrals = 1
      ..dropAfterDeferral = true;
    now = now.add(const Duration(minutes: 1));
    await buildService().runDue();
    await pumpEventQueue();
    expect(await wakeUps.exists(id: wakeUp.id), isTrue);

    notices.dropAfterDeferral = false;
    await buildService().runDue();
    await pumpEventQueue();

    expect(notices.sent, hasLength(1));
    expect(await wakeUps.exists(id: wakeUp.id), isFalse);
  });

  test("an archived session's wake-up is removed, a repeating one included", () async {
    final service = buildService();
    final wakeUp = await schedule(service: service, when: const WakeUpEveryMinutes(minutes: 5));
    notices.outcomeBeforeBuild = SessionNoticeOutcome.skippedInactive;
    now = now.add(const Duration(minutes: 5));

    await service.runDue();
    await pumpEventQueue();

    expect(await wakeUps.exists(id: wakeUp.id), isFalse);
  });

  test("deleting the session deletes its wake-ups", () async {
    final service = buildService();
    final wakeUp = await schedule(service: service, when: const WakeUpInMinutes(minutes: 5));

    await db.sessionDao.deleteSession(sessionId: "s1");

    expect(await wakeUps.exists(id: wakeUp.id), isFalse);
  });

  test("a daily wake-up keeps its local time across a daylight-saving change", () async {
    final service = buildService();
    // 09:00 in Bucharest is 06:00 UTC before 25 October 2026 and 07:00 after.
    now = DateTime.utc(2026, 10, 24, 5);
    final wakeUp = await schedule(
      service: service,
      when: const WakeUpOnSchedule(schedule: TaskSchedule.daily(time: TaskTimeOfDay(hour: 9, minute: 0))),
    );
    expect(wakeUp.nextDueAt, DateTime.utc(2026, 10, 24, 6));

    now = DateTime.utc(2026, 10, 24, 6);
    await service.runDue();
    await pumpEventQueue();

    expect(notices.sent, hasLength(1));
    expect((await wakeUps.forSession(sessionId: "s1")).single.nextDueAt, DateTime.utc(2026, 10, 25, 7));
  });

  test("a calendar wake-up is refused when the bridge cannot tell its zone", () async {
    final service = buildService(localTimeZone: () => null);

    final result = await service.schedule(
      caller: _caller,
      label: "Standup",
      prompt: "Summarize",
      when: const WakeUpOnSchedule(schedule: TaskSchedule.daily(time: TaskTimeOfDay(hour: 9, minute: 0))),
      timeZone: null,
      command: null,
    );

    expect(result, isA<WakeUpRefused>().having((refused) => refused.reason, "reason", WakeUpRefusal.timeZoneNeeded));
  });

  group("a wake-up with a command", () {
    WakeUpCommandChange askedCommand() => switch (asked.single.change) {
      final WakeUpCommandChange change => change,
      final other => fail("asked for $other"),
    };

    test("is stored at once while the session approves everything, and runs before its prompt", () async {
      autoApproval.yoloSessionIds.add("s1");
      final service = buildService();
      final wakeUp = await schedule(service: service, when: const WakeUpInMinutes(minutes: 5), command: "make check");
      expect(wakeUp.command?.approval, WakeUpCommandApproval.byMode);
      expect(asked, isEmpty);

      // The one-shot's row is gone while its command runs.
      bool? existedDuringCommand;
      commands.beforeResult = () async => existedDuringCommand = await wakeUps.exists(id: wakeUp.id);
      now = now.add(const Duration(minutes: 5));
      await service.runDue();
      await pumpEventQueue();

      expect(commands.runs.single, (outputKey: "s1", command: "make check", workingDirectory: "/repo"));
      expect(existedDuringCommand, isFalse);
      final guidance = notices.sent.single.notice.guidance;
      expect(guidance, contains("Before this message, Sesori ran your command in /repo:"));
      expect(guidance, contains("command exited 0"));
    });

    test("outside Approve everything waits for the user's Allow, its first time counted from it", () async {
      final service = buildService();
      final result = await service.schedule(
        caller: _caller,
        label: "Check",
        prompt: "Look at CI",
        when: const WakeUpInMinutes(minutes: 5),
        timeZone: null,
        command: "make check",
      );
      expect(result, isA<WakeUpAwaitingApproval>());
      await pumpEventQueue();
      expect(await wakeUps.forSession(sessionId: "s1"), isEmpty);
      final change = askedCommand();
      expect(change, isA<ScheduleCommandWakeUp>());
      expect(asked.single.description, contains("make check"));

      now = now.add(const Duration(minutes: 3));
      await service.applyCommandApproval(change: change, reply: PermissionReply.once);
      await pumpEventQueue();

      final stored = (await wakeUps.forSession(sessionId: "s1")).single;
      expect(stored.command?.command, "make check");
      expect(stored.command?.approval, WakeUpCommandApproval.allowed);
      expect(stored.nextDueAt, DateTime.utc(2026, 11, 15, 10, 8));
      expect(notices.sent.single.notice.summary, contains("You allowed the wake-up"));
    });

    test("allowed after its agent was retired is not stored and runs nothing", () async {
      final service = buildService();
      await service.schedule(
        caller: _caller,
        label: "Check",
        prompt: "Look at CI",
        when: const WakeUpInMinutes(minutes: 5),
        timeZone: null,
        command: "make check",
      );
      await pumpEventQueue();
      agents.retiredSessionIds.add("s1");

      await service.applyCommandApproval(change: askedCommand(), reply: PermissionReply.once);
      now = now.add(const Duration(minutes: 5));
      await service.runDue();
      await pumpEventQueue();

      expect(await wakeUps.forSession(sessionId: "s1"), isEmpty);
      expect(commands.runs, isEmpty);
    });

    test("from a sub-agent asks unless Approve everything covers it as well as its root", () async {
      await insertTestSession(
        db: db,
        sessionId: "s2",
        backendSessionId: "backend-s2",
        pluginId: "fake",
        projectId: "/repo",
        isDedicated: false,
        createdAt: 2,
        worktreePath: null,
        baseBranch: null,
        baseCommit: null,
        agent: null,
        agentModel: null,
      );
      await db.sessionDao.setParentSessionId(sessionId: "s2", parentSessionId: "s1");
      autoApproval.yoloSessionIds.add("s1");
      final service = buildService();

      final result = await service.schedule(
        caller: const SesoriToolCaller(sessionId: "s2"),
        label: "Check",
        prompt: "Look at CI",
        when: const WakeUpInMinutes(minutes: 5),
        timeZone: null,
        command: "make check",
      );
      await pumpEventQueue();

      expect(result, isA<WakeUpAwaitingApproval>());
      expect(asked.single.displaySessionId, "s1");
      expect(await wakeUps.forSession(sessionId: "s1"), isEmpty);
    });

    test("that the user rejects is not stored, and the session hears it", () async {
      final service = buildService();
      await service.schedule(
        caller: _caller,
        label: "Check",
        prompt: "Look at CI",
        when: const WakeUpInMinutes(minutes: 5),
        timeZone: null,
        command: "make check",
      );
      await pumpEventQueue();

      await service.applyCommandApproval(
        change: askedCommand(),
        reply: PermissionReply.reject,
      );
      await pumpEventQueue();

      expect(await wakeUps.forSession(sessionId: "s1"), isEmpty);
      expect(notices.sent.single.notice.summary, contains("didn’t allow"));
    });

    group("set under Approve everything, once the session left it", () {
      late SessionWakeUpService service;
      late StoredSessionWakeUp wakeUp;
      late _FlakyWakeUps flaky;

      setUp(() async {
        wakeUps = flaky = _FlakyWakeUps(inner: wakeUps);
        autoApproval.yoloSessionIds.add("s1");
        service = buildService();
        wakeUp = await schedule(service: service, when: const WakeUpEveryMinutes(minutes: 5), command: "make check");
        autoApproval.yoloSessionIds.clear();
        now = now.add(const Duration(minutes: 5));
        await service.runDue();
        await pumpEventQueue();
      });

      test("asks before the command runs and skips later times meanwhile", () async {
        expect(commands.runs, isEmpty);
        expect(notices.sent, isEmpty);
        expect(
          askedCommand(),
          isA<ConfirmByModeCommand>().having((change) => change.wakeUp.id, "wakeUp.id", wakeUp.id),
        );

        now = now.add(const Duration(minutes: 5));
        await service.runDue();
        await pumpEventQueue();
        expect(asked, hasLength(1));
      });

      test("an Allow whose write fails frees it, so its next time asks again", () async {
        flaky.failMarkAllowed = true;
        await expectLater(
          service.applyCommandApproval(change: askedCommand(), reply: PermissionReply.once),
          throwsA(isA<StateError>()),
        );
        flaky.failMarkAllowed = false;

        now = now.add(const Duration(minutes: 5));
        await service.runDue();
        await pumpEventQueue();
        expect(asked, hasLength(2));
        expect(commands.runs, isEmpty);
      });

      test("an Allow runs it now and later times run without asking", () async {
        await service.applyCommandApproval(
          change: askedCommand(),
          reply: PermissionReply.once,
        );
        await pumpEventQueue();
        expect(commands.runs, hasLength(1));
        expect(notices.sent, hasLength(1));
        expect((await wakeUps.forSession(sessionId: "s1")).single.command?.approval, WakeUpCommandApproval.allowed);

        now = now.add(const Duration(minutes: 5));
        await service.runDue();
        await pumpEventQueue();
        expect(commands.runs, hasLength(2));
        expect(asked, hasLength(1));
      });

      test("a Reject cancels the wake-up and tells the session", () async {
        await service.applyCommandApproval(
          change: askedCommand(),
          reply: PermissionReply.reject,
        );
        await pumpEventQueue();

        expect(commands.runs, isEmpty);
        expect(await wakeUps.exists(id: wakeUp.id), isFalse);
        expect(notices.sent.single.notice.summary, contains("so it is cancelled"));
      });
    });

    test("of an archived session is removed without running its command", () async {
      autoApproval.yoloSessionIds.add("s1");
      final service = buildService();
      final wakeUp = await schedule(
        service: service,
        when: const WakeUpEveryMinutes(minutes: 5),
        command: "make check",
      );
      await db.sessionDao.setArchived(sessionId: "s1", archivedAt: 2, updatedAt: 2, projectionUpdatedAt: 2);
      now = now.add(const Duration(minutes: 5));

      await service.runDue();
      await pumpEventQueue();

      expect(commands.runs, isEmpty);
      expect(notices.sent, isEmpty);
      expect(await wakeUps.exists(id: wakeUp.id), isFalse);
    });

    group("a one-shot whose notice is dropped", () {
      late SessionWakeUpService service;
      late StoredSessionWakeUp wakeUp;

      Future<void> tick() async {
        now = now.add(const Duration(seconds: 30));
        await service.runDue();
        await pumpEventQueue();
      }

      setUp(() async {
        autoApproval.yoloSessionIds.add("s1");
        service = buildService();
        wakeUp = await schedule(service: service, when: const WakeUpInMinutes(minutes: 5), command: "make check");
        notices.outcomeBeforeBuild = SessionNoticeOutcome.dropped;
        now = now.add(const Duration(minutes: 5));
        await tick();
      });

      test("is sent once the harness starts again, its command run once", () async {
        await tick();
        expect(notices.outcomes, [SessionNoticeOutcome.dropped, SessionNoticeOutcome.dropped]);
        expect(notices.sent, isEmpty);

        notices.outcomeBeforeBuild = null;
        // A retry still waiting for the turn is not joined by another one.
        final gate = notices.gate = Completer<void>();
        await tick();
        await tick();
        gate.complete();
        await pumpEventQueue();
        await tick();

        expect(notices.sent.single.notice.guidance, contains("command exited 0"));
        expect(commands.runs, hasLength(1));
      });

      test("is not sent after a cancel", () async {
        notices.outcomeBeforeBuild = null;
        final gate = notices.gate = Completer<void>();
        await tick();

        expect(await service.cancel(sessionId: "s1", wakeUpId: wakeUp.id), WakeUpCancelResult.cancelled);
        gate.complete();
        await pumpEventQueue();
        await tick();

        expect(notices.sent, isEmpty);
        expect(await service.cancel(sessionId: "s1", wakeUpId: wakeUp.id), WakeUpCancelResult.notFound);
      });

      test("is not tried again once its session is archived", () async {
        notices.outcomeBeforeBuild = SessionNoticeOutcome.skippedInactive;
        await tick();
        await tick();

        expect(notices.outcomes, [SessionNoticeOutcome.dropped, SessionNoticeOutcome.skippedInactive]);
      });
    });

    test("a repeating one moves to its next time before its command runs", () async {
      autoApproval.yoloSessionIds.add("s1");
      final service = buildService();
      final wakeUp = await schedule(
        service: service,
        when: const WakeUpEveryMinutes(minutes: 5),
        command: "make check",
      );
      DateTime? dueDuringCommand;
      commands.beforeResult = () async =>
          dueDuringCommand = (await wakeUps.forSession(sessionId: "s1")).single.nextDueAt;
      now = now.add(const Duration(minutes: 5));

      await service.runDue();
      await pumpEventQueue();

      expect(dueDuringCommand, wakeUp.nextDueAt.add(const Duration(minutes: 5)));
    });
  });
}

/// Records the notices it sends. While [gate] is open, deliveries wait for
/// the turn to end; [outcomeBeforeBuild] ends a delivery before its build.
class _Notices() with StoredAsPlainNotices implements SessionNoticeService {
  final List<({String sessionId, SessionNotice notice, SessionNoticeTiming timing})> sent = [];
  final List<SessionNoticeOutcome> outcomes = [];
  Completer<void>? gate;
  SessionNoticeOutcome? outcomeBeforeBuild;

  /// How many built sends the harness defers next, as the real service then
  /// builds again at the session's idle.
  int deferrals = 0;

  /// Ends a delivery after its deferrals as a bridge shutdown does.
  bool dropAfterDeferral = false;

  @override
  Future<SessionNoticeOutcome> deliver({
    required String sessionId,
    required SessionNoticeTiming timing,
    required FutureOr<SessionNotice?> Function() build,
    required Future<void> Function()? onSent,
  }) async {
    await gate?.future;
    if (outcomeBeforeBuild case final early?) {
      outcomes.add(early);
      return early;
    }
    while (true) {
      final notice = await build();
      if (notice == null) {
        outcomes.add(SessionNoticeOutcome.nothingToSend);
        return SessionNoticeOutcome.nothingToSend;
      }
      if (deferrals > 0) {
        deferrals--;
        if (deferrals == 0 && dropAfterDeferral) {
          outcomes.add(SessionNoticeOutcome.dropped);
          return SessionNoticeOutcome.dropped;
        }
        continue;
      }
      outcomes.add(SessionNoticeOutcome.sent);
      sent.add((sessionId: sessionId, notice: notice, timing: timing));
      await onSent?.call();
      return SessionNoticeOutcome.sent;
    }
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

/// No session here is Sesori's when a command is allowed, so nothing is
/// adopted.
class const _UnusedAdoption() implements WakeUpAdoptionService {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

/// [inner], whose next write of an allowed command fails while
/// [failMarkAllowed].
class _FlakyWakeUps({required final SessionWakeUpRepository inner}) implements SessionWakeUpRepository {
  bool failMarkAllowed = false;

  @override
  Future<bool> markCommandAllowed({required String id}) async {
    if (failMarkAllowed) throw StateError("disk I/O error");
    return await inner.markCommandAllowed(id: id);
  }

  @override
  Future<StoredSessionWakeUp> add({
    required String sessionId,
    required String label,
    required String prompt,
    required WakeUpCommand? command,
    required WakeUpSchedule schedule,
    required DateTime nextDueAt,
    required DateTime createdAt,
  }) => inner.add(
    sessionId: sessionId,
    label: label,
    prompt: prompt,
    command: command,
    schedule: schedule,
    nextDueAt: nextDueAt,
    createdAt: createdAt,
  );

  @override
  Future<List<StoredSessionWakeUp>> forSession({required String sessionId}) => inner.forSession(sessionId: sessionId);

  @override
  Future<List<StoredSessionWakeUp>> due({required DateTime now}) => inner.due(now: now);

  @override
  Future<StoredSessionWakeUp?> get({required String id}) => inner.get(id: id);

  @override
  Future<bool> exists({required String id}) => inner.exists(id: id);

  @override
  Future<bool> existsInSession({required String id, required String sessionId}) =>
      inner.existsInSession(id: id, sessionId: sessionId);

  @override
  Future<bool> remove({required String id}) => inner.remove(id: id);

  @override
  Future<bool> removeFromSession({required String id, required String sessionId}) =>
      inner.removeFromSession(id: id, sessionId: sessionId);

  @override
  Future<void> setNextDueAt({required String id, required DateTime nextDueAt}) =>
      inner.setNextDueAt(id: id, nextDueAt: nextDueAt);

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
