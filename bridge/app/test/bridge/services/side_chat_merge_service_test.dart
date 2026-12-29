import "dart:async";

import "package:clock/clock.dart";
import "package:sesori_bridge/src/api/database/daos/side_chat_dao.dart";
import "package:sesori_bridge/src/api/database/database.dart";
import "package:sesori_bridge/src/foundation/session_archived_read_only_exception.dart";
import "package:sesori_bridge/src/repositories/models/session_notice.dart";
import "package:sesori_bridge/src/repositories/session_unseen_calculator.dart";
import "package:sesori_bridge/src/repositories/side_chat_repository.dart";
import "package:sesori_bridge/src/services/archived_session_validator.dart";
import "package:sesori_bridge/src/services/session_notice_service.dart";
import "package:sesori_bridge/src/services/side_chat_merge_service.dart";
import "package:sesori_bridge_foundation/sesori_bridge_foundation.dart" show SessionNoticeSideChatMerge;
import "package:sesori_plugin_interface/sesori_plugin_interface.dart";
import "package:sesori_shared/sesori_shared.dart";
import "package:test/test.dart";

import "../../helpers/kept_notice_test_support.dart";
import "../../helpers/log_capture.dart";
import "../../helpers/plugin_runtime_test_support.dart";
import "../../helpers/stored_as_plain_notices.dart";
import "../../helpers/test_database.dart";
import "../routing/routing_test_helpers.dart";

