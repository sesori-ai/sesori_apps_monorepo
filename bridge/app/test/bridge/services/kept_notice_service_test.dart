import "dart:async";

import "package:clock/clock.dart";
import "package:sesori_bridge/src/api/database/daos/sesori_tool_record_dao.dart";
import "package:sesori_bridge/src/api/database/database.dart";
import "package:sesori_bridge/src/repositories/kept_notice_repository.dart";
import "package:sesori_bridge/src/repositories/models/harness_start_blocker.dart";
import "package:sesori_bridge/src/repositories/models/kept_notice.dart";
import "package:sesori_bridge/src/repositories/models/sesori_agent.dart";
import "package:sesori_bridge/src/repositories/models/session_notice.dart";
import "package:sesori_bridge/src/repositories/models/session_quietness.dart";
import "package:sesori_bridge/src/repositories/sesori_agent_repository.dart";
import "package:sesori_bridge/src/repositories/sesori_message_repository.dart";
import "package:sesori_bridge/src/repositories/session_repository.dart";
import "package:sesori_bridge/src/repositories/work_list_repository.dart";
import "package:sesori_bridge/src/services/kept_notice_service.dart";
import "package:sesori_bridge/src/services/plugin_lifecycle_service.dart";
import "package:sesori_bridge/src/services/session_notice_service.dart";
import "package:sesori_bridge/src/services/unreachable_agent_service.dart";
import "package:sesori_bridge_foundation/sesori_bridge_foundation.dart";
import "package:sesori_plugin_interface/sesori_plugin_interface.dart" show Log, PluginSesoriPromptReach;
import "package:sesori_shared/sesori_shared.dart";
import "package:test/test.dart";

import "../../helpers/scripted_session_notices.dart";
import "../../helpers/sesori_roster_test_support.dart";
import "../../helpers/test_database.dart";
import "../../helpers/test_helpers.dart";

