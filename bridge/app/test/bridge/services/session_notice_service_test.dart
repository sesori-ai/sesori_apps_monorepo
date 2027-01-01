import "dart:async";

import "package:clock/clock.dart";
import "package:fake_async/fake_async.dart";

import "package:sesori_bridge/src/api/database/daos/sesori_question_page_dao.dart";
import "package:sesori_bridge/src/api/database/daos/sesori_todo_dao.dart";
import "package:sesori_bridge/src/api/database/daos/sesori_tool_record_dao.dart";
import "package:sesori_bridge/src/api/database/database.dart";
import "package:sesori_bridge/src/repositories/agent_outage_repository.dart";
import "package:sesori_bridge/src/repositories/kept_notice_repository.dart";
import "package:sesori_bridge/src/repositories/models/agent_outage.dart";
import "package:sesori_bridge/src/repositories/models/harness_start_blocker.dart";
import "package:sesori_bridge/src/repositories/models/kept_notice.dart";
import "package:sesori_bridge/src/repositories/models/normalized_bridge_event.dart";
import "package:sesori_bridge/src/repositories/models/prompt_acceptance.dart";
import "package:sesori_bridge/src/repositories/models/sesori_agent.dart";
import "package:sesori_bridge/src/repositories/models/session_notice.dart";
import "package:sesori_bridge/src/repositories/models/session_operation.dart";
import "package:sesori_bridge/src/repositories/models/session_quietness.dart";
import "package:sesori_bridge/src/repositories/question_page_repository.dart";
import "package:sesori_bridge/src/repositories/scheduled_task_repository.dart";
import "package:sesori_bridge/src/repositories/sesori_agent_repository.dart";
import "package:sesori_bridge/src/repositories/sesori_message_repository.dart";
import "package:sesori_bridge/src/repositories/session_repository.dart";
import "package:sesori_bridge/src/repositories/todo_repository.dart";
import "package:sesori_bridge/src/repositories/trackers/prompt_stamp.dart";
import "package:sesori_bridge/src/repositories/work_list_repository.dart";
import "package:sesori_bridge/src/server/models/left_behind_harness_exception.dart";
import "package:sesori_bridge/src/services/kept_notice_service.dart";
import "package:sesori_bridge/src/services/plugin_lifecycle_service.dart";
import "package:sesori_bridge/src/services/refused_turn_service.dart";
import "package:sesori_bridge/src/services/session_abort_service.dart";
import "package:sesori_bridge/src/services/session_event_dispatcher.dart";
import "package:sesori_bridge/src/services/session_mutation_dispatcher.dart";
import "package:sesori_bridge/src/services/session_notice_service.dart";
import "package:sesori_bridge/src/services/session_operation_dispatcher.dart";
import "package:sesori_bridge/src/services/session_prompt_refused_exception.dart";
import "package:sesori_bridge/src/services/session_prompt_service.dart";
import "package:sesori_bridge/src/services/unreachable_agent_service.dart";
import "package:sesori_bridge/src/services/waiting_answer_service.dart";
import "package:sesori_bridge_foundation/sesori_bridge_foundation.dart" show SessionNoticePage, parseSessionNotice;
import "package:sesori_plugin_interface/sesori_plugin_interface.dart"
    show
        BridgeSsePermissionReplied,
        BridgeSseSessionError,
        BridgeSseSessionIdle,
        Log,
        PluginBusyPromptHandling,
        PluginOperationException,
        PluginPromptDeferredException,
        PluginRefusalException,
        PluginSesoriPromptReach;
import "package:sesori_shared/sesori_shared.dart";
import "package:test/test.dart";

import "../../helpers/kept_notice_test_support.dart";
import "../../helpers/sesori_roster_test_support.dart";
import "../../helpers/test_database.dart";
import "../../helpers/test_helpers.dart";

const _notice = SessionNotice(
  summary: "You allowed pausing “Nightly”.",
  guidance: "The change is saved.",
  reference: null,
  detail: null,
);

