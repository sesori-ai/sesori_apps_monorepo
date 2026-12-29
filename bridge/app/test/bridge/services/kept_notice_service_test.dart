import "dart:async";

import "package:clock/clock.dart";
import "package:sesori_bridge/src/api/database/daos/sesori_tool_record_dao.dart";
import "package:sesori_bridge/src/api/database/database.dart";
import "package:sesori_bridge/src/repositories/kept_notice_repository.dart";
import "package:sesori_bridge/src/repositories/models/kept_notice.dart";
import "package:sesori_bridge/src/repositories/models/session_notice.dart";
import "package:sesori_bridge/src/services/kept_notice_service.dart";
import "package:sesori_bridge/src/services/session_notice_service.dart";
import "package:sesori_bridge_foundation/sesori_bridge_foundation.dart";
import "package:sesori_shared/sesori_shared.dart";
import "package:test/test.dart";

import "../../helpers/scripted_session_notices.dart";
import "../../helpers/test_database.dart";
import "../../helpers/test_helpers.dart";

void main() {
  late AppDatabase db;
  late ScriptedSessionNotices notices;
  late _Reports reports;
  late KeptNoticeService service;

  KeptNoticeService start() => KeptNoticeService(
    notices: notices = ScriptedSessionNotices(),
    kept: KeptNoticeRepository(
      dao: SesoriToolRecordDao(database: db),
      clock: const Clock(),
      failureReporter: reports,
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

  Future<int> stored() async =>
      (await SesoriToolRecordDao(database: db).listSessionRecords(groupId: "kept_notices")).length;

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
