import "dart:async";

import "package:clock/clock.dart";
import "package:fake_async/fake_async.dart";
import "package:sesori_bridge/src/api/database/daos/sesori_tool_record_dao.dart";
import "package:sesori_bridge/src/api/database/database.dart";
import "package:sesori_bridge/src/listeners/unreachable_agent_listener.dart";
import "package:sesori_bridge/src/push/push_dispatcher.dart";
import "package:sesori_bridge/src/push/push_send_outcome.dart";
import "package:sesori_bridge/src/repositories/agent_outage_repository.dart";
import "package:sesori_bridge/src/repositories/models/agent_outage.dart";
import "package:sesori_bridge/src/repositories/models/harness_start_blocker.dart";
import "package:sesori_bridge/src/repositories/models/normalized_bridge_event.dart";
import "package:sesori_bridge/src/repositories/models/sesori_agent.dart";
import "package:sesori_bridge/src/repositories/models/session_notice.dart";
import "package:sesori_bridge/src/repositories/models/session_quietness.dart";
import "package:sesori_bridge/src/repositories/models/work_item.dart";
import "package:sesori_bridge/src/repositories/sesori_agent_repository.dart";
import "package:sesori_bridge/src/repositories/sesori_message_repository.dart";
import "package:sesori_bridge/src/repositories/session_repository.dart";
import "package:sesori_bridge/src/repositories/work_list_repository.dart";
import "package:sesori_bridge/src/services/plugin_lifecycle_service.dart";
import "package:sesori_bridge/src/services/session_event_dispatcher.dart";
import "package:sesori_bridge/src/services/session_notice_service.dart";
import "package:sesori_bridge/src/services/unreachable_agent_service.dart";
import "package:sesori_bridge/src/services/unreachable_sesori_service.dart";
import "package:sesori_plugin_interface/sesori_plugin_interface.dart" show BridgeSseSessionSignInFailed;
import "package:sesori_shared/sesori_shared.dart";
import "package:test/test.dart";

import "../helpers/scripted_session_notices.dart";
import "../helpers/sesori_roster_test_support.dart";
import "../helpers/test_database.dart";

const _message = SessionNotice(
  summary: "The secret text.",
  guidance: "",
  reference: null,
  detail: SesoriNotice.agentMessage(
    messageIds: ["msg-1"],
    agentId: "agent-1",
    agentName: "SEO",
    direction: SesoriMessageDirection.toAgent,
  ),
);

SessionNotice _dutyNotice({required WorkItem item}) => DutySessionNotice(
  summary: "",
  guidance: "",
  reference: null,
  detail: SesoriNotice.dutyFired(dutyName: "Nightly", itemName: item.name, subtaskCount: 0),
  itemId: item.id,
);

const _report = NamedSessionNotice(
  summary: "",
  guidance: "",
  reference: null,
  detail: null,
  waitingAs: "octo/app#12 (PR report)",
);

const _goesOut = "They go out once it works again; don't resend them. Tell the user what to fix, or move the work.";
const _needsMessage =
    "Tell the user what to fix, or move the work. Once the cause is fixed, send SEO one short message; the waiting "
    "ones go out with it. Don't resend them.";