void main() {
  late _Sessions sessions;
  late _Prompts prompts;
  late _Events events;
  late _Plugins plugins;
  late _Tasks tasks;
  late RetiredSessionAgents agents;
  late _Mutations mutations;
  late _Aborts aborts;
  late _Outages outages;
  late SessionOperationDispatcher operations;
  late SessionNoticeService service;

  setUp(() {
    sessions = _Sessions();
    prompts = _Prompts();
    events = _Events();
    plugins = _Plugins();
    tasks = _Tasks();
    agents = RetiredSessionAgents();
    mutations = _Mutations();
    aborts = _Aborts();
    outages = _Outages();
    operations = SessionOperationDispatcher(sessionRepository: sessions);
    addTearDown(operations.dispose);
    service = SessionNoticeService(
      sessions: sessions,
      operations: operations,
      prompts: prompts,
      events: events,
      plugins: plugins,
      tasks: tasks,
      agents: agents,
      mutations: mutations,
      aborts: aborts,
      outages: outages,
    );
  });

  /// Builds [service] in the fake zone, so its lane, events and timers run on
  /// the fake clock.
  void buildInFakeZone() {
    events = _Events();
    mutations = _Mutations();
    aborts = _Aborts();
    operations = SessionOperationDispatcher(sessionRepository: sessions);
    service = SessionNoticeService(
      sessions: sessions,
      operations: operations,
      prompts: prompts,
      events: events,
      plugins: plugins,
      tasks: tasks,
      agents: agents,
      mutations: mutations,
      aborts: aborts,
      outages: outages,
    );
  }

  // With the real services on both sides of it: the answers' store, and the
  // one that continues a turn whose sign-in was refused by mistake.
  group("answers taken into a turn whose sign-in is refused", () {
    const continuing = "Sign-in works again · continuing";
    late KeptNoticeService answers;
    late RefusedTurnService refusedTurns;

    setUp(() async {
      final db = createTestDatabase();
      addTearDown(db.close);
      final profile = await (await loadTestSesoriProfiles(
        database: db,
      )).createProfile(name: "A", orchestratorPluginId: "claude", orchestratorAccountId: null);
      await insertTestSession(
        db: db,
        sessionId: "s1",
        backendSessionId: "backend-s1",
        pluginId: "claude",
        projectId: "/fixture",
        isDedicated: false,
        createdAt: 1,
        worktreePath: null,
        baseBranch: null,
        baseCommit: null,
        agent: null,
        agentModel: null,
      );
      final roster = await loadTestSesoriAgents(database: db);
      await roster.addAgent(
        profileId: profile.id,
        role: SesoriAgentRole.agent,
        name: "SEO",
        label: null,
        sessionId: "s1",
        pluginId: "claude",
      );
      answers = testKeptNotices(notices: service, database: db);
      refusedTurns = RefusedTurnService(
        agents: roster,
        notices: service,
        waiting: WaitingAnswerService(
          agents: roster,
          keptNotices: answers,
          messages: SesoriMessageRepository(
            dao: SesoriToolRecordDao(database: db),
            clock: const Clock(),
          ),
          pages: QuestionPageRepository(
            dao: SesoriQuestionPageDao(database: db),
            clock: const Clock(),
          ),
          todos: TodoRepository(
            dao: SesoriTodoDao(database: db),
            clock: const Clock(),
          ),
        ),
        unreachable: _NoUnreachable(),
        events: events,
      );
      // What reaches an idle session starts a turn of its own.
      prompts.onTaken = () {
        if (sessions.quietness != SessionQuietness.quiet) return;
        refusedTurns
          ..noteTurnRuns(sessionId: "s1", pluginId: "claude", generation: 1)
          ..noteTurnEnded(sessionId: "s1");
      };
      sessions.quietness = SessionQuietness.working;
      refusedTurns.noteTurnRuns(sessionId: "s1", pluginId: "claude", generation: 1);
    });

    Future<void> answer({required String text}) async {
      await answers.deliver(
        sessionId: "s1",
        timing: SessionNoticeTiming.derived,
        kind: KeptNoticeKind.page,
        notice: SessionNotice(summary: text, guidance: "", reference: null, detail: null),
        secretId: null,
      );
      await pumpEventQueue();
    }

    Future<void> refusedAndChecked() async {
      refusedTurns
        ..noteRefused(sessionId: "s1", pluginId: "claude")
        ..noteSignedIn(pluginId: "claude");
      await pumpEventQueue();
    }

    Future<void> turnEnds() async {
      events.error(sessionId: "s1");
      sessions.quietness = SessionQuietness.quiet;
      refusedTurns.noteTurnEnded(sessionId: "s1");
      events.idle(sessionId: "s1");
      await pumpEventQueue();
    }

    List<String?> sent() => [for (final prompt in prompts.sent) parseSessionNotice(text: prompt.text)?.summary];

    test("one given between the check for it and the send follows the notice, each once", () async {
      await turnEnds();
      events.whileSettling = () => answer(text: "first");
      await refusedAndChecked();
      await turnEnds();
      expect(sent(), [continuing, "first"]);
    });

    for (final checkedFirst in [true, false]) {
      final order = checkedFirst ? "after the check" : "before the check";

      for (final (reach, expected) in [
        (PluginSesoriPromptReach.uncertain, ["first", continuing]),
        (PluginSesoriPromptReach.failed, ["first", "first"]),
      ]) {
        test("one that ended ${reach.name} $order: exactly one more notice goes out", () async {
          final reaches = Completer<PluginSesoriPromptReach>();
          prompts.reaches.add(reaches.future);
          await answer(text: "first");
          if (checkedFirst) await refusedAndChecked();
          reaches.complete(reach);
          await pumpEventQueue();
          if (!checkedFirst) await refusedAndChecked();
          expect(sent(), ["first"], reason: "nothing goes into the turn that failed");

          await turnEnds();
          expect(sent(), expected);
          expect(await answers.hasPending(sessionId: "s1"), isFalse);

          events
            ..reply(sessionId: "s1")
            ..idle(sessionId: "s1");
          answers.resumePending().ignore();
          await pumpEventQueue();
          expect(sent(), expected);
        });
      }

      for (final (reach, expected) in [
        (PluginSesoriPromptReach.uncertain, ["first", "second"]),
        (PluginSesoriPromptReach.failed, ["first", "first", "second"]),
      ]) {
        test("the first of two ended ${reach.name} $order: the waiting one goes on with the turn alone", () async {
          final reaches = Completer<PluginSesoriPromptReach>();
          prompts.reaches.add(reaches.future);
          await answer(text: "first");
          await answer(text: "second");
          if (checkedFirst) await refusedAndChecked();
          reaches.complete(reach);
          await pumpEventQueue();
          if (!checkedFirst) await refusedAndChecked();
          await turnEnds();
          expect(sent(), expected);
        });
      }
    }

    test("a harness that turns ready before the answer failed has it sent again, once", () async {
      final reaches = Completer<PluginSesoriPromptReach>();
      prompts.reaches
        ..add(reaches.future)
        ..add(Future.value(PluginSesoriPromptReach.failed));
      await answer(text: "first");
      await answers.resumePending();
      reaches.complete(PluginSesoriPromptReach.failed);
      await turnEnds();
      await turnEnds();
      expect(sent(), ["first", "first"], reason: "it failed again, and nothing says the harness works");
    });

    test("two that both ended unclear are not sent again, and the turn goes on once", () async {
      prompts.reaches
        ..add(Future.value(PluginSesoriPromptReach.uncertain))
        ..add(Future.value(PluginSesoriPromptReach.uncertain));
      await answer(text: "first");
      await answer(text: "second");
      await refusedAndChecked();
      await turnEnds();
      refusedTurns
        ..noteRefused(sessionId: "s1", pluginId: "claude")
        ..noteSignedIn(pluginId: "claude");
      await turnEnds();
      expect(sent(), ["first", "second", continuing]);
    });
  });

  group("a stored notice whose send throws", () {
    Future<SessionNoticeOutcome> deliver({required List<String> notTaken}) => service
        .deliverStored(
          sessionId: "s1",
          timing: SessionNoticeTiming.derived,
          build: () async => _notice,
          onSent: () async {},
          onNotTaken: () async => notTaken.add("s1"),
        )
        .single;

    for (final (statusCode, name) in [(null, "a timeout"), (503, "a stopping harness")]) {
      test("ends unclear when its harness may have it: $name", () async {
        sessions.mayHave = true;
        plugins.stopping = statusCode == 503;
        prompts.failures.add(
          PluginOperationException(operation: "sendPrompt", statusCode: statusCode, message: "answer in it"),
        );
        final notTaken = <String>[];
        final log = StringBuffer();
        final sink = Log.sink;
        Log.sink = log.writeln;
        addTearDown(() => Log.sink = sink);
        expect(await deliver(notTaken: notTaken), SessionNoticeOutcome.unclear);
        expect(notTaken, isEmpty);
        expect(prompts.attempts, 1);
        // Where it failed and how, never its text.
        expect("$log", allOf(contains("(status $statusCode)"), contains("_Prompts.sendPromptAlreadyReserved")));
        expect("$log", isNot(contains("answer in it")));
      });
    }

    test("before it reached the harness is dropped and given back, as before", () async {
      prompts.failures.add(const PluginOperationException(operation: "sendPrompt", statusCode: null));
      final notTaken = <String>[];
      expect(await deliver(notTaken: notTaken), SessionNoticeOutcome.dropped);
      expect(notTaken, ["s1"]);
    });
  });

  for (final (what, end) in [
    ("the turn ends", () async => events.idle(sessionId: "s1")),
    ("the bridge shuts down", () => events.close()),
  ]) {
    test("a stored notice nobody can confirm has its one outcome at once, and is over once $what", () async {
      sessions.quietnessOf["s1"] = SessionQuietness.working;
      prompts.reaches.add(Future.value(PluginSesoriPromptReach.uncertain));
      final seen = <Object>[];
      final subscription = service
          .deliverStored(
            sessionId: "s1",
            timing: SessionNoticeTiming.derived,
            build: () async => _notice,
            onSent: () async {},
            onNotTaken: () async {},
          )
          .listen(seen.add, onError: seen.add, onDone: () => seen.add("closed"));
      addTearDown(subscription.cancel);
      await pumpEventQueue();
      expect(seen, [SessionNoticeOutcome.unclear]);

      await end();
      await pumpEventQueue();
      expect(seen, [SessionNoticeOutcome.unclear, "closed"]);
    });
  }

  group("a lost answer that Sesori is told about", () {
    late AppDatabase db;
    late SesoriAgentRepository roster;
    late UnreachableAgentService unreachable;

    /// The services of one bridge run.
    KeptNoticeService start() {
      final dao = SesoriToolRecordDao(database: db);
      return KeptNoticeService(
        notices: service,
        kept: KeptNoticeRepository(dao: dao, clock: const Clock(), failureReporter: FakeFailureReporter()),
        unreachable: unreachable = UnreachableAgentService(
          agents: roster,
          messages: SesoriMessageRepository(dao: dao, clock: const Clock()),
          work: WorkListRepository(dao: dao),
          sessions: sessions,
          plugins: plugins,
          notices: service,
        ),
      );
    }

    Future<void> addMembers({required Map<String, SesoriAgentRole> roles}) async {
      db = createTestDatabase();
      addTearDown(db.close);
      final profile = await (await loadTestSesoriProfiles(
        database: db,
      )).createProfile(name: "A", orchestratorPluginId: "claude", orchestratorAccountId: null);
      roster = await loadTestSesoriAgents(database: db);
      for (final MapEntry(key: sessionId, value: role) in roles.entries) {
        sessions.known.add(sessionId);
        await insertTestSession(
          db: db,
          sessionId: sessionId,
          backendSessionId: "backend-$sessionId",
          pluginId: "claude",
          projectId: "/fixture",
          isDedicated: false,
          createdAt: 1,
          worktreePath: null,
          baseBranch: null,
          baseCommit: null,
          agent: null,
          agentModel: null,
        );
        await roster.addAgent(
          profileId: profile.id,
          role: role,
          name: role == SesoriAgentRole.agent ? "SEO" : "Sesori",
          label: null,
          sessionId: sessionId,
          pluginId: "claude",
        );
      }
    }

    Future<void> answer({required KeptNoticeService kept, required String text}) async {
      await kept.deliver(
        sessionId: "s1",
        timing: SessionNoticeTiming.derived,
        kind: KeptNoticeKind.page,
        notice: SessionNotice(summary: text, guidance: "", reference: null, detail: null),
        secretId: null,
      );
      await pumpEventQueue();
    }

    List<String?> sent() => [
      for (final prompt in prompts.sent) parseSessionNotice(text: prompt.text)?.summary.split("\n\n").first,
    ];

    test("is told while its turn still runs, and the answers behind it wait for the turn's end", () async {
      await addMembers(roles: {"sesori": SesoriAgentRole.orchestrator, "s1": SesoriAgentRole.agent});
      sessions.quietnessOf["s1"] = SessionQuietness.working;
      final reached = service.noticeReaches.listen((reach) {
        if (reach is SessionNoticeBlocked) unreachable.noteBlocked(blocked: reach);
      });
      addTearDown(reached.cancel);
      final reaches = Completer<PluginSesoriPromptReach>();
      prompts.reaches.add(reaches.future);
      final kept = start();
      await answer(kept: kept, text: "first");
      await answer(kept: kept, text: "second");

      reaches.complete(PluginSesoriPromptReach.uncertain);
      await pumpEventQueue();
      expect(sent(), ["first", "SEO may not have received a message."]);

      sessions.quietnessOf.clear();
      expect(await unreachable.tell(sessionId: "s1"), isFalse);
      expect(sent(), hasLength(2), reason: "the 10-minute note has nothing more to say");

      events.idle(sessionId: "s1");
      await pumpEventQueue();
      await kept.resumePending();
      await pumpEventQueue();
      expect(sent(), ["first", "SEO may not have received a message.", "second"]);
    });

    test("whose notice is lost too is told again at the next start, and never in the same run", () async {
      await addMembers(roles: {"s1": SesoriAgentRole.orchestrator});
      prompts.reaches
        ..add(Future.value(PluginSesoriPromptReach.uncertain))
        ..add(Future.value(PluginSesoriPromptReach.uncertain));
      final kept = start();
      await answer(kept: kept, text: "answer");
      for (var turn = 0; turn < 4; turn++) {
        events
          ..reply(sessionId: "s1")
          ..idle(sessionId: "s1");
        await kept.resumePending();
        await pumpEventQueue();
      }
      expect(sent(), ["answer", "Sesori may not have received a message."]);

      for (var bridge = 0; bridge < 2; bridge++) {
        await start().resumePending();
        await pumpEventQueue();
      }
      expect(sent().skip(2), ["Sesori may not have received a message."], reason: "it arrived this time");
    });
  });

  // Claude takes a notice into the running turn, where a Stop's interrupt
  // (`cancel_queued`) can still drop it before the agent read it.
  group("a notice the harness takes into the running turn", () {
    test("that a Stop dropped unread goes out again at the idle, exactly once, recorded only then", () async {
      sessions.quietness = SessionQuietness.working;
      final reaches = Completer<PluginSesoriPromptReach>();
      prompts.reaches.add(reaches.future);
      var recorded = 0;
      var done = false;
      final delivery = service
          .deliver(
            sessionId: "s1",
            timing: SessionNoticeTiming.derived,
            build: () => _notice,
            onSent: () async => recorded++,
          )
          .then((outcome) {
            done = true;
            return outcome;
          });
      await pumpEventQueue();
      expect(prompts.sent, hasLength(1));
      expect(recorded, 0, reason: "the harness may still drop it");

      reaches.complete(PluginSesoriPromptReach.dropped);
      await pumpEventQueue();
      expect(prompts.sent, hasLength(1), reason: "it waits for the idle the Stop ends with");
      expect(recorded, 0);
      expect(done, isFalse);

      sessions.quietness = SessionQuietness.quiet;
      events.idle(sessionId: "s1");
      expect(await delivery, SessionNoticeOutcome.sent);
      expect(prompts.sent, hasLength(2));
      expect(recorded, 1);

      events.idle(sessionId: "s1");
      await pumpEventQueue();
      expect(prompts.sent, hasLength(2));
    });

    test("that a Stop dropped wakes a later one a minute after the drop, without another idle", () {
      fakeAsync((async) {
        buildInFakeZone();
        sessions.quietness = SessionQuietness.working;
        final reaches = Completer<PluginSesoriPromptReach>();
        prompts.reaches.add(reaches.future);
        void deliver() => unawaited(
          service.deliver(sessionId: "s1", timing: SessionNoticeTiming.derived, build: () => _notice, onSent: null),
        );
        deliver();
        async.elapse(const Duration(seconds: 1));
        deliver();
        async.elapse(const Duration(seconds: 29));
        reaches.complete(PluginSesoriPromptReach.dropped);
        async.elapse(const Duration(seconds: 59));
        expect(prompts.sent, hasLength(1));

        async.elapse(const Duration(seconds: 1));
        expect(prompts.sent, hasLength(2));
        operations.dispose();
      });
    });

    test("that is never confirmed holds back a later one for a minute, and is not sent again", () {
      fakeAsync((async) {
        buildInFakeZone();
        sessions.quietness = SessionQuietness.working;
        prompts.reaches.add(Completer<PluginSesoriPromptReach>().future);
        var recorded = 0;
        void deliver() => unawaited(
          service.deliver(
            sessionId: "s1",
            timing: SessionNoticeTiming.derived,
            build: () => _notice,
            onSent: () async => recorded++,
          ),
        );
        deliver();
        async.elapse(Duration.zero);
        deliver();
        async.elapse(const Duration(seconds: 59));
        expect(prompts.sent, hasLength(1), reason: "the later one waits for its turn");

        async.elapse(const Duration(seconds: 1));
        expect(prompts.sent, hasLength(2));
        expect(recorded, 1, reason: "the unconfirmed one stays unrecorded, so a restart still delivers it");

        events.idle(sessionId: "s1");
        async.elapse(const Duration(hours: 6));
        expect(prompts.sent, hasLength(2), reason: "the agent may have read it");
        operations.dispose();
      });
    });

    test("that a Stop dropped after the minute still goes out again at the idle, once", () {
      fakeAsync((async) {
        buildInFakeZone();
        sessions.quietness = SessionQuietness.working;
        final reaches = Completer<PluginSesoriPromptReach>();
        prompts.reaches.add(reaches.future);
        unawaited(_derived(service: service, sessionId: "s1"));
        async.elapse(const Duration(minutes: 5));
        expect(prompts.sent, hasLength(1));

        reaches.complete(PluginSesoriPromptReach.dropped);
        async.elapse(Duration.zero);
        sessions.quietness = SessionQuietness.quiet;
        events.idle(sessionId: "s1");
        async.elapse(Duration.zero);
        expect(prompts.sent, hasLength(2));

        events.idle(sessionId: "s1");
        async.elapse(Duration.zero);
        expect(prompts.sent, hasLength(2));
        operations.dispose();
      });
    });

    for (final overdue in [1, 2]) {
      test("keeps its place when a Stop drops it with a later one, after $overdue went unconfirmed a minute", () {
        fakeAsync((async) {
          buildInFakeZone();
          sessions.quietness = SessionQuietness.working;
          final summaries = ["first", "second", "third"].take(overdue + 1).toList();
          final reaches = [for (final _ in summaries) Completer<PluginSesoriPromptReach>()];
          prompts.reaches.addAll([for (final reach in reaches) reach.future]);
          for (final summary in summaries) {
            unawaited(
              service.deliver(
                sessionId: "s1",
                timing: SessionNoticeTiming.derived,
                build: () => SessionNotice(summary: summary, guidance: "", reference: null, detail: null),
                onSent: null,
              ),
            );
          }
          async.elapse(Duration(minutes: overdue));
          expect(prompts.sent, hasLength(overdue + 1));

          for (final reach in reaches.reversed) {
            reach.complete(PluginSesoriPromptReach.dropped);
            async.elapse(Duration.zero);
          }
          expect(prompts.sent, hasLength(overdue + 1), reason: "they wait for the idle the Stop ends with");

          sessions.quietness = SessionQuietness.quiet;
          events.idle(sessionId: "s1");
          async.elapse(const Duration(hours: 1));
          expect(
            [for (final sent in prompts.sent) parseSessionNotice(text: sent.text)?.summary],
            [...summaries, ...summaries],
          );
          operations.dispose();
        });
      });
    }

    test("that the agent read is recorded once and never sent again", () async {
      sessions.quietness = SessionQuietness.working;
      final reaches = Completer<PluginSesoriPromptReach>();
      prompts.reaches.add(reaches.future);
      var recorded = 0;
      final delivery = service.deliver(
        sessionId: "s1",
        timing: SessionNoticeTiming.derived,
        build: () => _notice,
        onSent: () async => recorded++,
      );
      await pumpEventQueue();
      expect(recorded, 0);

      reaches.complete(PluginSesoriPromptReach.read);
      expect(await delivery, SessionNoticeOutcome.sent);
      expect(recorded, 1);
      events.idle(sessionId: "s1");
      await pumpEventQueue();
      expect(prompts.sent, hasLength(1));
    });

    test("holds later notices behind it, so a resend keeps the order they came in", () async {
      sessions.quietness = SessionQuietness.working;
      final reaches = Completer<PluginSesoriPromptReach>();
      prompts.reaches.add(reaches.future);
      Future<SessionNoticeOutcome> deliver(String summary) => service.deliver(
        sessionId: "s1",
        timing: SessionNoticeTiming.derived,
        build: () => SessionNotice(summary: summary, guidance: "", reference: null, detail: null),
        onSent: null,
      );
      final first = deliver("first");
      await pumpEventQueue();
      final second = deliver("second");
      await pumpEventQueue();
      expect(prompts.sent, hasLength(1), reason: "the first one may still be dropped");

      reaches.complete(PluginSesoriPromptReach.dropped);
      await pumpEventQueue();
      sessions.quietness = SessionQuietness.quiet;
      events.idle(sessionId: "s1");
      expect(await first, SessionNoticeOutcome.sent);
      expect(await second, SessionNoticeOutcome.sent);
      expect(
        [for (final sent in prompts.sent) parseSessionNotice(text: sent.text)?.summary],
        ["first", "first", "second"],
      );
    });
  });

  // Claude reports a notice it never wrote to the CLI, or that the CLI had not
  // read when its process exited, as failed; Pi one its turn failed before Pi
  // injected it.
  group("a notice its harness failed before the agent read it", () {
    Future<SessionNoticeOutcome> deliver({required void Function() onSent, String summary = "first"}) =>
        service.deliver(
          sessionId: "s1",
          timing: SessionNoticeTiming.derived,
          build: () => SessionNotice(summary: summary, guidance: "", reference: null, detail: null),
          onSent: () async => onSent(),
        );

    test("stays unrecorded and goes out again once a turn the agent replied in ends well", () async {
      prompts.reaches.add(Future.value(PluginSesoriPromptReach.failed));
      var recorded = 0;
      final delivery = deliver(onSent: () => recorded++);
      await pumpEventQueue();
      // The failed turn ends with an error, then its idle.
      events
        ..error(sessionId: "s1")
        ..idle(sessionId: "s1");
      await pumpEventQueue();
      expect(prompts.sent, hasLength(1), reason: "the failed turn's own idle is no sign the harness works");
      expect(recorded, 0);

      events
        ..reply(sessionId: "s1")
        ..idle(sessionId: "s1");
      expect(await delivery, SessionNoticeOutcome.sent);
      expect(prompts.sent, hasLength(2));
      expect(recorded, 1);
    });

    // As Pi reports each rejected prompt: an error, a status idle, then a
    // session idle.
    test("is not sent again while every turn keeps failing, however many idles each reports", () async {
      prompts.reaches.add(Future.value(PluginSesoriPromptReach.failed));
      var recorded = 0;
      var done = false;
      unawaited(deliver(onSent: () => recorded++).then((_) => done = true));
      await pumpEventQueue();

      for (var turn = 0; turn < 3; turn++) {
        events
          ..error(sessionId: "s1")
          ..idle(sessionId: "s1")
          ..sessionIdle(sessionId: "s1");
        await pumpEventQueue();
      }
      expect(prompts.sent, hasLength(1));
      expect(recorded, 0);
      expect(done, isFalse);

      await events.close();
      await pumpEventQueue();
      expect(done, isTrue);
      expect(recorded, 0, reason: "the outbox sends it again after the restart");
    });

    List<String?> sentSummaries() => [
      for (final sent in prompts.sent) parseSessionNotice(text: sent.text)?.summary,
    ];

    test("tries once more for each later notice, and keeps them behind it while it fails", () {
      fakeAsync((async) {
        buildInFakeZone();
        final recorded = <String>[];
        void send(String summary) {
          unawaited(deliver(onSent: () => recorded.add(summary), summary: summary));
          async.elapse(const Duration(hours: 1));
        }

        for (var attempt = 0; attempt < 3; attempt++) {
          prompts.reaches.add(Future.value(PluginSesoriPromptReach.failed));
        }
        send("first");
        expect(sentSummaries(), ["first"]);
        send("second");
        expect(sentSummaries(), ["first", "first"]);
        // Idles of failed turns are no new arrivals.
        events
          ..error(sessionId: "s1")
          ..idle(sessionId: "s1");
        async.elapse(const Duration(hours: 1));
        send("third");
        expect(sentSummaries(), ["first", "first", "first"]);
        expect(recorded, isEmpty);

        // Repaired: the next message releases them all, in order, once each.
        send("short");
        expect(sentSummaries().skip(3), ["first", "second", "third", "short"]);
        expect(recorded, ["first", "second", "third", "short"]);
        operations.dispose();
      });
    });

    test("an agent's failed opening notice goes out before the message that has it retried", () async {
      agents.openingSessionIds.add("s1");
      prompts.reaches.add(Future.value(PluginSesoriPromptReach.failed));
      final opening = service.deliverDraft(
        sessionId: "s1",
        timing: SessionNoticeTiming.derived,
        build: () async => const SessionNoticeSend(
          notice: SessionNotice(summary: "opening", guidance: "", reference: null, detail: null),
        ),
        onSent: () async => agents.openingSessionIds.remove("s1"),
        isOpeningNotice: true,
      );
      await pumpEventQueue();
      final message = deliver(onSent: () {}, summary: "message");
      expect(await opening, SessionNoticeOutcome.sent);
      expect(await message, SessionNoticeOutcome.sent);
      expect(sentSummaries(), ["opening", "opening", "message"]);
    });

    test("sent again but never confirmed holds back a later one for a minute", () {
      fakeAsync((async) {
        buildInFakeZone();
        prompts.reaches
          ..add(Future.value(PluginSesoriPromptReach.failed))
          ..add(Completer<PluginSesoriPromptReach>().future);
        unawaited(deliver(onSent: () {}));
        async.elapse(const Duration(minutes: 2));
        unawaited(deliver(onSent: () {}));
        async.elapse(const Duration(seconds: 59));
        expect(prompts.sent, hasLength(2));

        async.elapse(const Duration(seconds: 1));
        expect(prompts.sent, hasLength(3));
        operations.dispose();
      });
    });

    test("counts a turn that ends well once, however many idles it reports", () async {
      prompts.reaches
        ..add(Future.value(PluginSesoriPromptReach.failed))
        ..add(Future.value(PluginSesoriPromptReach.failed));
      var recorded = 0;
      unawaited(deliver(onSent: () => recorded++));
      await pumpEventQueue();
      events
        ..error(sessionId: "s1")
        ..idle(sessionId: "s1");
      await pumpEventQueue();

      events
        ..reply(sessionId: "s1")
        ..idle(sessionId: "s1");
      await pumpEventQueue();
      expect(prompts.sent, hasLength(2), reason: "the harness works again");
      // The resend failed too; the same turn's second idle is no new sign.
      events.sessionIdle(sessionId: "s1");
      await pumpEventQueue();
      expect(prompts.sent, hasLength(2));
      expect(recorded, 0);
    });

    // Claude reports no idle between a failed turn and a queued one that
    // then runs well.
    test("goes out again when a queued turn ends well after the failure, with no idle between", () async {
      prompts.reaches.add(Future.value(PluginSesoriPromptReach.failed));
      var recorded = 0;
      final delivery = deliver(onSent: () => recorded++);
      await pumpEventQueue();

      events
        ..error(sessionId: "s1")
        ..reply(sessionId: "s1")
        ..idle(sessionId: "s1");
      expect(await delivery, SessionNoticeOutcome.sent);
      expect(prompts.sent, hasLength(2));
      expect(recorded, 1);
    });

    test("holds later notices behind it until it went out", () async {
      prompts.reaches.add(Future.value(PluginSesoriPromptReach.failed));
      final first = deliver(onSent: () {});
      await pumpEventQueue();
      prompts.reaches.add(Future.value(PluginSesoriPromptReach.failed));
      final second = deliver(onSent: () {}, summary: "second");
      await pumpEventQueue();
      expect(sentSummaries(), ["first", "first"]);

      events
        ..reply(sessionId: "s1")
        ..idle(sessionId: "s1");
      expect(await first, SessionNoticeOutcome.sent);
      expect(await second, SessionNoticeOutcome.sent);
      expect(sentSummaries(), ["first", "first", "first", "second"]);
    });
  });

  // A harness that can neither send a Sesori prompt now nor take it into the
  // running turn defers it rather than queueing it or stopping the turn.
  group("a notice the harness defers", () {
    test("goes out at the idle a Stop ends the turn with, recorded only once really sent", () async {
      prompts.deferrals = 1;
      var recorded = 0;
      var done = false;
      final delivery = service
          .deliver(
            sessionId: "s1",
            timing: SessionNoticeTiming.derived,
            build: () => _notice,
            onSent: () async => recorded++,
          )
          .then((outcome) {
            done = true;
            return outcome;
          });
      await pumpEventQueue();
      expect(prompts.attempts, 1);
      expect(prompts.sent, isEmpty);
      expect(recorded, 0, reason: "a deferred notice is still the outbox's");
      expect(done, isFalse);

      events.idle(sessionId: "s1");
      expect(await delivery, SessionNoticeOutcome.sent);
      expect(prompts.sent, hasLength(1));
      expect(recorded, 1);
    });

    test("is left unrecorded at bridge shutdown, so the outbox sends it again after the restart", () async {
      prompts.deferrals = 1;
      var recorded = 0;
      Future<SessionNoticeOutcome> deliver() => service.deliver(
        sessionId: "s1",
        timing: SessionNoticeTiming.derived,
        build: () => _notice,
        onSent: () async => recorded++,
      );
      final delivery = deliver();
      await pumpEventQueue();

      await events.close();
      expect(await delivery, SessionNoticeOutcome.dropped);
      expect(recorded, 0);

      events = _Events();
      final operations = SessionOperationDispatcher(sessionRepository: sessions);
      addTearDown(operations.dispose);
      service = SessionNoticeService(
        sessions: sessions,
        operations: operations,
        prompts: prompts,
        events: events,
        plugins: plugins,
        tasks: tasks,
        agents: agents,
        mutations: mutations,
        aborts: aborts,
        outages: outages,
      );
      expect(await deliver(), SessionNoticeOutcome.sent);
      expect(prompts.sent, hasLength(1));
      expect(recorded, 1);
    });

    test("holds later notices behind it, so the session hears them in the order they came", () async {
      prompts.deferrals = 1;
      Future<SessionNoticeOutcome> deliver(String summary) => service.deliver(
        sessionId: "s1",
        timing: SessionNoticeTiming.derived,
        build: () => SessionNotice(summary: summary, guidance: "Fixture", reference: null, detail: null),
        onSent: null,
      );
      final first = deliver("First");
      await pumpEventQueue();
      // A steering harness would take this one into the running turn now.
      final second = deliver("Second");
      await pumpEventQueue();
      expect(prompts.attempts, 1, reason: "the second waits behind the deferred first");
      expect(prompts.sent, isEmpty);

      events.idle(sessionId: "s1");
      expect(await first, SessionNoticeOutcome.sent);
      expect(await second, SessionNoticeOutcome.sent);
      expect([for (final sent in prompts.sent) parseSessionNotice(text: sent.text)?.summary], ["First", "Second"]);
    });

    test("holds later notices for a minute at most, however long the turn runs", () {
      fakeAsync((async) {
        buildInFakeZone();
        sessions.quietness = SessionQuietness.working;
        prompts.deferrals = 1;
        void deliver({required String summary}) => unawaited(
          service.deliver(
            sessionId: "s1",
            timing: SessionNoticeTiming.derived,
            build: () => SessionNotice(summary: summary, guidance: "Fixture", reference: null, detail: null),
            onSent: null,
          ),
        );
        List<String?> sentSummaries() => [
          for (final sent in prompts.sent) parseSessionNotice(text: sent.text)?.summary,
        ];
        deliver(summary: "deferred");
        async.elapse(Duration.zero);
        for (var index = 0; index < 3; index++) {
          deliver(summary: "later $index");
        }
        async.elapse(const Duration(seconds: 59));
        expect(sentSummaries(), isEmpty);

        async.elapse(const Duration(seconds: 1));
        expect(sentSummaries(), ["later 0", "later 1", "later 2"]);

        sessions.quietness = SessionQuietness.quiet;
        events.idle(sessionId: "s1");
        async.elapse(Duration.zero);
        expect(sentSummaries(), ["later 0", "later 1", "later 2", "deferred"]);
        operations.dispose();
      });
    });

    test("lets a user's Stop past a send the harness holds while it steers", () async {
      final held = Completer<void>();
      prompts
        ..hold = held
        ..deferrals = 1;
      final delivery = _derived(service: service, sessionId: "s1");
      await pumpEventQueue();
      expect(prompts.attempts, 1);

      aborts.started(sessionId: "s1");
      var stopRan = false;
      await operations.dispatch(
        sessionId: "s1",
        operation: SessionOperation.abortSession,
        body: () async => stopRan = true,
      );
      expect(stopRan, isTrue, reason: "the Stop does not wait for the steering reply");

      // The stopped harness then answers the held send: not taken.
      held.complete();
      await pumpEventQueue();
      events.idle(sessionId: "s1");
      expect(await delivery, SessionNoticeOutcome.sent);
      expect(prompts.sent, hasLength(1));
    });

    group("whose send a user's Stop overtook", () {
      late Completer<void> held;
      late int recorded;

      /// A delivery whose send the harness still holds after the Stop ran.
      Future<({Future<SessionNoticeOutcome> delivery})> overtaken() async {
        prompts.hold = held = Completer<void>();
        recorded = 0;
        final delivery = service.deliver(
          sessionId: "s1",
          timing: SessionNoticeTiming.derived,
          build: () => _notice,
          onSent: () async => recorded++,
        );
        await pumpEventQueue();
        aborts.started(sessionId: "s1");
        await operations.dispatch(sessionId: "s1", operation: SessionOperation.abortSession, body: () async {});
        expect(held.isCompleted, isFalse, reason: "the Stop does not wait for the send");
        return (delivery: delivery);
      }

      for (final (kind, reaches) in [
        ("without saying whether its agent reads it", <Future<PluginSesoriPromptReach>>[]),
        ("and its agent reads it", [Future.value(PluginSesoriPromptReach.read)]),
      ]) {
        test("is sent once when the harness takes it after all $kind", () async {
          prompts.reaches.addAll(reaches);
          final (:delivery) = await overtaken();

          events.idle(sessionId: "s1");
          await pumpEventQueue();
          expect(prompts.attempts, 1, reason: "the first send has no answer yet");
          expect(recorded, 0);

          held.complete();
          expect(await delivery, SessionNoticeOutcome.sent);
          expect(prompts.attempts, 1);
          expect(recorded, 1);
        });
      }

      test("goes out again once when the harness took it and the Stop dropped it", () async {
        prompts.reaches.add(Future.value(PluginSesoriPromptReach.dropped));
        final (:delivery) = await overtaken();
        held.complete();
        await pumpEventQueue();
        expect(prompts.attempts, 1, reason: "it waits for the idle the Stop ends with");
        expect(recorded, 0);

        events.idle(sessionId: "s1");
        expect(await delivery, SessionNoticeOutcome.sent);
        expect(prompts.attempts, 2);
        expect(recorded, 1);
      });

      test("goes out again once when the harness refuses it, even after the Stop's idle", () async {
        final (:delivery) = await overtaken();
        events.idle(sessionId: "s1");
        await pumpEventQueue();
        held.completeError(StateError("the turn was stopped"));

        expect(await delivery, SessionNoticeOutcome.sent);
        expect(prompts.attempts, 2);
        expect(prompts.sent, hasLength(1));
        expect(recorded, 1);
      });
    });

    test("lets a user's Stop that came while the notice was built past it, unsent", () async {
      final building = Completer<void>();
      // A send would be held for good, as a harness that never answers.
      prompts.hold = Completer<void>();
      var builds = 0;
      final delivery = service.deliver(
        sessionId: "s1",
        timing: SessionNoticeTiming.derived,
        build: () async {
          if (++builds == 1) await building.future;
          return _notice;
        },
        onSent: null,
      );
      await pumpEventQueue();

      aborts.started(sessionId: "s1");
      var stopRan = false;
      final stop = operations.dispatch(
        sessionId: "s1",
        operation: SessionOperation.abortSession,
        body: () async => stopRan = true,
      );
      building.complete();
      await stop.timeout(const Duration(seconds: 2), onTimeout: () => false);
      expect(stopRan, isTrue, reason: "the Stop does not wait behind the notice's send");
      expect(prompts.attempts, 0, reason: "the notice is not sent into the stopping turn");

      prompts.hold = null;
      events.idle(sessionId: "s1");
      expect(await delivery, SessionNoticeOutcome.sent);
      expect(prompts.sent, hasLength(1));
    });

    test("lets a user's Stop that came while the notice waited for the lane past it, unsent", () async {
      final renaming = Completer<void>();
      unawaited(
        operations.dispatch(
          sessionId: "s1",
          operation: SessionOperation.renameSession,
          body: () => renaming.future,
        ),
      );
      // A send would be held for good, as a harness that never answers.
      prompts.hold = Completer<void>();
      final delivery = _derived(service: service, sessionId: "s1");
      await pumpEventQueue();

      aborts.started(sessionId: "s1");
      var stopRan = false;
      final stop = operations.dispatch(
        sessionId: "s1",
        operation: SessionOperation.abortSession,
        body: () async => stopRan = true,
      );
      renaming.complete();
      await stop.timeout(const Duration(seconds: 2), onTimeout: () => false);
      expect(stopRan, isTrue, reason: "the Stop does not wait behind the notice's send");
      expect(prompts.attempts, 0, reason: "the notice is not sent into the stopping turn");

      prompts.hold = null;
      events.idle(sessionId: "s1");
      expect(await delivery, SessionNoticeOutcome.sent);
    });

    test("is dropped once its session is deleted while it waits", () async {
      prompts.deferrals = 1;
      final delivery = _derived(service: service, sessionId: "s1");
      await pumpEventQueue();

      sessions.deleted = true;
      mutations.deleted(sessionId: "s1");
      expect(await delivery, SessionNoticeOutcome.skippedInactive);
      expect(prompts.attempts, 1);
      expect(prompts.sent, isEmpty);
    });

    test("costs nothing while its session stays busy for hours: no timer, no second try", () {
      fakeAsync((async) {
        buildInFakeZone();
        prompts.deferrals = 1;
        var done = false;
        unawaited(_derived(service: service, sessionId: "s1").then((_) => done = true));
        async.elapse(Duration.zero);
        expect(prompts.attempts, 1);

        async.elapse(const Duration(hours: 6));
        expect(prompts.attempts, 1, reason: "nothing polls the session");
        expect(async.pendingTimers, isEmpty);
        expect(done, isFalse);

        events.idle(sessionId: "s1");
        async.elapse(Duration.zero);
        expect(prompts.sent, hasLength(1), reason: "the idle ends the wait");
        operations.dispose();
      });
    });
  });

  // Sesori has nobody above it to notice that its harness doesn't start.
  group("while Sesori's own harness fails", () {
    late List<int> triedAt;
    late List<String> recorded;

    setUp(() {
      triedAt = [];
      recorded = [];
      agents.pivotSessionIds.add("s1");
    });

    void send({required String summary}) => unawaited(
      service.deliver(
        sessionId: "s1",
        timing: SessionNoticeTiming.derived,
        build: () => SessionNotice(summary: summary, guidance: "", reference: null, detail: null),
        onSent: () async => recorded.add(summary),
      ),
    );

    void elapseMinutes({required FakeAsync async, required int minutes}) {
      for (var minute = 0; minute < minutes; minute++) {
        final before = prompts.attempts;
        async.elapse(const Duration(minutes: 1));
        if (prompts.attempts > before) triedAt.add(async.elapsed.inMinutes);
      }
    }

    void failsEvery({required bool atTheSend, required int times}) {
      for (var attempt = 0; attempt < times; attempt++) {
        if (atTheSend) {
          prompts.failures.add(StateError("exit 1"));
        } else {
          prompts.reaches.add(Future.value(PluginSesoriPromptReach.failed));
        }
      }
    }

    for (final (name, atTheSend) in [("refuses the notice", true), ("fails before Sesori read it", false)]) {
      test("one that $name is tried after 1, 3 and 8 minutes, then every 30, and gets it once", () {
        fakeAsync((async) {
          buildInFakeZone();
          failsEvery(atTheSend: atTheSend, times: 6);
          send(summary: "first");
          async.flushMicrotasks();
          expect(prompts.attempts, 1);

          elapseMinutes(async: async, minutes: 98);
          expect(triedAt, [1, 3, 8, 38, 68, 98]);
          expect(recorded, ["first"]);

          elapseMinutes(async: async, minutes: 120);
          expect(prompts.attempts, 7);
          operations.dispose();
        });
      });
    }

    test("a later notice waits behind the first without a start of its own", () {
      fakeAsync((async) {
        buildInFakeZone();
        failsEvery(atTheSend: true, times: 2);
        send(summary: "first");
        async.flushMicrotasks();
        send(summary: "second");
        async.flushMicrotasks();
        expect(prompts.attempts, 1);

        elapseMinutes(async: async, minutes: 2);
        expect(prompts.attempts, 2);
        elapseMinutes(async: async, minutes: 1);
        expect(recorded, ["first", "second"]);
        expect(prompts.sent, hasLength(2));
        operations.dispose();
      });
    });

    test("a harness that turns ready, or a turn of the user's that ends well, has it sent at once", () {
      for (final signal in <void Function()>[
        () => service.retryFailed(),
        () => events
          ..reply(sessionId: "s1")
          ..idle(sessionId: "s1"),
      ]) {
        fakeAsync((async) {
          buildInFakeZone();
          recorded.clear();
          failsEvery(atTheSend: true, times: 1);
          send(summary: "first");
          async.flushMicrotasks();
          expect(recorded, isEmpty);

          signal();
          async.flushMicrotasks();
          expect(recorded, ["first"]);
          operations.dispose();
        });
      }
    });

    test("a notice the harness may have is never tried by the clock", () {
      fakeAsync((async) {
        buildInFakeZone();
        prompts.reaches.add(Future.value(PluginSesoriPromptReach.uncertain));
        send(summary: "first");
        async.elapse(const Duration(hours: 3));
        expect(prompts.attempts, 1);

        sessions.mayHave = true;
        prompts.failures.add(StateError("no answer"));
        service.retryFailed();
        async.elapse(const Duration(hours: 3));
        expect(prompts.attempts, 2);
        operations.dispose();
      });
    });

    test("one that waits ends within a minute once Sesori moved to another session", () {
      fakeAsync((async) {
        buildInFakeZone();
        failsEvery(atTheSend: true, times: 4);
        send(summary: "first");
        async.elapse(const Duration(minutes: 9));
        expect(prompts.attempts, 4);

        agents.pivotSessionIds.remove("s1");
        async.elapse(const Duration(minutes: 1));
        // Nothing of it is left here, or it would go out twice.
        agents.pivotSessionIds.add("s1");
        async.elapse(const Duration(hours: 3));
        expect(prompts.attempts, 4);
        operations.dispose();
      });
    });

    test("one that isn't set up starts nothing: the notice is dropped, as an agent's is", () async {
      plugins.blocker = HarnessStartBlocker.signInRequired;
      prompts.failures.add(StateError("signed out"));
      expect(await _derived(service: service, sessionId: "s1"), SessionNoticeOutcome.dropped);
    });

    test("an agent's harness is not tried by the clock", () {
      fakeAsync((async) {
        buildInFakeZone();
        agents.pivotSessionIds.clear();
        failsEvery(atTheSend: false, times: 1);
        send(summary: "first");
        async.elapse(const Duration(hours: 3));
        expect(prompts.attempts, 1);
        operations.dispose();
      });
    });
  });

  group("noticeReaches", () {
    late List<String> reaches;

    setUp(() {
      reaches = [];
      final subscription = service.noticeReaches.listen(
        (reach) => reaches.add(switch (reach) {
          SessionNoticeReached(:final sessionId) => "$sessionId reached",
          SessionNoticeBlocked(:final sessionId, :final notice, :final cause) =>
            "$sessionId blocked, ${cause.name}: ${notice.summary}",
        }),
      );
      addTearDown(subscription.cancel);
    });

    test("a sent notice reached the agent", () async {
      await _derived(service: service, sessionId: "s1");
      await pumpEventQueue();
      expect(reaches, ["s1 reached"]);
    });

    test("a refused notice is blocked", () async {
      prompts.failures.add(StateError("signed out"));
      expect(await _derived(service: service, sessionId: "s1"), SessionNoticeOutcome.dropped);
      await pumpEventQueue();
      expect(reaches, ["s1 blocked, failed: ${_notice.summary}"]);
    });

    test("one an old process refused is blocked by it, until it goes out", () async {
      prompts.failures.add(
        SessionPromptRefusedException(
          cause: LeftBehindHarnessException(userFacingReason: "Still running.", ended: Future.value(true)),
          causeStackTrace: StackTrace.empty,
        ),
      );
      await _derived(service: service, sessionId: "s1");
      await pumpEventQueue();
      expect(reaches, ["s1 blocked, oldProcess: ${_notice.summary}", "s1 reached"]);
    });

    test("one the harness took is blocked until its agent read it", () async {
      final reach = Completer<PluginSesoriPromptReach>();
      prompts.reaches.add(reach.future);
      final delivery = _derived(service: service, sessionId: "s1");
      await pumpEventQueue();
      expect(reaches, ["s1 blocked, unconfirmed: ${_notice.summary}"]);

      reach.complete(PluginSesoriPromptReach.read);
      await delivery;
      await pumpEventQueue();
      expect(reaches.last, "s1 reached");
    });

    test("a turn that ends well after a failure reached the agent, also when nothing is left to send", () async {
      prompts.reaches.add(Future.value(PluginSesoriPromptReach.failed));
      SessionNotice? notice = _notice;
      final delivery = service.deliver(
        sessionId: "s1",
        timing: SessionNoticeTiming.derived,
        build: () => notice,
        onSent: null,
      );
      await pumpEventQueue();
      notice = null;
      events
        ..reply(sessionId: "s1")
        ..idle(sessionId: "s1");
      expect(await delivery, SessionNoticeOutcome.nothingToSend);
      await pumpEventQueue();
      expect(reaches, [
        "s1 blocked, unconfirmed: ${_notice.summary}",
        "s1 blocked, failed: ${_notice.summary}",
        "s1 reached",
      ]);
    });

    test("one whose send a Stop overtook is blocked", () async {
      prompts.hold = Completer<void>();
      unawaited(_derived(service: service, sessionId: "s1"));
      await pumpEventQueue();
      expect(reaches, isEmpty);

      aborts.started(sessionId: "s1");
      await pumpEventQueue();
      expect(reaches, ["s1 blocked, unconfirmed: ${_notice.summary}"]);
    });

    test("one that waits for a turn, or ends with the bridge while it does, is neither", () async {
      prompts.deferrals = 1;
      final delivery = _derived(service: service, sessionId: "s1");
      await pumpEventQueue();
      await events.close();
      expect(await delivery, SessionNoticeOutcome.dropped);
      await pumpEventQueue();
      expect(reaches, isEmpty);
    });
  });

  group("a notice refused because an earlier bridge's harness process still runs", () {
    SessionPromptRefusedException refusal({Future<bool>? ended}) => SessionPromptRefusedException(
      cause: LeftBehindHarnessException(userFacingReason: "Still running.", ended: ended ?? Future.value(false)),
      causeStackTrace: StackTrace.empty,
    );
    List<String?> sentSummaries() => [for (final sent in prompts.sent) parseSessionNotice(text: sent.text)?.summary];

    test("tries again each minute and goes out once, before a later one, recorded only then", () {
      fakeAsync((async) {
        buildInFakeZone();
        prompts.failures.addAll([refusal(), refusal(), refusal()]);
        final recorded = <String>[];
        void deliver({required String summary}) => unawaited(
          service.deliver(
            sessionId: "s1",
            timing: SessionNoticeTiming.derived,
            build: () => SessionNotice(summary: summary, guidance: "Fixture", reference: null, detail: null),
            onSent: () async => recorded.add(summary),
          ),
        );
        deliver(summary: "first");
        async.elapse(const Duration(seconds: 1));
        deliver(summary: "second");
        async.elapse(const Duration(seconds: 58));
        expect(prompts.attempts, 1);

        async.elapse(const Duration(minutes: 2));
        expect(prompts.attempts, 3, reason: "the second never tries ahead of the first");
        expect(recorded, isEmpty);

        async.elapse(const Duration(hours: 1));
        expect(sentSummaries(), ["first", "second"]);
        expect(recorded, ["first", "second"]);
        operations.dispose();
      });
    });

    test("goes out as soon as the attempt to end the process succeeds", () async {
      final ended = Completer<bool>();
      prompts.failures.add(refusal(ended: ended.future));
      final delivery = _derived(service: service, sessionId: "s1");
      await pumpEventQueue();
      expect(prompts.sent, isEmpty);

      ended.complete(true);
      expect(await delivery, SessionNoticeOutcome.sent);
      expect(prompts.attempts, 2);
    });

    test("tries again at an idle", () async {
      prompts.failures.add(refusal());
      final delivery = _derived(service: service, sessionId: "s1");
      await pumpEventQueue();
      expect(prompts.sent, isEmpty);

      events.idle(sessionId: "s1");
      expect(await delivery, SessionNoticeOutcome.sent);
    });

    test("keeps an agent's opening notice first", () {
      fakeAsync((async) {
        buildInFakeZone();
        agents.openingSessionIds.add("s1");
        prompts.failures.addAll([refusal(), refusal()]);
        unawaited(_derived(service: service, sessionId: "s1"));
        async.elapse(Duration.zero);
        unawaited(
          service.deliverDraft(
            sessionId: "s1",
            timing: SessionNoticeTiming.afterTurn,
            build: () async => const SessionNoticeSend(
              notice: SessionNotice(summary: "opening", guidance: "Fixture", reference: null, detail: null),
            ),
            onSent: () async => agents.openingSessionIds.remove("s1"),
            isOpeningNotice: true,
          ),
        );
        async.elapse(const Duration(hours: 1));
        expect(sentSummaries(), ["opening", _notice.summary]);
        operations.dispose();
      });
    });

    test("is told apart from any other refusal, which drops the notice", () async {
      prompts.failures.add(
        const SessionPromptRefusedException(
          cause: PluginRefusalException(operation: "sendPrompt", userFacingReason: "No credits left.", cause: null),
          causeStackTrace: StackTrace.empty,
        ),
      );
      var recorded = false;
      final outcome = await service.deliver(
        sessionId: "s1",
        timing: SessionNoticeTiming.derived,
        build: () => _notice,
        onSent: () async => recorded = true,
      );

      expect(outcome, SessionNoticeOutcome.dropped);
      expect(recorded, isFalse);
      expect(prompts.attempts, 1);
    });
  });

  test("a quiet session gets the notice at once, as a bridge notice prompt", () async {
    expect(await _derived(service: service, sessionId: "s1"), SessionNoticeOutcome.sent);

    final sent = prompts.sent.single;
    expect(sent.mark, isA<PromptStampNotice>());
    expect(sent.text, contains("You allowed pausing “Nightly”."));
    expect(sent.text, contains("The change is saved."));
    expect(parseSessionNotice(text: sent.text)?.reference, isNull);
  });

  test("a notice runs on the model and effort the session has stored when it is sent", () async {
    sessions.promptDefaults = const SessionPromptDefaults(
      agent: null,
      model: AgentModel(providerID: "openai", modelID: "gpt-6.3-astra", variant: "high"),
    );

    expect(await _derived(service: service, sessionId: "s1"), SessionNoticeOutcome.sent);

    final sent = prompts.sent.single;
    expect(sent.model, const PromptModel(providerID: "openai", modelID: "gpt-6.3-astra"));
    expect(sent.variant, const SessionVariant(id: "high"));
  });

  test("a page notice carries its page reference into the frame", () async {
    await service.deliver(
      sessionId: "s1",
      build: () => const SessionNotice(
        summary: "You answered “Palette”.",
        guidance: "Fixture",
        reference: SessionNoticePage(requestId: "sesori-page-1"),
        detail: null,
      ),
      timing: SessionNoticeTiming.derived,
      onSent: null,
    );

    expect(
      parseSessionNotice(text: prompts.sent.single.text),
      (summary: "You answered “Palette”.", reference: const SessionNoticePage(requestId: "sesori-page-1"), frame: null),
    );
  });

  test("a notice's detail goes into the frame and the stamp its live echo reads", () async {
    const detail = SesoriNotice.harnessSet(pluginId: "fixture-plugin", harnessName: "Fixture");
    await service.deliver(
      sessionId: "s1",
      build: () => const SessionNotice(
        summary: "Sesori now runs on Fixture.",
        guidance: "Fixture",
        reference: null,
        detail: detail,
      ),
      timing: SessionNoticeTiming.derived,
      onSent: null,
    );

    final sent = prompts.sent.single;
    expect(sent.mark, isA<PromptStampNotice>().having((mark) => mark.detail, "detail", detail));
    final frame = parseSessionNotice(text: sent.text)?.frame;
    expect(frame?.kind, "harnessSet");
    expect(frame?.payload, {"pluginId": "fixture-plugin", "harnessName": "Fixture"});
  });

  test("a steering harness takes the notice into the running turn", () async {
    sessions.quietness = SessionQuietness.working;

    await _derived(service: service, sessionId: "s1");

    expect(prompts.sent, hasLength(1));
  });

  test("a harness that stops its turn gets the notice once the session is quiet", () async {
    plugins.handling = PluginBusyPromptHandling.stopTurn;
    sessions.quietness = SessionQuietness.working;
    var done = false;
    final delivery = _derived(service: service, sessionId: "s1").then((_) => done = true);
    await pumpEventQueue();
    expect(prompts.sent, isEmpty);

    // A new turn started before the lane re-checked: it waits for that one.
    events.idle(sessionId: "s1");
    await pumpEventQueue();
    expect(prompts.sent, isEmpty);
    expect(done, isFalse);

    sessions.quietness = SessionQuietness.quiet;
    events.idle(sessionId: "other");
    await pumpEventQueue();
    expect(prompts.sent, isEmpty);

    events.idle(sessionId: "s1");
    await delivery;
    expect(prompts.sent, hasLength(1));
  });

  test("a draft that waits builds again at the session's next idle, or once its wait passes", () async {
    final drafts = <SessionNoticeDraft>[
      const SessionNoticeWait(atMost: null),
      const SessionNoticeWait(atMost: Duration(milliseconds: 20)),
      const SessionNoticeSend(notice: _notice),
    ];
    var builds = 0;
    final delivery = service.deliverDraft(
      sessionId: "s1",
      timing: SessionNoticeTiming.afterTurn,
      build: () async {
        builds++;
        return drafts.removeAt(0);
      },
      onSent: null,
      isOpeningNotice: false,
    );
    await pumpEventQueue();
    expect(builds, 1);
    expect(prompts.sent, isEmpty);

    // The idle builds again; the timed wait then needs no idle.
    events.idle(sessionId: "s1");
    expect(await delivery, SessionNoticeOutcome.sent);
    expect(builds, 3);
    expect(prompts.sent, hasLength(1));
  });

  test("a source error while the notice waits neither escapes nor drops it", () async {
    plugins.handling = PluginBusyPromptHandling.stopTurn;
    sessions.quietness = SessionQuietness.working;
    final delivery = _derived(service: service, sessionId: "s1");
    await pumpEventQueue();

    events.fail();
    await pumpEventQueue();
    sessions.quietness = SessionQuietness.quiet;
    events.idle(sessionId: "s1");
    await delivery;
    expect(prompts.sent, hasLength(1));
  });

  test("a scheduled run's session hears the notice only after its turn, even on a steering harness", () async {
    tasks.runSessionIds = {"s1"};
    sessions.quietness = SessionQuietness.working;
    final delivery = _derived(service: service, sessionId: "s1");
    await pumpEventQueue();
    expect(prompts.sent, isEmpty);

    sessions.quietness = SessionQuietness.quiet;
    events.idle(sessionId: "s1");
    await delivery;
    expect(prompts.sent, hasLength(1));
  });

  test("a session waiting on the user gets the notice after it is answered", () async {
    sessions.quietness = SessionQuietness.awaitingUser;
    final delivery = _derived(service: service, sessionId: "s1");
    await pumpEventQueue();
    expect(prompts.sent, isEmpty);

    sessions.quietness = SessionQuietness.quiet;
    events.idle(sessionId: "s1");
    await delivery;
    expect(prompts.sent, hasLength(1));
  });

  test("a notice due during a permission joins the running turn once the permission is answered", () async {
    sessions.quietness = SessionQuietness.awaitingUser;
    final delivery = _derived(service: service, sessionId: "s1");
    await pumpEventQueue();
    expect(prompts.sent, isEmpty);

    // A sub-agent's permission elsewhere wakes nothing.
    sessions.quietness = SessionQuietness.working;
    events.permissionReplied(sessionId: "other", displaySessionId: "other");
    await pumpEventQueue();
    expect(prompts.sent, isEmpty);

    // The turn goes on after the answer, with no idle in sight.
    events.permissionReplied(sessionId: "s1", displaySessionId: "s1-child");
    expect(await delivery, SessionNoticeOutcome.sent);
    expect(prompts.sent, hasLength(1));
  });

  test("an archived or deleted session, or a retired agent's, gets nothing", () async {
    sessions.archived = true;
    expect(await _derived(service: service, sessionId: "s1"), SessionNoticeOutcome.skippedInactive);
    sessions.archived = false;
    expect(await _derived(service: service, sessionId: "missing"), SessionNoticeOutcome.skippedInactive);
    agents.retiredSessionIds.add("s1");
    expect(await _derived(service: service, sessionId: "s1"), SessionNoticeOutcome.skippedInactive);

    expect(prompts.sent, isEmpty);
  });

  test("a notice whose session read fails is dropped without throwing", () async {
    sessions.catalogFailure = StateError("database is closed");

    expect(await _derived(service: service, sessionId: "s1"), SessionNoticeOutcome.dropped);
    expect(prompts.sent, isEmpty);
  });

  test("a paused agent's session gets the notice only once it is resumed", () async {
    agents.pausedSessionIds.add("s1");
    final delivery = _derived(service: service, sessionId: "s1");
    await pumpEventQueue();
    events.idle(sessionId: "s1");
    await pumpEventQueue();
    expect(prompts.sent, isEmpty);

    agents.pausedSessionIds.clear();
    events.idle(sessionId: "s1");
    expect(await delivery, SessionNoticeOutcome.sent);
    expect(prompts.sent, hasLength(1));
  });

  group("an agent waiting for its opening notice hears it before anything else", () {
    // Each kind of notice that can reach an agent moved to a new session, with
    // the timing its service delivers it at. All go through this one gate.
    final kinds = [
      (kind: "a wake-up", timing: SessionNoticeTiming.derived),
      (kind: "a duty fire", timing: SessionNoticeTiming.afterTurn),
      (kind: "a pull request report", timing: SessionNoticeTiming.derived),
      (kind: "a question-page answer", timing: SessionNoticeTiming.derived),
      (kind: "a work-list change", timing: SessionNoticeTiming.derived),
      (kind: "a message", timing: SessionNoticeTiming.derived),
      (kind: "a check-in", timing: SessionNoticeTiming.afterTurn),
    ];

    Future<SessionNoticeOutcome> deliver({required String summary, required SessionNoticeTiming timing}) =>
        service.deliver(
          sessionId: "s1",
          timing: timing,
          build: () => SessionNotice(summary: summary, guidance: "Fixture", reference: null, detail: null),
          onSent: null,
        );

    Future<SessionNoticeOutcome> deliverOpening() => service.deliverDraft(
      sessionId: "s1",
      timing: SessionNoticeTiming.afterTurn,
      build: () async => const SessionNoticeSend(
        notice: SessionNotice(summary: "the opening", guidance: "Fixture", reference: null, detail: null),
      ),
      onSent: () async => agents.openingSessionIds.remove("s1"),
      isOpeningNotice: true,
    );

    List<String?> sentSummaries() => [for (final sent in prompts.sent) parseSessionNotice(text: sent.text)?.summary];

    for (final (:kind, :timing) in kinds) {
      test(kind, () async {
        // As while a moved agent's summary still runs: its opening waits.
        agents.openingSessionIds.add("s1");
        final held = deliver(summary: kind, timing: timing);
        await pumpEventQueue();
        events.idle(sessionId: "s1");
        await pumpEventQueue();
        expect(prompts.sent, isEmpty);

        expect(await deliverOpening(), SessionNoticeOutcome.sent);
        expect(sentSummaries(), ["the opening"]);

        // The idle after the opening's turn sends it.
        events.idle(sessionId: "s1");
        expect(await held, SessionNoticeOutcome.sent);
        expect(sentSummaries(), ["the opening", kind]);
      });
    }

    test("an opening never confirmed holds the others back for a minute, and is not sent again", () {
      fakeAsync((async) {
        buildInFakeZone();
        agents.openingSessionIds.add("s1");
        prompts.reaches.add(Completer<PluginSesoriPromptReach>().future);
        unawaited(deliverOpening());
        async.elapse(const Duration(seconds: 50));
        unawaited(deliver(summary: "first", timing: SessionNoticeTiming.derived));
        async.elapse(const Duration(seconds: 9));
        expect(sentSummaries(), ["the opening"]);

        async.elapse(const Duration(seconds: 1));
        expect(sentSummaries(), ["the opening", "first"]);
        unawaited(deliver(summary: "second", timing: SessionNoticeTiming.derived));
        // As when the agent is resumed, or its startup pass runs.
        unawaited(deliverOpening());
        events.idle(sessionId: "s1");
        async.elapse(const Duration(hours: 1));
        expect(sentSummaries(), ["the opening", "first", "second"]);
        expect(agents.openingSessionIds, {"s1"}, reason: "unconfirmed, so a restart still delivers it");
        operations.dispose();
      });
    });

    for (final reach in [PluginSesoriPromptReach.dropped, PluginSesoriPromptReach.failed]) {
      test("an opening ${reach.name} after a minute goes out again before any later notice", () {
        fakeAsync((async) {
          buildInFakeZone();
          agents.openingSessionIds.add("s1");
          final reaches = Completer<PluginSesoriPromptReach>();
          prompts.reaches.add(reaches.future);
          // The later notice has only a failed opening tried again, and that fails too.
          final failed = reach == PluginSesoriPromptReach.failed;
          if (failed) prompts.reaches.add(Future.value(reach));
          final attempts = ["the opening", if (failed) "the opening"];
          unawaited(deliverOpening());
          async.elapse(const Duration(minutes: 2));

          reaches.complete(reach);
          async.elapse(Duration.zero);
          unawaited(deliver(summary: "later", timing: SessionNoticeTiming.derived));
          async.elapse(const Duration(minutes: 5));
          expect(sentSummaries(), attempts);

          events
            ..reply(sessionId: "s1")
            ..idle(sessionId: "s1");
          async.elapse(const Duration(minutes: 5));
          expect(sentSummaries(), [...attempts, "the opening", "later"]);
          operations.dispose();
        });
      });
    }

    test("notices held for longer than a minute still go out in the order they came", () {
      fakeAsync((async) {
        buildInFakeZone();
        // As while a moved agent's summary runs.
        agents.openingSessionIds.add("s1");
        async.elapse(const Duration(seconds: 50));
        unawaited(deliver(summary: "first", timing: SessionNoticeTiming.derived));
        async.elapse(const Duration(seconds: 10));
        unawaited(deliver(summary: "second", timing: SessionNoticeTiming.derived));
        async.elapse(const Duration(seconds: 55));
        unawaited(deliverOpening());
        async.elapse(Duration.zero);
        sessions.quietness = SessionQuietness.working;
        async.elapse(const Duration(minutes: 2));
        expect(sentSummaries(), ["the opening", "first", "second"]);
        operations.dispose();
      });
    });

    test("the held notices go out after the opening in the order they came", () async {
      agents.openingSessionIds.add("s1");
      final held = [for (final (:kind, :timing) in kinds) deliver(summary: kind, timing: timing)];
      await pumpEventQueue();
      expect(prompts.sent, isEmpty);

      await deliverOpening();
      events.idle(sessionId: "s1");
      await Future.wait(held);
      expect(sentSummaries(), ["the opening", for (final (:kind, timing: _) in kinds) kind]);
    });
  });

  test("a session archived while the notice waits gets nothing", () async {
    sessions.quietness = SessionQuietness.awaitingUser;
    final delivery = _derived(service: service, sessionId: "s1");
    await pumpEventQueue();

    sessions.archived = true;
    events.idle(sessionId: "s1");
    expect(await delivery, SessionNoticeOutcome.skippedInactive);
    expect(prompts.sent, isEmpty);
  });

  test("a waiting notice is dropped without throwing when the bridge shuts down", () async {
    sessions.quietness = SessionQuietness.awaitingUser;
    final delivery = _derived(service: service, sessionId: "s1");
    await pumpEventQueue();

    await events.close();
    expect(await delivery, SessionNoticeOutcome.dropped);
    expect(prompts.sent, isEmpty);
  });

  test("a shutdown while a notice is being built neither escapes nor stops the send", () async {
    final building = Completer<void>();
    final delivery = service.deliver(
      sessionId: "s1",
      timing: SessionNoticeTiming.derived,
      build: () async {
        await building.future;
        return _notice;
      },
      onSent: null,
    );
    await pumpEventQueue();

    // Nothing waits for an idle now, so the shutdown error has no listener.
    await events.close();
    building.complete();
    expect(await delivery, SessionNoticeOutcome.sent);
  });

  test("an after-turn notice waits for the turn even on a steering harness", () async {
    sessions.quietness = SessionQuietness.working;
    final delivery = service.deliver(
      sessionId: "s1",
      timing: SessionNoticeTiming.afterTurn,
      build: () => _notice,
      onSent: null,
    );
    await pumpEventQueue();
    expect(prompts.sent, isEmpty);

    sessions.quietness = SessionQuietness.quiet;
    events.idle(sessionId: "s1");
    expect(await delivery, SessionNoticeOutcome.sent);
    expect(prompts.sent, hasLength(1));
  });

  test("a notice that puts itself off does not hold back later ones while the session is quiet", () async {
    sessions.quietness = SessionQuietness.working;
    final reaches = Completer<PluginSesoriPromptReach>();
    prompts.reaches.add(reaches.future);
    final outcomes = <String>[];
    void deliver({required String name, required Future<SessionNoticeDraft> Function() build}) => unawaited(
      service
          .deliverDraft(
            sessionId: "s1",
            timing: SessionNoticeTiming.derived,
            build: build,
            onSent: null,
            isOpeningNotice: false,
          )
          .then((_) => outcomes.add(name)),
    );
    deliver(
      name: "first",
      build: () async => const SessionNoticeSend(notice: _notice),
    );
    await pumpEventQueue();
    deliver(
      name: "put off",
      build: () async => const SessionNoticeWait(atMost: Duration(minutes: 1)),
    );
    await pumpEventQueue();
    deliver(
      name: "later",
      build: () async => const SessionNoticeSend(notice: _notice),
    );
    await pumpEventQueue();
    expect(prompts.sent, hasLength(1), reason: "both wait behind the unconfirmed one");

    sessions.quietness = SessionQuietness.quiet;
    reaches.complete(PluginSesoriPromptReach.read);
    await pumpEventQueue();
    expect(outcomes, ["first", "later"]);
  });

  // As after a bridge restart: the restart notice comes while the harness still
  // holds the first one, and the turn that one opened goes on for long.
  test("an after-turn notice queued behind an unconfirmed one does not hold back later ones for the turn", () async {
    sessions.quietness = SessionQuietness.working;
    final reaches = Completer<PluginSesoriPromptReach>();
    prompts.reaches.add(reaches.future);
    final outcomes = <String>[];
    void deliver({required String name, required SessionNoticeTiming timing}) => unawaited(
      service
          .deliver(sessionId: "s1", timing: timing, build: () => _notice, onSent: () async {})
          .then((_) => outcomes.add(name)),
    );
    deliver(name: "first", timing: SessionNoticeTiming.derived);
    await pumpEventQueue();
    deliver(name: "restart", timing: SessionNoticeTiming.afterTurn);
    await pumpEventQueue();
    deliver(name: "later", timing: SessionNoticeTiming.derived);
    await pumpEventQueue();
    expect(prompts.sent, hasLength(1), reason: "both wait behind the unconfirmed one");

    reaches.complete(PluginSesoriPromptReach.read);
    await pumpEventQueue();
    expect(outcomes, ["first", "later"], reason: "the later one goes into the running turn");

    sessions.quietness = SessionQuietness.quiet;
    events.idle(sessionId: "s1");
    await pumpEventQueue();
    expect(outcomes, ["first", "later", "restart"]);
    expect(prompts.sent, hasLength(3));
  });

  group("while its agent is out of usage", () {
    // On this computer's clock, as a harness reports a reset.
    final start = DateTime.utc(2026, 12, 31, 18);
    final reset = start.add(const Duration(hours: 2));

    void run(void Function(FakeAsync async) body) => fakeAsync((async) {
      buildInFakeZone();
      body(async);
    }, initialTime: start);

    void notify({
      required String summary,
      String sessionId = "s1",
      SessionNoticeTiming timing = SessionNoticeTiming.derived,
    }) => unawaited(
      service.deliver(
        sessionId: sessionId,
        timing: timing,
        build: () => SessionNotice(summary: summary, guidance: "Fixture", reference: null, detail: null),
        onSent: null,
      ),
    );

    List<String> sent() => [
      for (final prompt in prompts.sent)
        for (final summary in ["First", "Second", "Third", "Fourth"])
          if (prompt.text.contains(summary)) summary,
    ];

    void usedUp({required DateTime? resetAt, String? limitedModel}) =>
        outages.bySession["s1"] = AgentOutageUsedUp(resetAt: resetAt, limitedModel: limitedModel);

    test("everything waits until just after the reset, then goes out in order ahead of a Continue.", () {
      run((async) {
        usedUp(resetAt: reset);
        notify(summary: "First");
        async.elapse(const Duration(seconds: 20));
        notify(summary: "Second", timing: SessionNoticeTiming.afterTurn);
        async.elapse(const Duration(seconds: 25));
        notify(summary: "Third");
        async.elapse(reset.difference(clock.now()));
        expect(sent(), isEmpty);
        async.elapse(const Duration(seconds: 59));
        expect(sent(), isEmpty, reason: "a harness asked too early would name tomorrow's reset");
        async.elapse(const Duration(seconds: 1));
        // A "Continue." comes two minutes after the reset at the earliest.
        expect(sent(), ["First", "Second", "Third"]);
      });
    });

    test("they go out in order within a minute once the agent is on another account", () {
      run((async) {
        usedUp(resetAt: reset);
        notify(summary: "First");
        async.elapse(const Duration(seconds: 40));
        notify(summary: "Second");
        async.elapse(const Duration(minutes: 5));
        expect(sent(), isEmpty);
        outages.bySession.clear();
        async.elapse(const Duration(minutes: 1));
        expect(sent(), ["First", "Second"]);
      });
    });

    test("with no known reset one goes out every 30 minutes, and the rest once it works", () {
      run((async) {
        usedUp(resetAt: null);
        for (final summary in ["First", "Second", "Third", "Fourth"]) {
          notify(summary: summary);
          async.elapse(const Duration(seconds: 1));
        }
        async.elapse(const Duration(minutes: 29));
        expect(sent(), isEmpty);
        async.elapse(const Duration(minutes: 2));
        expect(sent(), ["First"]);
        async.elapse(const Duration(minutes: 28));
        expect(sent(), ["First"]);
        async.elapse(const Duration(minutes: 2));
        expect(sent(), ["First", "Second"]);
        outages.bySession.clear();
        async.elapse(const Duration(minutes: 1));
        expect(sent(), ["First", "Second", "Third", "Fourth"]);
      });
    });

    test("a used-up model holds only an agent that uses it", () {
      run((async) {
        usedUp(resetAt: reset, limitedModel: "opus");
        SessionPromptDefaults on(String modelId) => SessionPromptDefaults(
          agent: null,
          model: AgentModel(providerID: "anthropic", modelID: modelId, variant: null),
          fastMode: false,
        );
        sessions.promptDefaults = on("opus");
        notify(summary: "First");
        async.elapse(const Duration(minutes: 5));
        expect(sent(), isEmpty);
        sessions.promptDefaults = on("sonnet");
        async.elapse(const Duration(minutes: 1));
        expect(sent(), ["First"]);
      });
    });

    test("another agent's notices go out", () {
      run((async) {
        sessions.known.add("s2");
        usedUp(resetAt: reset);
        notify(summary: "First");
        notify(summary: "Second", sessionId: "s2");
        async.flushMicrotasks();
        expect(sent(), ["Second"]);
      });
    });

    for (final isKnownBefore in [true, false]) {
      test("one its harness failed on goes out after the reset too, limit known before that: $isKnownBefore", () {
        run((async) {
          final reach = Completer<PluginSesoriPromptReach>();
          prompts.reaches.add(reach.future);
          notify(summary: "First");
          async.flushMicrotasks();
          void runOut() {
            usedUp(resetAt: reset);
            events.usedUp(sessionId: "s1");
            async.elapse(const Duration(seconds: 30));
          }

          if (isKnownBefore) runOut();
          reach.complete(PluginSesoriPromptReach.failed);
          async.elapse(const Duration(seconds: 30));
          if (!isKnownBefore) runOut();
          async.elapse(const Duration(hours: 1));
          expect(sent(), ["First"]);
          async.elapse(const Duration(hours: 3));
          expect(sent(), ["First", "First"]);
        });
      });
    }

    test("another model's limit does not send a notice again that its harness failed on, a later own one does", () {
      run((async) {
        sessions.promptDefaults = const SessionPromptDefaults(
          agent: null,
          model: AgentModel(providerID: "anthropic", modelID: "sonnet", variant: null),
          fastMode: false,
        );
        prompts.reaches.add(Future.value(PluginSesoriPromptReach.failed));
        notify(summary: "First");
        async.flushMicrotasks();
        usedUp(resetAt: reset, limitedModel: "opus");
        events.usedUp(sessionId: "s1");
        async.elapse(const Duration(hours: 1));
        expect(sent(), ["First"]);
        usedUp(resetAt: reset, limitedModel: "sonnet");
        events.usedUp(sessionId: "s1");
        async.elapse(const Duration(hours: 3));
        expect(sent(), ["First", "First"]);
      });
    });

    test("a kept notice waits across a bridge restart and goes out once", () async {
      final db = createTestDatabase();
      addTearDown(db.close);
      await insertTestSession(
        db: db,
        sessionId: "s1",
        backendSessionId: "backend-s1",
        pluginId: "claude",
        projectId: "/fixture",
        isDedicated: false,
        createdAt: 1,
        worktreePath: null,
        baseBranch: null,
        baseCommit: null,
        agent: null,
        agentModel: null,
      );
      run((async) {
        usedUp(resetAt: reset);
        final before = testKeptNotices(notices: service, database: db);
        unawaited(
          before.deliver(
            sessionId: "s1",
            timing: SessionNoticeTiming.derived,
            kind: KeptNoticeKind.page,
            notice: const SessionNotice(summary: "First", guidance: "Fixture", reference: null, detail: null),
            secretId: null,
          ),
        );
        async.elapse(const Duration(minutes: 5));
        unawaited(events.close());
        async.elapse(const Duration(minutes: 5));
        expect(sent(), isEmpty);

        buildInFakeZone();
        unawaited(testKeptNotices(notices: service, database: db).resumePending());
        async.elapse(const Duration(hours: 1));
        expect(sent(), isEmpty);
        async.elapse(const Duration(hours: 5));
        expect(sent(), ["First"]);
      });
    });

    test("what waits for a session its agent moved away from never starts a turn there", () {
      run((async) {
        agents.pivotSessionIds.add("s1");
        usedUp(resetAt: reset);
        notify(summary: "First");
        async.elapse(const Duration(minutes: 5));
        agents.pivotSessionIds.remove("s1");
        outages.bySession.clear();
        async.elapse(const Duration(hours: 3));
        expect(sent(), isEmpty);
      });
    });
  });

  test("the build runs only once the session is quiet, right before the send, and onSent right after", () async {
    sessions.quietness = SessionQuietness.awaitingUser;
    final steps = <String>[];
    final delivery = service.deliver(
      sessionId: "s1",
      timing: SessionNoticeTiming.afterTurn,
      build: () {
        steps.add("build (${prompts.sent.length} sent)");
        return _notice;
      },
      onSent: () async => steps.add("onSent (${prompts.sent.length} sent)"),
    );
    await pumpEventQueue();
    expect(steps, isEmpty);

    sessions.quietness = SessionQuietness.quiet;
    events.idle(sessionId: "s1");
    expect(await delivery, SessionNoticeOutcome.sent);
    expect(steps, ["build (0 sent)", "onSent (1 sent)"]);
  });

  test("a build with nothing to send sends nothing", () async {
    var recorded = false;
    final outcome = await service.deliver(
      sessionId: "s1",
      timing: SessionNoticeTiming.afterTurn,
      build: () => null,
      onSent: () async => recorded = true,
    );

    expect(outcome, SessionNoticeOutcome.nothingToSend);
    expect(prompts.sent, isEmpty);
    expect(recorded, isFalse);
  });

  test("a failed send is dropped without onSent, so its items stay unrecorded", () async {
    prompts.failure = StateError("the harness refused the prompt");
    var recorded = false;
    final outcome = await service.deliver(
      sessionId: "s1",
      timing: SessionNoticeTiming.derived,
      build: () => _notice,
      onSent: () async => recorded = true,
    );

    expect(outcome, SessionNoticeOutcome.dropped);
    expect(recorded, isFalse);
  });

  test("a notice whose onSent fails still counts as sent", () async {
    final outcome = await service.deliver(
      sessionId: "s1",
      timing: SessionNoticeTiming.derived,
      build: () => _notice,
      onSent: () async => throw StateError("the database is closed"),
    );

    expect(outcome, SessionNoticeOutcome.sent);
    expect(prompts.sent, hasLength(1));
  });
}