void main() {
  late AppDatabase db;
  late ScriptedSessionNotices notices;
  late _Reports reports;
  late KeptNoticeService service;
  late SesoriAgentRepository agents;
  late UnreachableAgentService unreachable;
  late String profileId;

  Clock clock = const Clock();

  KeptNoticeService start() => KeptNoticeService(
    notices: notices = ScriptedSessionNotices(),
    kept: KeptNoticeRepository(
      dao: SesoriToolRecordDao(database: db),
      clock: clock,
      failureReporter: reports,
    ),
    unreachable: unreachable = UnreachableAgentService(
      agents: agents,
      messages: SesoriMessageRepository(
        dao: SesoriToolRecordDao(database: db),
        clock: clock,
      ),
      work: WorkListRepository(dao: SesoriToolRecordDao(database: db)),
      sessions: _Sessions(),
      plugins: _Plugins(),
      notices: notices,
    ),
  );

  Future<void> addSession({required String id}) => insertTestSession(
    db: db,
    sessionId: id,
    backendSessionId: "backend-$id",
    pluginId: "claude",
    projectId: "/p",
    isDedicated: false,
    createdAt: 1,
    worktreePath: null,
    baseBranch: null,
    baseCommit: null,
    agent: null,
    agentModel: null,
  );

  setUp(() async {
    db = createTestDatabase();
    addTearDown(db.close);
    reports = _Reports();
    final profiles = await loadTestSesoriProfiles(database: db);
    agents = await loadTestSesoriAgents(database: db);
    profileId = (await profiles.createProfile(
      name: "A",
      orchestratorPluginId: "claude",
      orchestratorAccountId: null,
    )).id;
    service = start();
    await addSession(id: "ses-a");
    await addSession(id: "ses-b");
  });

  Future<void> tell({
    required String text,
    String sessionId = "ses-a",
    SessionNoticeTiming timing = SessionNoticeTiming.derived,
    SessionNoticeReference? reference,
    SesoriNotice? detail,
  }) => service.deliver(
    sessionId: sessionId,
    timing: timing,
    kind: KeptNoticeKind.page,
    notice: SessionNotice(summary: text, guidance: "About $text", reference: reference, detail: detail),
    secretId: null,
  );

  List<String> told() => [for (final sent in notices.sent) sent.notice.summary];

  Future<int> stored() async {
    final dao = SesoriToolRecordDao(database: db);
    final waiting = await dao.listSessionRecords(groupId: "kept_notices");
    return waiting.length + (await dao.listSessionRecords(groupId: "kept_notices_given")).length;
  }

  /// Moves the agent of ses-a to ses-b, as `SesoriAgentDao.moveSession` does.
  Future<void> moveAgent() async {
    await db.customStatement("UPDATE sesori_tool_session_records SET session_id = 'ses-b' WHERE session_id = 'ses-a'");
    await service.resumePending();
    await pumpEventQueue();
  }

  /// Runs [action] and returns what it logs.
  Future<String> logOf({required Future<void> Function() action}) async {
    final log = StringBuffer();
    final sink = Log.sink;
    Log.sink = log.writeln;
    try {
      await action();
    } finally {
      Log.sink = sink;
    }
    return log.toString();
  }

  test("a notice goes out once, whole, and is then deleted", () async {
    await tell(
      text: "answer",
      timing: SessionNoticeTiming.afterTurn,
      reference: const SessionNoticePage(requestId: "page-1"),
      detail: const SesoriNotice.questionGuidance(),
    );
    await tell(text: "merge", reference: const SessionNoticeSideChatMerge(exchangeCount: 3));
    await pumpEventQueue();
    await service.resumePending();
    await pumpEventQueue();

    expect(told(), unorderedEquals(["answer", "merge"]));
    final answer = notices.sent.firstWhere((sent) => sent.notice.summary == "answer");
    expect(answer.sessionId, "ses-a");
    expect(answer.timing, SessionNoticeTiming.afterTurn);
    expect(answer.notice.guidance, "About answer");
    expect(answer.notice.reference, const SessionNoticePage(requestId: "page-1"));
    expect(answer.notice.detail, const SesoriNotice.questionGuidance());
    final merge = notices.sent.firstWhere((sent) => sent.notice.summary == "merge");
    expect(merge.notice.reference, const SessionNoticeSideChatMerge(exchangeCount: 3));
    expect(await stored(), 0);
  });

  test("refused notices go out in order once the harness is ready, each once", () async {
    notices.mode = ScriptedNoticeMode.drop;
    await tell(text: "first");
    await tell(text: "second");
    await tell(text: "other chat", sessionId: "ses-b");
    await pumpEventQueue();
    expect(await stored(), 3);

    notices.mode = ScriptedNoticeMode.send;
    // As two harnesses ready at once ask for it.
    await Future.wait([service.resumePending(), service.resumePending()]);
    await pumpEventQueue();

    expect(told().where((text) => text != "other chat"), ["first", "second"]);
    expect(told().where((text) => text == "other chat"), hasLength(1));
    expect(await stored(), 0);
  });

  test("a refused notice goes before the next one, without waiting for the harness's return", () async {
    notices.mode = ScriptedNoticeMode.drop;
    await tell(text: "first");
    await pumpEventQueue();

    notices.mode = ScriptedNoticeMode.send;
    await tell(text: "second");
    await pumpEventQueue();

    expect(told(), ["first", "second"]);
  });

  test("one refused while a later one already waits still goes first", () async {
    final turnEnds = Completer<void>();
    notices.turnEnds = turnEnds.future;
    await tell(text: "first");
    await tell(text: "second");
    notices.dropNext = 1;
    turnEnds.complete();
    await pumpEventQueue();

    expect(told(), ["first", "second"]);
    expect(await stored(), 0);
  });

  test("one whose send ended unclear is not sent again, and one refused meanwhile goes out", () async {
    final reaches = Completer<PluginSesoriPromptReach>();
    notices.reaches.add(reaches.future);
    await tell(text: "first");
    await pumpEventQueue();
    notices.mode = ScriptedNoticeMode.drop;
    await tell(text: "second");
    await pumpEventQueue();
    notices.mode = ScriptedNoticeMode.send;
    reaches.complete(PluginSesoriPromptReach.uncertain);
    await pumpEventQueue();

    expect(told(), ["first", "second"]);
  });

  test("a bridge restart sends what waited, in order", () async {
    notices.mode = ScriptedNoticeMode.drop;
    await tell(text: "first");
    await tell(text: "second");
    await pumpEventQueue();

    service = start();
    await service.resumePending();
    await pumpEventQueue();

    expect(told(), ["first", "second"]);
    expect(await stored(), 0);
  });

  group("a held notice", () {
    Future<String> hold({required String text}) async {
      final key = await service.hold(
        sessionId: "ses-a",
        kind: KeptNoticeKind.secretRun,
        notice: SessionNotice(summary: text, guidance: "About $text", reference: null, detail: null),
      );
      return key ?? fail("not stored");
    }

    Future<int> held() async =>
        (await SesoriToolRecordDao(database: db).listSessionRecords(groupId: "kept_notices_held")).length;

    Future<void> restart() async {
      service = start();
      await service.resumePending();
      await pumpEventQueue();
    }

    test("goes unsent while its bridge runs, before later ones after a restart, and once", () async {
      await hold(text: "stopped");
      notices.mode = ScriptedNoticeMode.drop;
      await tell(text: "later");
      await service.resumePending();
      await pumpEventQueue();
      expect(told(), isEmpty);
      expect(await held(), 1);

      await restart();
      expect(told(), ["stopped", "later"]);
      expect((await stored(), await held()), (0, 0));

      await restart();
      expect(told(), isEmpty);
    });

    test("gives way to the result, or to nothing", () async {
      await service.deliverResult(
        sessionId: "ses-a",
        timing: SessionNoticeTiming.derived,
        kind: KeptNoticeKind.secretRun,
        notice: const SessionNotice(summary: "result", guidance: "About it", reference: null, detail: null),
        secretId: null,
        held: await hold(text: "stopped"),
      );
      await service.dropHeld(key: await hold(text: "stopped too"));
      await pumpEventQueue();
      expect(told(), ["result"]);
      expect(await held(), 0);

      await restart();
      expect(told(), isEmpty);
    });

    test("follows its agent to a new session", () async {
      await hold(text: "stopped");
      await moveAgent();
      await restart();
      expect(notices.sent.single.sessionId, "ses-b");
    });

    test("goes with a retired agent, and with a deleted chat", () async {
      await hold(text: "stopped");
      await service.removeOfSession(sessionId: "ses-a");
      expect(await held(), 0);

      await hold(text: "stopped");
      await db.sessionDao.deleteSession(sessionId: "ses-a");
      expect(await held(), 0);
      await restart();
      expect(told(), isEmpty);
    });
  });

  test("notices of both timings go out in the order they came", () async {
    notices.mode = ScriptedNoticeMode.drop;
    await tell(text: "first", timing: SessionNoticeTiming.afterTurn);
    await tell(text: "second");
    await tell(text: "third", timing: SessionNoticeTiming.afterTurn);
    await pumpEventQueue();

    notices.mode = ScriptedNoticeMode.send;
    await service.resumePending();
    await pumpEventQueue();

    expect(told(), ["first", "second", "third"]);
  });

  test("a clock set back or standing still changes no order and loses nothing", () async {
    notices.mode = ScriptedNoticeMode.drop;
    clock = Clock.fixed(DateTime(2026, 1, 2));
    service = start();
    notices.mode = ScriptedNoticeMode.drop;
    await tell(text: "first");
    // Each on a bridge of its own, which remembers nothing of the one before.
    for (final (text, time) in [("second", DateTime(2026)), ("third", DateTime(2026))]) {
      clock = Clock.fixed(time);
      service = start();
      notices.mode = ScriptedNoticeMode.drop;
      await tell(text: text);
      await pumpEventQueue();
    }

    notices.mode = ScriptedNoticeMode.send;
    await service.resumePending();
    await pumpEventQueue();

    expect(told(), ["first", "second", "third"]);
  });

  test("an agent that moves before its harness confirmed a notice hears it once", () async {
    final reach = Completer<PluginSesoriPromptReach>();
    notices.reaches.add(reach.future);
    await tell(text: "answer");
    await pumpEventQueue();
    await moveAgent();
    reach.complete(PluginSesoriPromptReach.read);
    await pumpEventQueue();

    expect(notices.sent.map((sent) => sent.sessionId), ["ses-a"]);
    expect(await stored(), 0);
  });

  test("an agent that moves hears a notice its old harness never read in its new session", () async {
    final reach = Completer<PluginSesoriPromptReach>();
    notices.reaches.add(reach.future);
    await tell(text: "answer");
    await pumpEventQueue();
    await moveAgent();
    reach.complete(PluginSesoriPromptReach.failed);
    await pumpEventQueue();

    expect(notices.sent.map((sent) => sent.sessionId), ["ses-a", "ses-b"]);
    expect(await stored(), 0);
  });

  test("a notice on its way when the bridge ends is not sent again, and only its ids are logged", () async {
    notices.reaches.add(Completer<PluginSesoriPromptReach>().future);
    await tell(text: "answer");
    await pumpEventQueue();
    expect(told(), ["answer"]);

    service = start();
    final log = await logOf(
      action: () async {
        await service.resumePending();
        await pumpEventQueue();
      },
    );

    expect(told(), isEmpty);
    expect(await stored(), 0);
    expect(log, allOf(contains("ses-a"), contains(":page"), isNot(contains("answer"))));
  });

  group("one nobody knows to have arrived", () {
    late SesoriAgent seo;

    Future<SesoriAgent> addMember({required String sessionId, required String name, required SesoriAgentRole role}) =>
        agents.addAgent(
          profileId: profileId,
          role: role,
          name: name,
          label: null,
          sessionId: sessionId,
          pluginId: "claude",
        );

    setUp(() async {
      await addSession(id: "sesori");
      await addMember(sessionId: "sesori", name: "Sesori", role: SesoriAgentRole.orchestrator);
      seo = await addMember(sessionId: "ses-a", name: "SEO", role: SesoriAgentRole.agent);
    });

    void nextIsUnclear() => notices.reaches.add(Future.value(PluginSesoriPromptReach.uncertain));

    List<SessionNotice> toSesori() => [
      for (final sent in notices.sent)
        if (sent.notice.summary.contains("may not have received a message.")) sent.notice,
    ];

    String aboutSeo({required String line}) =>
        "Nobody knows whether SEO (agent_id: ${seo.id}) received this, and it isn't sent again: \"$line\". Ask SEO "
        "whether it has it, and pass it on if not.";

    test("is told to Sesori at once, by the line the user saw alone", () async {
      nextIsUnclear();
      await service.deliver(
        sessionId: "ses-a",
        timing: SessionNoticeTiming.derived,
        kind: KeptNoticeKind.secretRun,
        notice: const SessionNotice(
          summary: "Your command with “API key” succeeded.",
          guidance: "stdout: hunter2",
          reference: null,
          detail: null,
        ),
        secretId: "sec-1",
      );
      await pumpEventQueue();

      expect([for (final sent in notices.sent) sent.sessionId], ["ses-a", "sesori"]);
      final notice = toSesori().single;
      expect(
        notice.summary,
        "SEO may not have received a message.\n\nIt isn't sent again by itself. Sesori asks SEO whether it has it.",
      );
      expect(notice.detail, const SesoriNotice.failure());
      expect(notice.guidance, aboutSeo(line: "Your command with “API key” succeeded."));
      expect("${notice.summary}${notice.guidance}", isNot(contains("hunter2")));
      expect(await stored(), 0);
    });

    test("in Sesori's own chat is told there", () async {
      nextIsUnclear();
      await tell(text: "You picked “Blue”.", sessionId: "sesori");
      await pumpEventQueue();

      expect([for (final sent in notices.sent) sent.sessionId], ["sesori", "sesori"]);
      final notice = toSesori().single;
      expect(
        notice.summary,
        "Sesori may not have received a message.\n\nIt isn't sent again by itself. Sesori checks whether it has it.",
      );
      expect(
        notice.guidance,
        "Nobody knows whether you received this, and it isn't sent again: \"You picked “Blue”.\". If you don't have "
        "it, act on it now.",
      );
    });

    test("two in a row are told one by one", () async {
      nextIsUnclear();
      await tell(text: "first");
      await pumpEventQueue();
      nextIsUnclear();
      await tell(text: "second");
      await pumpEventQueue();

      expect([for (final notice in toSesori()) notice.guidance], [aboutSeo(line: "first"), aboutSeo(line: "second")]);
    });

    test("is told once after a restart", () async {
      notices.reaches.add(Completer<PluginSesoriPromptReach>().future);
      await tell(text: "answer");
      await pumpEventQueue();

      service = start();
      await Future.wait([service.resumePending(), service.resumePending()]);
      await pumpEventQueue();
      expect([for (final sent in notices.sent) sent.notice.guidance], [aboutSeo(line: "answer")]);

      service = start();
      await service.resumePending();
      await pumpEventQueue();
      expect(notices.sent, isEmpty);
    });

    /// An answer SEO may have lost, with [then] run before Sesori is told.
    Future<void> loseAnswer({required FutureOr<void> Function() then}) async {
      final reach = Completer<PluginSesoriPromptReach>();
      notices.reaches.add(reach.future);
      await tell(text: "answer");
      await pumpEventQueue();
      await then();
      reach.complete(PluginSesoriPromptReach.uncertain);
      await pumpEventQueue();
    }

    test("while Sesori's session is inactive is told at the next start, once and where Sesori is by then", () async {
      await loseAnswer(then: () => notices.mode = ScriptedNoticeMode.skip);
      expect(toSesori(), isEmpty);

      await db.customStatement("UPDATE sesori_agents SET session_id = 'ses-b' WHERE session_id = 'sesori'");
      service = start();
      await service.resumePending();
      await pumpEventQueue();
      expect(
        [for (final sent in notices.sent) (sent.sessionId, sent.notice.guidance)],
        [
          ("ses-b", aboutSeo(line: "answer")),
        ],
      );

      service = start();
      await service.resumePending();
      await pumpEventQueue();
      expect(notices.sent, isEmpty);
    });

    test("with Sesori gone is told nobody and forgotten", () async {
      await loseAnswer(then: () => db.customStatement("DELETE FROM sesori_agents WHERE session_id = 'sesori'"));
      expect(toSesori(), isEmpty);
      expect(await stored(), 0);
    });

    test("that Sesori's harness refused to hear of is told at the next start", () async {
      await loseAnswer(then: () => notices.mode = ScriptedNoticeMode.drop);
      expect(toSesori(), isEmpty);

      service = start();
      await service.resumePending();
      await pumpEventQueue();
      expect(toSesori().single.guidance, aboutSeo(line: "answer"));
    });

    test("once told, is left out of the 10-minute note, and another one is not", () async {
      final reach = Completer<PluginSesoriPromptReach>();
      notices.reaches
        ..add(reach.future)
        ..add(Completer<PluginSesoriPromptReach>().future);
      await tell(text: "first");
      await pumpEventQueue();
      SessionNotice sentNotice() => notices.sent.last.notice;
      unreachable.noteBlocked(
        blocked: SessionNoticeBlocked(
          sessionId: "ses-a",
          notice: sentNotice(),
          cause: SessionNoticeBlockCause.unconfirmed,
        ),
      );
      await tell(text: "second");
      await pumpEventQueue();
      final second = sentNotice() as NamedSessionNotice;
      unreachable.noteBlocked(
        blocked: SessionNoticeBlocked(sessionId: "ses-a", notice: second, cause: SessionNoticeBlockCause.unconfirmed),
      );
      reach.complete(PluginSesoriPromptReach.uncertain);
      await pumpEventQueue();
      expect(toSesori(), hasLength(1));

      await unreachable.tell(sessionId: "ses-a");
      expect(sentNotice().guidance, contains("Unsent: ${second.waitingAs}."));
    });
  });

  test("a failed store logs SQLite's code and where it failed, not the notice", () async {
    await db.customStatement(
      "CREATE TRIGGER refuse BEFORE INSERT ON sesori_tool_session_records BEGIN SELECT RAISE(ABORT, 'full'); END",
    );
    final log = await logOf(action: () => tell(text: "answer"));

    expect(log, allOf(contains("SqliteException 1811"), contains("kept_notice_repository.dart")));
    expect(log, isNot(contains("answer")));
  });

  test("a deleted chat takes its notices, an archived one's go unsent", () async {
    notices.mode = ScriptedNoticeMode.drop;
    await tell(text: "deleted");
    await tell(text: "archived", sessionId: "ses-b");
    await pumpEventQueue();
    await db.sessionDao.deleteSession(sessionId: "ses-a");
    expect(await stored(), 1);

    notices.mode = ScriptedNoticeMode.skip;
    await service.resumePending();
    await pumpEventQueue();

    expect(told(), isEmpty);
    expect(await stored(), 0);
  });

  test("an unreadable notice is reported without its text, and the others go out", () async {
    notices.mode = ScriptedNoticeMode.drop;
    await tell(text: "first");
    await pumpEventQueue();
    for (final (index, value) in ['{"summary": "secret output"', '{"summary": "secret output"}'].indexed) {
      await SesoriToolRecordDao(database: db).upsertSessionRecord(
        row: SesoriToolSessionRecordDto(
          groupId: "kept_notices",
          sessionId: "ses-a",
          recordKey: "0000000000000000000$index:secretRun",
          valueJson: value,
          updatedAt: 1,
        ),
      );
    }

    notices.mode = ScriptedNoticeMode.send;
    await service.resumePending();
    await pumpEventQueue();

    expect(told(), ["first"]);
    expect(await stored(), 0);
    expect(reports.texts, hasLength(2));
    expect(reports.texts, everyElement(allOf(contains("secretRun"), isNot(contains("secret output")))));
  });

  test("a store that can't be read at all stops nothing", () async {
    await tell(text: "first");
    await pumpEventQueue();
    await db.customStatement("DROP TABLE sesori_tool_session_records");

    await service.resumePending();
    await tell(text: "second");
    await pumpEventQueue();

    expect(told(), ["first", "second"]);
  });

  test("a notice that can't be stored is still sent", () async {
    await tell(text: "unknown chat", sessionId: "ses-unknown");
    await pumpEventQueue();

    expect(told(), ["unknown chat"]);
  });
}

class _Sessions() implements SessionRepository {
  @override
  Future<SessionQuietness> getSessionQuietness({required String sessionId}) async => SessionQuietness.quiet;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Plugins() implements PluginLifecycleService {
  @override
  HarnessStartBlocker? startBlocker({required String pluginId}) => null;

  @override
  String displayName({required String pluginId}) => "Claude Code";

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Reports() extends FakeFailureReporter {
  final List<String> texts = [];

  @override
  Future<void> recordFailure({
    required Object error,
    required StackTrace stackTrace,
    required String uniqueIdentifier,
    required bool fatal,
    required String? reason,
    required Iterable<Object> information,
  }) async => texts.add("$error $uniqueIdentifier $reason $information");
}