void main() {
  late AppDatabase db;
  late SesoriAgentRepository agents;
  late SesoriMessageRepository messages;
  late WorkListRepository work;
  late WorkItem audit;
  late SesoriAgent seo;
  late String messageId;
  late _Sessions sessions;
  late _Plugins plugins;
  late ScriptedSessionNotices notices;
  late _Outages outages;
  late _Push push;

  Future<WorkItem> addDutyItem({required String name}) => work.add(
    sessionId: "seo",
    draft: WorkItemDraft(
      name: name,
      summary: null,
      details: null,
      subtasks: const [],
      dutyId: "duty-1",
      inboxItemId: null,
    ),
    now: clock.now(),
  );

  setUp(() async {
    db = createTestDatabase();
    addTearDown(db.close);
    final profiles = await loadTestSesoriProfiles(database: db);
    agents = await loadTestSesoriAgents(database: db);
    messages = SesoriMessageRepository(
      dao: SesoriToolRecordDao(database: db),
      clock: clock,
    );
    work = WorkListRepository(dao: SesoriToolRecordDao(database: db));
    final profile = await profiles.createProfile(name: "A", orchestratorPluginId: "fake", orchestratorAccountId: null);
    for (final (sessionId, role) in [
      ("orchestrator", SesoriAgentRole.orchestrator),
      ("seo", SesoriAgentRole.agent),
      ("seo-moved", null),
    ]) {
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
      if (role == null) continue;
      final member = await agents.addAgent(
        profileId: profile.id,
        role: role,
        name: role == SesoriAgentRole.agent ? "SEO" : "Sesori",
        label: null,
        sessionId: sessionId,
        pluginId: "fake",
      );
      if (role == SesoriAgentRole.agent) seo = member;
    }
    audit = await addDutyItem(name: "Audit");
    messageId = (await messages.add(
      agentSessionId: "seo",
      direction: SesoriMessageDirection.toAgent,
      text: "The secret text.",
    )).id;
    sessions = _Sessions();
    plugins = _Plugins();
    outages = _Outages();
    push = _Push();
  });

  void run(void Function(FakeAsync async, _Bridge bridge) body) => fakeAsync((async) {
    // In the fake zone, where its lane's futures complete.
    notices = ScriptedSessionNotices();
    body(
      async,
      _Bridge(
        agents: agents,
        messages: messages,
        work: work,
        sessions: sessions,
        plugins: plugins,
        notices: notices,
        outages: outages,
        push: push,
      ),
    );
  });

  Future<void> markAllSent() async => await messages.markSent(
    messages: await messages.unsent(agentSessionId: "seo", direction: SesoriMessageDirection.toAgent),
  );

  Matcher tellsOnce() => hasLength(1);

  test("tells Sesori once after ten minutes, naming what waits and never its text", () {
    run((async, bridge) {
      bridge.blocked(notice: _message);
      async.elapse(const Duration(minutes: 5));
      bridge
        ..blocked(notice: _dutyNotice(item: audit))
        ..blocked(notice: _report)
        ..blocked(notice: _report);
      async.elapse(const Duration(minutes: 4, seconds: 59));
      expect(notices.sent, isEmpty);

      async.elapse(const Duration(seconds: 1));
      final sent = notices.sent.single;
      expect(sent.sessionId, "orchestrator");
      expect(
        sent.notice.summary,
        "Sesori can't reach SEO.\n\nFake Code is signed out. Messages to SEO wait and go out once it works again.",
      );
      expect(sent.notice.detail, const SesoriNotice.failure());
      expect(
        sent.notice.guidance,
        "SEO (agent_id: ${seo.id}) has been unreachable for 10 minutes: Fake Code is signed out. "
        "Waiting: $messageId (message from Sesori), ${audit.id} (duty item “Audit”), octo/app#12 (PR report). "
        "They go out once it works again; don't resend them. Tell the user what to fix, or move the work.",
      );

      bridge.blocked(notice: _message);
      async.elapse(const Duration(hours: 2));
      expect(notices.sent, tellsOnce());
    });
  });

  for (final (blocker, words, next) in [
    (HarnessStartBlocker.signInRequired, "is signed out", _goesOut),
    (HarnessStartBlocker.notInstalled, "is not installed", _goesOut),
    (HarnessStartBlocker.outdated, "is outdated", _goesOut),
    (HarnessStartBlocker.turnedOff, "is turned off", _goesOut),
    (HarnessStartBlocker.unusable, "failed to start", _goesOut),
    (HarnessStartBlocker.failed, "failed to start", _needsMessage),
    (null, "has an old process still running", _goesOut),
  ]) {
    test("says the harness $words (${blocker?.name}) and how what waits goes out", () {
      run((async, bridge) {
        plugins.blocker = blocker;
        bridge.blocked(
          notice: _message,
          cause: blocker == null ? SessionNoticeBlockCause.oldProcess : SessionNoticeBlockCause.failed,
        );
        async.elapse(UnreachableAgentService.tellAfter);
        expect(
          notices.sent.single.notice.guidance,
          "SEO (agent_id: ${seo.id}) has been unreachable for 10 minutes: Fake Code $words. "
          "Waiting: $messageId (message from Sesori). $next",
        );
        final waits = next == _needsMessage ? "until Sesori messages it again" : "and go out once it works again";
        expect(
          notices.sent.single.notice.summary,
          "Sesori can't reach SEO.\n\nFake Code $words. Messages to SEO wait $waits.",
        );
        // An old process ends without anybody.
        expect(notices.sent.single.notice.detail, blocker == null ? null : const SesoriNotice.failure());
      });
    });
  }

  for (final failsAfterIdle in [false, true]) {
    test("tells a turn's missing sign-in once until a turn goes well, failing after idle: $failsAfterIdle", () {
      run((async, bridge) {
        void turn({required bool signInFails}) {
          bridge.turn(signInFails: signInFails, failsAfterIdle: failsAfterIdle);
          async.flushMicrotasks();
        }

        turn(signInFails: true);
        final (:sessionId, :notice, timing: _) = notices.sent.single;
        expect(sessionId, "orchestrator");
        expect(
          notice.guidance,
          "SEO's (agent_id: ${seo.id}) last turn failed because its sign-in or API key for Fake Code was refused. "
          "Tell the user. Once that is fixed, message SEO to continue.",
        );
        expect(
          notice.summary,
          "SEO's sign-in or API key was refused.\n\n"
          "SEO can't work until the sign-in for Fake Code is fixed. After that, Sesori has to message SEO.",
        );

        turn(signInFails: true);
        turn(signInFails: true);
        expect(notices.sent, hasLength(1));

        turn(signInFails: false);
        turn(signInFails: true);
        expect(notices.sent, hasLength(2));
      });
    });
  }

  test("tells a sign-in a check confirms after the turn ended, and the next one after a healthy turn", () {
    run((async, bridge) {
      void refusedAndConfirmed() {
        bridge.turn(signInFails: true, failsHarness: true);
        unawaited(bridge.service.tellSignInFailed(sessionId: "seo", turnEnded: true, continuesByItself: true));
        async.flushMicrotasks();
      }

      refusedAndConfirmed();
      expect(notices.sent, hasLength(1));
      bridge.turn(signInFails: false);
      refusedAndConfirmed();
      expect(notices.sent, hasLength(2));
    });
  });

  test("tells the next missing sign-in when its notice was dropped, and none of Sesori's own", () {
    run((async, bridge) {
      bridge.turn(signInFails: true, sessionId: "orchestrator");
      async.flushMicrotasks();
      expect(notices.sent, isEmpty);

      notices.mode = ScriptedNoticeMode.drop;
      bridge.turn(signInFails: true);
      async.flushMicrotasks();
      expect(notices.outcomes, [SessionNoticeOutcome.dropped]);

      notices.mode = ScriptedNoticeMode.send;
      bridge.turn(signInFails: true);
      async.flushMicrotasks();
      expect(notices.sent, tellsOnce());
    });
  });

  for (final whileSesoriIsBusy in [false, true]) {
    test("tells a paused agent's missing sign-in only after its resume, paused while it waits: $whileSesoriIsBusy", () {
      run((async, bridge) {
        final sesorisTurn = Completer<void>();
        void pause() {
          unawaited(
            agents.setPause(
              agentId: seo.id,
              pause: SesoriAgentPause(pausedAt: clock.now(), reason: "Later", pausedBy: SesoriAgentPauser.user),
            ),
          );
          async.flushMicrotasks();
        }

        if (!whileSesoriIsBusy) pause();
        notices.turnEnds = sesorisTurn.future;
        bridge.turn(signInFails: true);
        async.flushMicrotasks();
        if (whileSesoriIsBusy) pause();
        sesorisTurn.complete();
        async.flushMicrotasks();
        expect(notices.outcomes, [SessionNoticeOutcome.nothingToSend]);

        unawaited(agents.setPause(agentId: seo.id, pause: null));
        async.flushMicrotasks();
        bridge.turn(signInFails: true);
        async.flushMicrotasks();
        expect(notices.sent, tellsOnce());
      });
    });
  }

  test("tells no missing sign-in of an agent retired while the notice waits", () {
    run((async, bridge) {
      final sesorisTurn = Completer<void>();
      notices.turnEnds = sesorisTurn.future;
      bridge.turn(signInFails: true);
      async.flushMicrotasks();
      unawaited(agents.retire(agentId: seo.id));
      async.flushMicrotasks();
      sesorisTurn.complete();
      async.flushMicrotasks();
      expect(notices.sent, isEmpty);
    });
  });

  test("says a harness that works did not confirm, once the agent's turn is over", () {
    run((async, bridge) {
      plugins.blocker = null;
      sessions.quietness = SessionQuietness.working;
      bridge.blocked(notice: _message);
      async.elapse(const Duration(minutes: 19));
      expect(notices.sent, isEmpty, reason: "the running turn may still read it");

      sessions.quietness = SessionQuietness.quiet;
      async.elapse(const Duration(minutes: 1));
      expect(
        notices.sent.single.notice.guidance,
        "Fake Code did not confirm a notice to SEO (agent_id: ${seo.id}) for 10 minutes. "
        "Unsent: $messageId (message from Sesori). "
        "Check on SEO before you send it again; the first copy may still arrive.",
      );
      expect(
        notices.sent.single.notice.summary,
        "SEO hasn't answered yet.\n\nFake Code hasn't confirmed a message for 10 minutes. It may still arrive.",
      );
      expect(notices.sent.single.notice.detail, isNull);
    });
  });

  test("tells nothing when a notice reaches the agent earlier, and a new stretch waits its own ten minutes", () {
    run((async, bridge) {
      bridge.blocked(notice: _message);
      async.elapse(const Duration(minutes: 9));
      bridge.reached();
      async.elapse(const Duration(minutes: 9));
      bridge.blocked(notice: _message);
      async.elapse(const Duration(minutes: 9));
      expect(notices.sent, isEmpty);

      async.elapse(const Duration(minutes: 1));
      expect(notices.sent, tellsOnce());
    });
  });

  test("a restart in a told stretch tells nothing again, and a new stretch after it does", () {
    run((async, bridge) {
      bridge.blocked(notice: _message);
      async.elapse(UnreachableAgentService.tellAfter);
      unawaited(bridge.listener.dispose());

      final restarted = _Bridge(
        agents: agents,
        messages: messages,
        work: work,
        sessions: sessions,
        plugins: plugins,
        notices: notices,
        outages: outages,
        push: push,
      )..blocked(notice: _message);
      async.elapse(const Duration(hours: 1));
      expect(notices.sent, tellsOnce());

      // The harness works for a moment, but nothing reaches the agent.
      plugins.blocker = null;
      async.elapse(const Duration(minutes: 1));
      plugins.blocker = HarnessStartBlocker.signInRequired;
      restarted.blocked(notice: _message);
      async.elapse(const Duration(hours: 1));
      expect(notices.sent, tellsOnce());

      restarted.reached();
      async.elapse(Duration.zero);
      restarted.blocked(notice: _message);
      async.elapse(UnreachableAgentService.tellAfter);
      expect(notices.sent, hasLength(2));
    });
  });

  test("tells nothing while the agent is paused, and once when it is still blocked after its resume", () {
    run((async, bridge) {
      bridge.blocked(notice: _message);
      unawaited(
        agents.setPause(
          agentId: seo.id,
          pause: SesoriAgentPause(pausedAt: clock.now(), reason: "Later", pausedBy: SesoriAgentPauser.user),
        ),
      );
      async.elapse(const Duration(hours: 1));
      expect(notices.sent, isEmpty);

      unawaited(agents.setPause(agentId: seo.id, pause: null));
      async.elapse(UnreachableAgentService.tellAfter);
      expect(notices.sent, tellsOnce());
    });
  });

  // What the duty service stores once its notice ended refused.
  void hold({required WorkItem item}) => unawaited(
    work.addChange(
      sessionId: "seo",
      itemId: item.id,
      itemName: item.name,
      text: "duty “Nightly” added “Audit”",
      waitEnded: false,
      now: clock.now(),
    ),
  );

  /// As when its agent was told, or the item was completed or deleted.
  void forget({required WorkItem item}) {
    unawaited(work.delete(sessionId: "seo", itemId: item.id));
    unawaited(
      work.changesOf(sessionId: "seo").then((changes) => work.removeChanges(sessionId: "seo", changes: changes)),
    );
  }

  void complete(WorkItem item) => unawaited(
    work.put(
      sessionId: "seo",
      item: item.copyWith(
        state: WorkItemState.completed(completion: WorkCompletion(completedAt: clock.now(), note: null)),
      ),
    ),
  );

  /// The item the duty adds at its next run.
  WorkItem nextDuty(FakeAsync async) {
    WorkItem? added;
    unawaited(addDutyItem(name: "Next audit").then((item) => added = item));
    async.elapse(Duration.zero);
    return switch (added) {
      final item? => item,
      null => throw StateError("the item was not added"),
    };
  }

  test("names a duty item that waits behind the blocked message, until it is done", () {
    run((async, bridge) {
      bridge.blocked(notice: _message);
      async.elapse(const Duration(minutes: 1));
      final waiting = nextDuty(async);
      final done = nextDuty(async);
      complete(done);
      async.elapse(UnreachableAgentService.tellAfter);
      expect(
        notices.sent.single.notice.guidance,
        contains("Waiting: $messageId (message from Sesori), ${waiting.id} (duty item “Next audit”). "),
      );
    });
  });

  test("names a refused duty from the store beside a waiting message", () {
    run((async, bridge) {
      bridge.blocked(notice: _message);
      bridge.blocked(notice: _dutyNotice(item: audit));
      hold(item: audit);
      async.elapse(UnreachableAgentService.tellAfter);
      expect(
        notices.sent.single.notice.guidance,
        contains("Waiting: $messageId (message from Sesori), ${audit.id} (duty “Nightly” added “Audit”). "),
      );
    });
  });

  test("does not name a refused duty's item that was completed or deleted meanwhile", () {
    run((async, bridge) {
      bridge.blocked(notice: _message);
      bridge.blocked(notice: _dutyNotice(item: audit));
      hold(item: audit);
      async.elapse(const Duration(minutes: 5));
      forget(item: audit);
      async.elapse(const Duration(minutes: 5));
      expect(notices.sent.single.notice.guidance, contains("Waiting: $messageId (message from Sesori). "));
    });
  });

  test("tells nothing when a refused duty goes out after eight minutes, and once in an outage a week later", () {
    run((async, bridge) {
      unawaited(markAllSent());
      bridge.blocked(notice: _dutyNotice(item: audit));
      hold(item: audit);
      async.elapse(const Duration(minutes: 8));
      forget(item: audit);
      bridge.reached();
      async.elapse(const Duration(days: 7));
      expect(notices.sent, isEmpty);

      final later = nextDuty(async);
      bridge.blocked(notice: _dutyNotice(item: later));
      hold(item: later);
      async.elapse(const Duration(hours: 1));
      expect(notices.sent, tellsOnce());
    });
  });

  test("an item the agent completed itself does not silence the next outage", () {
    run((async, bridge) {
      unawaited(markAllSent());
      bridge.blocked(notice: _dutyNotice(item: audit));
      hold(item: audit);
      async.elapse(UnreachableAgentService.tellAfter);
      expect(notices.sent, tellsOnce());

      // Nothing was sent, so nothing reached the agent.
      forget(item: audit);
      async.elapse(const Duration(days: 7));
      final later = nextDuty(async);
      bridge.blocked(notice: _dutyNotice(item: later));
      hold(item: later);
      async.elapse(const Duration(hours: 1));
      expect(notices.sent, hasLength(2));
      expect(notices.sent.last.notice.guidance, contains("Waiting: ${later.id} ("));
    });
  });

  test("tells nothing again about new work while what it told about still waits", () {
    run((async, bridge) {
      bridge.blocked(notice: _message);
      async.elapse(UnreachableAgentService.tellAfter);
      bridge.blocked(notice: _dutyNotice(item: audit));
      hold(item: audit);
      async.elapse(const Duration(hours: 1));
      expect(notices.sent, tellsOnce());
    });
  });

  test("tells nothing about a retired agent", () {
    run((async, bridge) {
      bridge.blocked(notice: _message);
      unawaited(agents.retire(agentId: seo.id));
      async.elapse(const Duration(hours: 1));
      expect(notices.sent, isEmpty);
    });
  });

  test("tells nothing about a moved agent, whose new session begins untold", () {
    run((async, bridge) {
      unawaited(agents.setToldUnreachable(sessionId: "seo", told: true));
      bridge.blocked(notice: _message);
      unawaited(
        agents.moveSession(
          agent: seo,
          sessionId: "seo-moved",
          pluginId: "fake",
          movedImagePath: ({required path}) => path,
        ),
      );
      async.elapse(Duration.zero);
      agents.publishSessionMove(agent: seo, sessionId: "seo-moved");
      async.elapse(const Duration(hours: 1));
      expect(notices.sent, isEmpty);

      bridge.blocked(notice: _message, sessionId: "seo-moved");
      async.elapse(UnreachableAgentService.tellAfter);
      expect(notices.sent, tellsOnce());
    });
  });

  test("tells nothing after shutdown began", () {
    run((async, bridge) {
      bridge.blocked(notice: _message);
      async.elapse(const Duration(minutes: 9));
      unawaited(bridge.listener.dispose());
      bridge.blocked(notice: _dutyNotice(item: audit));
      async.elapse(const Duration(hours: 1));
      expect(notices.sent, isEmpty);
      expect(async.pendingTimers, isEmpty);
    });
  });

  group("Sesori itself blocked", () {
    const title = "Sesori isn't answering on Studio";
    const startFails = "Fake Code doesn't start. Sesori keeps trying. Open Sesori for details.";
    const oldProcess = "An old Fake Code process is still running. If this stays, restart the computer.";
    const silent = "Fake Code isn't responding. Open Sesori and send a message to try again.";

    setUp(() => plugins.blocker = null);

    void block({required _Bridge bridge, required SessionNoticeBlockCause cause}) =>
        bridge.blocked(notice: _message, sessionId: "orchestrator", cause: cause);

    for (final (cause, blocker, body) in [
      (SessionNoticeBlockCause.failed, null, startFails),
      (SessionNoticeBlockCause.failed, HarnessStartBlocker.failed, startFails),
      (SessionNoticeBlockCause.oldProcess, null, oldProcess),
      (SessionNoticeBlockCause.unconfirmed, null, silent),
    ]) {
      test("tells the phone once after ten minutes (${cause.name}, ${blocker?.name}), and Sesori nothing", () {
        run((async, bridge) {
          plugins.blocker = blocker;
          block(bridge: bridge, cause: cause);
          async.elapse(const Duration(minutes: 9, seconds: 59));
          expect(push.sent, isEmpty);
          async.elapse(const Duration(seconds: 1));
          expect(push.sent, [(title, body)]);

          block(bridge: bridge, cause: cause);
          async.elapse(const Duration(hours: 2));
          expect(push.sent, hasLength(1));
          expect(notices.outcomes, isEmpty);
        });
      });
    }

    test("a restart tells nothing again, and a new stretch after a notice got through does", () {
      run((async, bridge) {
        block(bridge: bridge, cause: SessionNoticeBlockCause.failed);
        async.elapse(UnreachableAgentService.tellAfter);
        unawaited(bridge.listener.dispose());
      });
      run((async, bridge) {
        block(bridge: bridge, cause: SessionNoticeBlockCause.failed);
        async.elapse(const Duration(hours: 1));
        expect(push.sent, hasLength(1));

        bridge.reached(sessionId: "orchestrator");
        async.elapse(Duration.zero);
        block(bridge: bridge, cause: SessionNoticeBlockCause.failed);
        async.elapse(UnreachableAgentService.tellAfter);
        expect(push.sent, hasLength(2));
      });
    });

    test("tells nothing when a notice got through in time", () {
      run((async, bridge) {
        block(bridge: bridge, cause: SessionNoticeBlockCause.failed);
        async.elapse(const Duration(minutes: 9));
        bridge.reached(sessionId: "orchestrator");
        async.elapse(const Duration(hours: 1));
        expect(push.sent, isEmpty);
      });
    });

    test("waits while its turn runs, its allowance is used up or its harness isn't ready", () {
      run((async, bridge) {
        block(bridge: bridge, cause: SessionNoticeBlockCause.unconfirmed);
        sessions.quietness = SessionQuietness.working;
        async.elapse(UnreachableAgentService.tellAfter);
        sessions.quietness = SessionQuietness.quiet;
        outages.isUsedUp = true;
        async.elapse(UnreachableAgentService.tellAfter);
        outages.isUsedUp = false;
        plugins.blocker = HarnessStartBlocker.signInRequired;
        async.elapse(UnreachableAgentService.tellAfter);
        expect(push.sent, isEmpty);

        plugins.blocker = null;
        async.elapse(UnreachableAgentService.tellAfter);
        expect(push.sent, [(title, silent)]);
      });
    });

    test("tries a push that failed again, but not one without a phone", () {
      run((async, bridge) {
        push.outcome = const PushNotDelivered(reason: PushUndeliveredReason.pushError);
        block(bridge: bridge, cause: SessionNoticeBlockCause.oldProcess);
        async.elapse(UnreachableAgentService.tellAfter);
        push.outcome = const PushNotDelivered(reason: PushUndeliveredReason.noDevice);
        async.elapse(const Duration(hours: 1));
        expect(push.sent, hasLength(2));
      });
    });
  });

  test("tries again ten minutes after its own notice was dropped", () {
    run((async, bridge) {
      notices.mode = ScriptedNoticeMode.drop;
      bridge.blocked(notice: _message);
      async.elapse(UnreachableAgentService.tellAfter);
      expect(notices.outcomes, [SessionNoticeOutcome.dropped]);

      notices.mode = ScriptedNoticeMode.send;
      async.elapse(const Duration(minutes: 9, seconds: 59));
      expect(notices.sent, isEmpty);
      async.elapse(const Duration(seconds: 1));
      expect(notices.sent, tellsOnce());
    });
  });

  test("tells nothing when the agent is reached while its notice waits for Sesori's turn", () {
    run((async, bridge) {
      final turn = Completer<void>();
      notices.turnEnds = turn.future;
      bridge.blocked(notice: _message);
      async.elapse(UnreachableAgentService.tellAfter);
      expect(notices.waiting, 1);

      bridge.reached();
      turn.complete();
      async.elapse(const Duration(hours: 1));
      expect(notices.outcomes, [SessionNoticeOutcome.nothingToSend]);
    });
  });
}