Future<SessionNoticeOutcome> _derived({required SessionNoticeService service, required String sessionId}) {
  return service.deliver(
    sessionId: sessionId,
    timing: SessionNoticeTiming.derived,
    build: () => _notice,
    onSent: null,
  );
}

final class _Outages() implements AgentOutageRepository {
  final Map<String, AgentOutageUsedUp> bySession = {};

  @override
  Future<AgentOutageUsedUp?> usedUp({required String sessionId}) async => bySession[sessionId];

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

final class _Sessions() implements SessionRepository {
  @override
  bool modelLimitCovers({required String pluginId, required String? limitedModel, required String? modelId}) =>
      limitedModel == null || modelId == null || limitedModel == modelId;

  /// Whether a harness may have what a failed send carried.
  bool mayHave = false;

  @override
  bool mayHavePrompt({required String sessionId, required String promptId}) => mayHave;

  final Set<String> known = {"s1"};
  SessionQuietness quietness = SessionQuietness.quiet;

  /// How quiet single sessions are, when not as [quietness].
  final Map<String, SessionQuietness> quietnessOf = {};
  bool archived = false;
  bool deleted = false;
  SessionPromptDefaults? promptDefaults;

  /// Thrown by every catalog read when set.
  Object? catalogFailure;

  @override
  Future<Session?> getCatalogSession({required String sessionId}) async {
    if (catalogFailure case final failure?) throw failure;
    return !known.contains(sessionId) || deleted
        ? null
        : Session(
            id: sessionId,
            pluginId: "claude",
            projectID: "/fixture",
            directory: "/fixture",
            parentID: null,
            title: null,
            time: SessionTime(created: 1, updated: 2, archived: archived ? 3 : null),
            promptDefaults: promptDefaults,
            branchName: null,
            lastUserActivityAt: null,
            autoContinuation: null,
            approvalOverride: null,
            pinOrder: null,
            scheduledTask: null,
            interruption: null,
            forkedFrom: null,
            accountId: null,
          );
  }