void main() {
  late AppDatabase db;
  late _SideQuestionPlugin plugin;
  late SideChatRepository sideChats;
  late _Notices notices;
  late SideChatMergeService service;

  setUp(() async {
    db = createTestDatabase();
    addTearDown(db.close);
    plugin = _SideQuestionPlugin();
    addTearDown(plugin.close);
    final runtime = createTestPluginRuntime(plugins: [plugin])..sideQuestionPluginIds.add(plugin.id);
    for (final (sessionId, parentSessionId) in [("s-1", null), ("child-1", "s-1")]) {
      await recordSessionBinding(
        database: db,
        sessionId: sessionId,
        backendSessionId: "backend-$sessionId",
        pluginId: plugin.id,
        projectId: "/repo",
        parentSessionId: parentSessionId,
      );
    }
    final sessionRepository = singlePluginSessionRepository(
      plugin: plugin,
      sessionDao: db.sessionDao,
      projectsDao: db.projectsDao,
      unseenCalculator: const SessionUnseenCalculator(),
      runtime: runtime,
    );
    sideChats = SideChatRepository(dao: SideChatDao(database: db));
    notices = _Notices();
    service = SideChatMergeService(
      archivedSessionValidator: ArchivedSessionValidator(sessionRepository: sessionRepository),
      sessionRepository: sessionRepository,
      sideChatRepository: sideChats,
      notices: testKeptNotices(notices: notices, database: db),
    );
  });

  /// Stores [exchanges] as one side chat of `s-1`, oldest first, and returns its id.
  Future<String> recordChat({required List<(String, String)> exchanges}) async {
    String? sideChatId;
    for (final (index, (question, answer)) in exchanges.indexed) {
      // Distinct answer times keep the stored order the recorded one.
      final answeredAt = DateTime.fromMillisecondsSinceEpoch(1000 + index);
      final recorded = await withClock(
        Clock.fixed(answeredAt),
        () => sideChats.recordExchange(
          sessionId: "s-1",
          sideChatId: sideChatId,
          question: question,
          answer: answer,
          notice: null,
          askedAt: answeredAt,
        ),
      );
      sideChatId = recorded.sideChatId;
    }
    return sideChatId ?? fail("a chat needs at least one exchange");
  }

  Future<({String sessionId, SessionNotice notice, SessionNoticeTiming timing})> merge({
    required String sideChatId,
  }) async {
    final delivered = notices.next.future;
    await service.merge(
      request: MergeSideChatRequest(sessionId: "s-1", sideChatId: sideChatId),
    );
    return await delivered;
  }

  test("sends the harness's summary as a derived merge notice, without storing the summarizing ask", () async {
    final sideChatId = await recordChat(exchanges: [("first?", "first answer"), ("second?", "second answer")]);
    plugin.answer = const PluginSideAnswered(text: "- Fixture summary", notice: null);

    final delivered = await merge(sideChatId: sideChatId);

    expect(delivered.sessionId, "s-1");
    expect(delivered.timing, SessionNoticeTiming.derived);
    expect(delivered.notice.summary, "- Fixture summary");
    expect(delivered.notice.reference, const SessionNoticeSideChatMerge(exchangeCount: 2));
    expect(delivered.notice.guidance, SideChatMergeService.guidance);
    final ask = plugin.asks.single;
    expect(ask.sessionId, "backend-s-1");
    expect(ask.question, SideChatMergeService.summaryInstruction);
    expect(ask.history.map((h) => (h.question, h.answer)), [
      ("first?", "first answer"),
      ("second?", "second answer"),
    ]);
    expect((await sideChats.listForSession(sessionId: "s-1")).sideChats.single.exchanges, hasLength(2));
  });

  test("a refusal sends the raw exchanges, oldest first", () async {
    final sideChatId = await recordChat(exchanges: [("first?", "first answer"), ("second?", "second answer")]);
    plugin.answer = const PluginSideRefused(reason: PluginSideRefusal.noTurnYet);

    final delivered = await merge(sideChatId: sideChatId);

    expect(
      delivered.notice.summary,
      "**Q:** first?\n\n**A:** first answer\n\n---\n\n**Q:** second?\n\n**A:** second answer",
    );
    expect(delivered.notice.reference, const SessionNoticeSideChatMerge(exchangeCount: 2));
  });

  test("a failing summary sends the raw exchanges", () async {
    final sideChatId = await recordChat(exchanges: [("first?", "first answer")]);
    plugin.error = StateError("harness down");

    final delivered = await merge(sideChatId: sideChatId);

    expect(delivered.notice.summary, "**Q:** first?\n\n**A:** first answer");
  });

  test("no question, answer or summary text reaches the log", () async {
    final logs = captureLogOutput();
    final sideChatId = await recordChat(exchanges: [("fixture question", "fixture answer")]);
    plugin.answer = const PluginSideAnswered(text: "fixture summary", notice: null);

    await merge(sideChatId: sideChatId);
    plugin.error = StateError("harness down");
    await merge(sideChatId: sideChatId);
    // The log line follows the delivery.
    await pumpEventQueue();

    expect(logs.text, contains(sideChatId));
    for (final text in ["fixture question", "fixture answer", "fixture summary", "merged into the main"]) {
      expect(logs.text, isNot(contains(text)));
    }
  });

  group("raw exchanges", () {
    PluginSideExchange exchange({required int index, required int answerLength}) =>
        PluginSideExchange(question: "q$index?", answer: "a" * answerLength);

    test("leave out the oldest exchanges first to fit the cap", () {
      final exchanges = [for (var index = 0; index < 5; index++) exchange(index: index, answerLength: 2000)];

      final text = SideChatMergeService.rawExchanges(exchanges: exchanges);

      expect(text, startsWith("_3 earlier exchanges left out._\n\n---\n\n**Q:** q3?"));
      expect(text, contains("**Q:** q4?"));
      expect(text.length, lessThanOrEqualTo(SideChatMergeService.rawExchangesMaxLength + 100));
    });

    test("cut the answer of a newest exchange that alone is too long", () {
      final exchanges = [exchange(index: 0, answerLength: 10), exchange(index: 1, answerLength: 9000)];

      final text = SideChatMergeService.rawExchanges(exchanges: exchanges);

      expect(text, startsWith("_1 earlier exchange left out._\n\n---\n\n**Q:** q1?\n\n**A:** aaa"));
      expect(text, endsWith("a…"));
      expect(text.length, lessThanOrEqualTo(SideChatMergeService.rawExchangesMaxLength + 100));
    });

    test("cut a newest question that alone is too long", () {
      final text = SideChatMergeService.rawExchanges(
        exchanges: [PluginSideExchange(question: "q" * 9000, answer: "a")],
      );

      expect(text, startsWith("**Q:** qqq"));
      expect(text, endsWith("q…"));
      expect(text.length, SideChatMergeService.rawExchangesMaxLength);
    });
  });

  group("rejects before answering", () {
    test("an unknown session", () async {
      await expectLater(
        service.merge(
          request: const MergeSideChatRequest(sessionId: "missing", sideChatId: "sqc_1"),
        ),
        throwsA(isA<PluginOperationException>().having((e) => e.statusCode, "statusCode", 404)),
      );
    });

    test("an archived session", () async {
      final sideChatId = await recordChat(exchanges: [("q?", "a")]);
      await db.sessionDao.setArchived(sessionId: "s-1", archivedAt: 10, updatedAt: 10, projectionUpdatedAt: 10);

      await expectLater(
        service.merge(
          request: MergeSideChatRequest(sessionId: "s-1", sideChatId: sideChatId),
        ),
        throwsA(isA<SessionArchivedReadOnlyException>()),
      );
    });

    test("a sub-agent session", () async {
      await expectLater(
        service.merge(
          request: const MergeSideChatRequest(sessionId: "child-1", sideChatId: "sqc_1"),
        ),
        throwsA(isA<PluginOperationException>().having((e) => e.statusCode, "statusCode", 400)),
      );
    });

    test("a side chat without exchanges", () async {
      await expectLater(
        service.merge(
          request: const MergeSideChatRequest(sessionId: "s-1", sideChatId: "sqc_missing"),
        ),
        throwsA(isA<PluginOperationException>().having((e) => e.statusCode, "statusCode", 404)),
      );
    });

    tearDown(() {
      expect(plugin.asks, isEmpty);
      expect(notices.delivered, isEmpty);
    });
  });
}

class _SideQuestionPlugin() extends FakeBridgePlugin implements SideQuestionPluginApi {
  PluginSideAnswer answer = const PluginSideAnswered(text: "answer", notice: null);
  Object? error;
  final List<({String sessionId, String question, List<PluginSideExchange> history})> asks = [];

  @override
  Future<PluginSideAnswer> askSideQuestion({
    required String? accountId,
    required String sessionId,
    required String question,
    required List<PluginSideExchange> history,
  }) async {
    asks.add((sessionId: sessionId, question: question, history: history));
    if (error case final error?) throw error;
    return answer;
  }
}

class _Notices() with StoredAsPlainNotices implements SessionNoticeService {
  final List<({String sessionId, SessionNotice notice, SessionNoticeTiming timing})> delivered = [];
  Completer<({String sessionId, SessionNotice notice, SessionNoticeTiming timing})> next = Completer();

  @override
  Future<SessionNoticeOutcome> deliver({
    required String sessionId,
    required SessionNoticeTiming timing,
    required FutureOr<SessionNotice?> Function() build,
    required Future<void> Function()? onSent,
  }) async {
    final notice = await build() ?? fail("the merge notice was not built");
    final delivery = (sessionId: sessionId, notice: notice, timing: timing);
    delivered.add(delivery);
    next.complete(delivery);
    next = Completer();
    return SessionNoticeOutcome.sent;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
