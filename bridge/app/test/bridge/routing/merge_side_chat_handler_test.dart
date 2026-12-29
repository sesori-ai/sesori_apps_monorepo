import "dart:convert";

import "package:sesori_bridge/src/api/database/daos/side_chat_dao.dart";
import "package:sesori_bridge/src/api/database/database.dart";
import "package:sesori_bridge/src/repositories/session_unseen_calculator.dart";
import "package:sesori_bridge/src/repositories/side_chat_repository.dart";
import "package:sesori_bridge/src/routing/get_side_chats_handler.dart";
import "package:sesori_bridge/src/routing/merge_side_chat_handler.dart";
import "package:sesori_bridge/src/services/archived_session_validator.dart";
import "package:sesori_bridge/src/services/side_chat_merge_service.dart";
import "package:sesori_shared/sesori_shared.dart";
import "package:test/test.dart";

import "../../helpers/agent_page_test_support.dart";
import "../../helpers/kept_notice_test_support.dart";
import "../../helpers/plugin_runtime_test_support.dart";
import "../../helpers/test_database.dart";
import "routing_test_helpers.dart";

void main() {
  late AppDatabase db;
  late SideChatRepository sideChats;
  late RecordingSessionNotices notices;
  late MergeSideChatHandler handler;

  setUp(() async {
    db = createTestDatabase();
    addTearDown(db.close);
    final plugin = FakeBridgePlugin();
    addTearDown(plugin.close);
    await recordSessionBinding(
      database: db,
      sessionId: "s-1",
      backendSessionId: "backend-s-1",
      pluginId: plugin.id,
      projectId: "/repo",
      parentSessionId: null,
    );
    final sessionRepository = singlePluginSessionRepository(
      plugin: plugin,
      sessionDao: db.sessionDao,
      projectsDao: db.projectsDao,
      unseenCalculator: const SessionUnseenCalculator(),
      runtime: createTestPluginRuntime(plugins: [plugin]),
    );
    sideChats = SideChatRepository(dao: SideChatDao(database: db));
    notices = RecordingSessionNotices();
    handler = MergeSideChatHandler(
      sideChatMergeService: SideChatMergeService(
        archivedSessionValidator: ArchivedSessionValidator(sessionRepository: sessionRepository),
        sessionRepository: sessionRepository,
        sideChatRepository: sideChats,
        notices: testKeptNotices(notices: notices, database: db),
      ),
    );
  });

  Future<RelayResponse> merge({required String sessionId, required String sideChatId}) {
    final body = MergeSideChatRequest(sessionId: sessionId, sideChatId: sideChatId);
    return handler.routeForTest(makeRequest("POST", "/session/side-chats/merge", body: jsonEncode(body.toJson())));
  }

  test("handles POST /session/side-chats/merge only", () {
    expect(handler.canHandle(makeRequest("POST", "/session/side-chats/merge")), isTrue);
    expect(handler.canHandle(makeRequest("POST", "/session/side-chats")), isFalse);
  });

  test("answers with an empty success once the merge is taken on", () async {
    final recorded = await sideChats.recordExchange(
      sessionId: "s-1",
      sideChatId: null,
      question: "q?",
      answer: "a",
      notice: null,
      askedAt: DateTime.fromMillisecondsSinceEpoch(1000),
    );

    final response = await merge(sessionId: "s-1", sideChatId: recorded.sideChatId);

    expect(response.status, 200);
    expect(SuccessEmptyResponse.fromJson(jsonDecodeMap(response.body ?? "")), const SuccessEmptyResponse());
    await pumpEventQueue();
    expect(notices.delivered.single.sessionId, "s-1");
  });

  test("an unknown side chat is not found", () async {
    final response = await merge(sessionId: "s-1", sideChatId: "sqc_missing");

    expect(response.status, 404);
  });

  test("rejects unparseable and empty bodies", () async {
    for (final body in [
      "not json",
      jsonEncode({"sessionId": "s-1"}),
      jsonEncode(const MergeSideChatRequest(sessionId: "", sideChatId: "sqc_1").toJson()),
      jsonEncode(const MergeSideChatRequest(sessionId: "s-1", sideChatId: "").toJson()),
    ]) {
      final response = await handler.routeForTest(makeRequest("POST", "/session/side-chats/merge", body: body));
      expect(response.status, 400, reason: body);
    }
    expect(notices.delivered, isEmpty);
  });

  test("the side chat list declares merge support", () async {
    final listHandler = GetSideChatsHandler(sideChatRepository: sideChats);

    final response = await listHandler.routeForTest(
      makeRequest("POST", "/session/side-chats", body: jsonEncode(const SessionIdRequest(sessionId: "s-1").toJson())),
    );

    expect(SideChatListResponse.fromJson(jsonDecodeMap(response.body ?? "")).supportsMerge, isTrue);
  });
}