  @override
  Future<SessionQuietness> getSessionQuietness({required String sessionId}) async =>
      quietnessOf[sessionId] ?? quietness;

  @override
  Future<SessionFamilyScope> resolveSessionFamily({
    required String sessionId,
    required SessionOperation operation,
  }) async => (rootSessionId: sessionId, pluginId: "claude");

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

final class _Prompts() implements SessionPromptService {
  final List<({String text, BridgePromptMark? mark, PromptModel? model, SessionVariant? variant})> sent = [];

  /// Thrown by every send while set.
  Object? failure;

  /// Thrown by the next sends, one each.
  final List<Object> failures = [];

  /// How many sends the harness defers next.
  int deferrals = 0;

  /// Holds every send until it completes, as a harness waiting on steering.
  Completer<void>? hold;

  int attempts = 0;

  /// Runs once the harness took a send.
  void Function()? onTaken;

  /// What the harness answers for each next send about whether its agent read
  /// it, taken at acceptance; a send past the list always reaches the agent.
  final List<Future<PluginSesoriPromptReach>> reaches = [];

  @override
  Future<T> sendWithDefaults<T>({
    required String sessionId,
    required SessionPromptDefaults? defaults,
    required Future<T> Function(PromptSettings settings) send,
  }) => send(SessionPromptService.settingsFrom(defaults: defaults));