/// The listener and its service as one bridge run has them, fed by hand.
class _Bridge({
  required final SesoriAgentRepository _agents,
  required final SesoriMessageRepository _messages,
  required final WorkListRepository _work,
  required final SessionRepository _sessions,
  required final PluginLifecycleService _plugins,
  required final SessionNoticeService _notices,
  required final AgentOutageRepository _outages,
  required final PushDispatcher _push,
}) {
  final StreamController<SessionNoticeReach> _source = StreamController.broadcast(sync: true);
  final StreamController<NormalizedSourcedBridgeEvent> _events = StreamController.broadcast(sync: true);
  late final UnreachableAgentService service = UnreachableAgentService(
    agents: _agents,
    messages: _messages,
    work: _work,
    sessions: _sessions,
    plugins: _plugins,
    notices: _notices,
  );
  late final UnreachableAgentListener listener = UnreachableAgentListener(
    source: _source.stream,
    events: _events.stream,
    service: service,
    sesori: UnreachableSesoriService(
      agents: _agents,
      outages: _outages,
      sessions: _sessions,
      plugins: _plugins,
      push: _push,
      computerName: () => "Studio",
    ),
  );

  this {
    listener.start();
  }

  void blocked({
    required SessionNotice notice,
    String sessionId = "seo",
    SessionNoticeBlockCause cause = SessionNoticeBlockCause.unconfirmed,
  }) => _source.add(SessionNoticeBlocked(sessionId: sessionId, notice: notice, cause: cause));

  void reached({String sessionId = "seo"}) => _source.add(SessionNoticeReached(sessionId: sessionId));

  void event({required NormalizedBridgePayload event}) => _events.add((
    pluginId: "fake",
    generation: null,
    event: event,
    allowDuringStop: false,
    terminalHandoffConsumed: null,
  ));

  /// One turn of [sessionId]. A harness may report its failure before or
  /// after the idle that ends it.
  void turn({
    required bool signInFails,
    bool failsAfterIdle = false,
    bool failsHarness = false,
    String sessionId = "seo",
  }) {
    void status(SessionStatus status) => event(
      event: NormalizedStatusEvent(sessionId: sessionId, status: status),
    );
    void fail() => event(
      event: NormalizedOtherEvent(
        event: BridgeSseSessionSignInFailed(sessionID: sessionId, failsHarness: failsHarness),
      ),
    );
    status(const SessionStatus.busy(since: null));
    status(const SessionStatus.busy(since: null));
    if (signInFails && !failsAfterIdle) fail();
    status(const SessionStatus.idle());
    if (signInFails && failsAfterIdle) fail();
  }
}

final class _Sessions() implements SessionRepository {
  SessionQuietness quietness = SessionQuietness.quiet;

  @override
  Future<SessionQuietness> getSessionQuietness({required String sessionId}) async => quietness;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

final class _Plugins() implements PluginLifecycleService {
  HarnessStartBlocker? blocker = HarnessStartBlocker.signInRequired;

  @override
  HarnessStartBlocker? startBlocker({required String pluginId}) => blocker;

  @override
  String displayName({required String pluginId}) => "Fake Code";

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

final class _Outages() implements AgentOutageRepository {
  bool isUsedUp = false;

  @override
  Future<AgentOutageUsedUp?> usedUp({required String sessionId}) async =>
      isUsedUp ? const AgentOutageUsedUp(resetAt: null, limitedModel: null) : null;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

final class _Push() implements PushDispatcher {
  PushSendOutcome outcome = const PushSent(devices: 1);
  final List<(String, String)> sent = [];

  @override
  Future<PushSendOutcome> sendAgentNotification({
    required String todoId,
    required SesoriNotificationKind kind,
    required String? agentId,
    required String? senderName,
    required String title,
    required String body,
  }) async {
    sent.add((title, body));
    return outcome;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