  @override
  Future<PromptAcceptance> sendPromptAlreadyReserved({
    required String sessionId,
    required String promptId,
    required List<PromptPart> parts,
    required SessionVariant? variant,
    required bool fastMode,
    required String? agent,
    required PromptModel? model,
    required String? command,
    required CommandSource? commandSource,
    required BridgePromptMark? mark,
    required String? runContext,
  }) async {
    attempts++;
    if (failure case final failure?) throw failure;
    if (failures.isNotEmpty) throw failures.removeAt(0);
    if (hold case final hold?) {
      this.hold = null;
      await hold.future;
    }
    if (deferrals > 0) {
      deferrals--;
      throw const PluginPromptDeferredException(operation: "sendPrompt");
    }
    sent.add((
      text: [
        for (final part in parts)
          if (part case PromptPartText(:final text)) text,
      ].join(),
      mark: mark,
      model: model,
      variant: variant,
    ));
    onTaken?.call();
    return PromptAcceptance(reachesAgent: reaches.isEmpty ? null : reaches.removeAt(0));
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

final class _Events() implements SessionEventDispatcher {
  Future<void> Function()? whileSettling;
  final StreamController<NormalizedSourcedBridgeEvent> _controller = StreamController.broadcast();

  void fail() => _controller.addError(StateError("a source failed"));

  void idle({required String sessionId}) => _controller.add((
    pluginId: "claude",
    generation: 1,
    event: NormalizedStatusEvent(sessionId: sessionId, status: const SessionStatus.idle()),
    allowDuringStop: false,
    terminalHandoffConsumed: null,
  ));

  void sessionIdle({required String sessionId}) => _controller.add((
    pluginId: "claude",
    generation: 1,
    event: NormalizedOtherEvent(event: BridgeSseSessionIdle(sessionID: sessionId)),
    allowDuringStop: false,
    terminalHandoffConsumed: null,
  ));

  /// A reply of the session's agent.
  void reply({required String sessionId}) => _controller.add((
    pluginId: "claude",
    generation: 1,
    event: NormalizedMessageEvent(
      message: Message.assistant(
        id: "reply-${_replies++}",
        sessionID: sessionId,
        agent: null,
        modelID: null,
        providerID: null,
        time: null,
        notice: null,
      ),
    ),
    allowDuringStop: false,
    terminalHandoffConsumed: null,
  ));
  int _replies = 0;

  void error({required String sessionId}) => _controller.add((
    pluginId: "claude",
    generation: 1,
    event: NormalizedOtherEvent(event: BridgeSseSessionError(sessionID: sessionId)),
    allowDuringStop: false,
    terminalHandoffConsumed: null,
  ));

  void usedUp({required String sessionId}) => _controller.add((
    pluginId: "claude",
    generation: 1,
    event: NormalizedQuotaInterruptionEvent(
      sessionId: sessionId,
      errorMessageId: "error",
      observedAt: DateTime.utc(2026),
      resetAt: null,
      limitedModel: null,
    ),
    allowDuringStop: false,
    terminalHandoffConsumed: null,
  ));

  void permissionReplied({required String sessionId, required String displaySessionId}) => _controller.add((
    pluginId: "claude",
    generation: 1,
    event: NormalizedOtherEvent(
      event: BridgeSsePermissionReplied(
        requestID: "permission-1",
        sessionID: sessionId,
        displaySessionId: displaySessionId,
        reply: "once",
      ),
    ),
    allowDuringStop: false,
    terminalHandoffConsumed: null,
  ));

  Future<void> close() => _controller.close();

  @override
  Stream<NormalizedSourcedBridgeEvent> get events => _controller.stream;

  @override
  Future<void> settled({required String pluginId}) async => await whileSettling?.call();

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

final class _NoUnreachable() implements UnreachableAgentService {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

final class _Plugins() implements PluginLifecycleService {
  final StreamController<String> stops = StreamController.broadcast(sync: true);

  @override
  Stream<String> get stoppedPluginIds => stops.stream;

  @override
  bool isStopping({required String pluginId}) => stopping;
  bool stopping = false;

  PluginBusyPromptHandling handling = PluginBusyPromptHandling.steer;

  @override
  PluginBusyPromptHandling? busyPromptHandling({required String pluginId}) => handling;

  @override
  HarnessStartBlocker? startBlocker({required String pluginId}) => blocker;
  HarnessStartBlocker? blocker;

  @override
  String displayName({required String pluginId}) => "Claude Code";

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

final class _Tasks() implements ScheduledTaskRepository {
  Set<String> runSessionIds = {};

  @override
  Future<Map<String, SessionScheduledTaskMark>> marksOfSessions({required Set<String> sessionIds}) async => {
    for (final sessionId in sessionIds.intersection(runSessionIds))
      sessionId: const SessionScheduledTaskMark(taskId: "task-1", name: "Nightly", kind: ScheduledTaskKind.recurring),
  };

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

final class _Mutations() implements SessionMutationDispatcher {
  final StreamController<LocalSessionMutation> _controller = StreamController.broadcast(sync: true);

  void deleted({required String sessionId}) => _controller.add(
    LocalSessionMutation.deleted(
      session: Session(
        id: sessionId,
        pluginId: "claude",
        projectID: "/fixture",
        directory: "/fixture",
        parentID: null,
        title: null,
        time: const SessionTime(created: 1, updated: 2, archived: null),
        promptDefaults: null,
        branchName: null,
        lastUserActivityAt: null,
        autoContinuation: null,
        approvalOverride: null,
        pinOrder: null,
        scheduledTask: null,
        interruption: null,
        forkedFrom: null,
        accountId: null,
      ),
    ),
  );

  @override
  Stream<LocalSessionMutation> get mutations => _controller.stream;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

final class _Aborts() implements SessionAbortService {
  final StreamController<String> _controller = StreamController.broadcast(sync: true);

  void started({required String sessionId}) => _controller.add(sessionId);

  @override
  Stream<String> get abortStartedSessions => _controller.stream;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
