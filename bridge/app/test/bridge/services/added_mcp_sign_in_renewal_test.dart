import "dart:async";
import "dart:convert";
import "dart:io";

import "package:clock/clock.dart";
import "package:sesori_bridge/src/api/added_mcp_client.dart";
import "package:sesori_bridge/src/api/database/daos/sesori_question_page_dao.dart";
import "package:sesori_bridge/src/api/database/daos/sesori_todo_dao.dart";
import "package:sesori_bridge/src/api/database/daos/sesori_tool_record_dao.dart";
import "package:sesori_bridge/src/listeners/added_mcp_sign_in_todo_listener.dart";
import "package:sesori_bridge/src/models/added_mcp_call.dart";
import "package:sesori_bridge/src/repositories/added_mcp_connection_repository.dart";
import "package:sesori_bridge/src/repositories/inbox_relay_repository.dart";
import "package:sesori_bridge/src/repositories/models/added_mcp_server.dart";
import "package:sesori_bridge/src/repositories/models/todo.dart";
import "package:sesori_bridge/src/repositories/question_page_repository.dart";
import "package:sesori_bridge/src/repositories/sesori_message_repository.dart";
import "package:sesori_bridge/src/repositories/todo_repository.dart";
import "package:sesori_bridge/src/repositories/trackers/sesori_message_hold_tracker.dart";
import "package:sesori_bridge/src/repositories/work_list_repository.dart";
import "package:sesori_bridge/src/services/added_mcp_server_service.dart";
import "package:sesori_bridge/src/services/added_mcp_sign_in_service.dart";
import "package:sesori_bridge/src/services/inbox_answer_notice_builder.dart";
import "package:sesori_bridge/src/services/inbox_service.dart";
import "package:sesori_bridge/src/services/page_answer_text_builder.dart";
import "package:sesori_bridge/src/services/page_submission_validator.dart";
import "package:sesori_bridge/src/services/sesori_message_service.dart";
import "package:sesori_bridge/src/services/work_list_service.dart";
import "package:test/test.dart";

import "../../helpers/added_mcp_test_support.dart";
import "../../helpers/agent_page_test_support.dart";
import "../../helpers/fake_mcp_repository.dart";
import "../../helpers/fake_pull_request_watch_service.dart";
import "../../helpers/log_capture.dart";
import "../../helpers/scripted_session_notices.dart";
import "../../helpers/secret_test_support.dart";
import "../../helpers/sesori_roster_test_support.dart";
import "../../helpers/stub_mcp_server.dart";
import "../../helpers/stub_sign_in_server.dart";
import "../../helpers/test_database.dart";

void main() {
  late FakeOsSecretStorageApi storage;
  late StubMcpServer mcp;
  late StubSignInServer signInServer;
  late AddedMcpServerService servers;
  late AddedMcpSignInService signIns;
  late TodoRepository todos;
  late String profileId;
  late DateTime now;

  setUp(() async {
    final database = createTestDatabase();
    addTearDown(database.close);
    final imagesRoot = Directory.systemTemp.createTempSync("added_mcp_sign_in_renewal_test_");
    addTearDown(() => imagesRoot.deleteSync(recursive: true));
    now = DateTime.utc(2026, 12, 31, 9);
    final testClock = Clock(() => now);
    final profiles = await loadTestSesoriProfiles(database: database);
    final agents = await loadTestSesoriAgents(database: database);
    final notices = ScriptedSessionNotices();
    final pages = QuestionPageRepository(
      dao: SesoriQuestionPageDao(database: database),
      clock: testClock,
    );
    todos = TodoRepository(
      dao: SesoriTodoDao(database: database),
      clock: testClock,
    );
    final records = SesoriToolRecordDao(database: database);
    final work = WorkListService(
      agents: agents,
      work: WorkListRepository(dao: records),
      pages: pages,
      todos: todos,
      pullRequests: FakePullRequestWatchService(),
      notices: notices,
      clock: testClock,
    );
    final secrets = await loadTestSecretService(database: database);
    final inbox = InboxService(
      agents: agents,
      profiles: profiles,
      pages: pages,
      todos: todos,
      pageDrafts: buildTestPageDraftService(imagesRoot: imagesRoot.path, secrets: secrets),
      validator: const PageSubmissionValidator(),
      notices: notices,
      answerNotices: const InboxAnswerNoticeBuilder(text: PageAnswerTextBuilder()),
      work: work,
      messages: SesoriMessageService(
        agents: agents,
        messages: SesoriMessageRepository(dao: records, clock: testClock),
        notices: notices,
        work: work,
        holds: SesoriMessageHoldTracker(),
      ),
      secrets: secrets,
      mcp: FakeMcpRepository(),
      relays: InboxRelayRepository(dao: records, clock: testClock),
    );
    addTearDown(inbox.dispose);
    profileId = (await profiles.createProfile(
      name: "Work",
      orchestratorPluginId: "claude",
      orchestratorAccountId: null,
    )).id;

    storage = FakeOsSecretStorageApi(available: true);
    final repository = await loadTestAddedMcpServers(database: database, storage: storage);
    servers = AddedMcpServerService(
      servers: repository,
      connections: AddedMcpConnectionRepository(
        createClient: AddedMcpClient.new,
        useLimit: const Duration(seconds: 10),
        idleLimit: const Duration(minutes: 1),
      ),
      tokens: testAddedMcpTokens(servers: repository, clock: testClock),
      agents: agents,
      notices: notices,
    );
    addTearDown(servers.dispose);
    signIns = AddedMcpSignInService(
      signIns: testAddedMcpSignIns(clock: testClock),
      servers: servers,
      setup: buildTestAddedMcpSetup(agents: agents, servers: servers, inbox: inbox, notices: notices),
      openLimit: AddedMcpSignInService.defaultOpenLimit,
    );
    addTearDown(signIns.dispose);
    final listener = AddedMcpSignInTodoListener(servers: servers, inbox: inbox)..start();
    addTearDown(listener.dispose);

    mcp = await StubMcpServer.start();
    addTearDown(mcp.stop);
    signInServer = await StubSignInServer.start();
    addTearDown(signInServer.stop);
    signInServer.protects(mcp: mcp);
  });

  Future<AddedMcpServer> signIn({required AddedMcpSignInPurpose purpose}) async {
    final (:page, :serverHost, returnAddress: _) = await signIns.start(attemptId: "try", purpose: purpose);
    expect(serverHost, mcp.address.host);
    return await signIns.finish(
      attemptId: "try",
      returned: "${signInServer.agree(page: "$page")}",
    );
  }

  Future<AddedMcpServer> addServer() => signIn(
    purpose: AddedMcpSignInToAdd(profileId: profileId, name: "Posts", address: "${mcp.address}"),
  );

  Future<void> use({required AddedMcpServer server}) =>
      servers.callTool(id: server.id, tool: "echo", arguments: const {});

  Future<AddedMcpServerState?> stateOf({required AddedMcpServer server}) async => [
    for (final found in await servers.serversOf(profileId: profileId))
      if (found.id == server.id) found.state,
  ].firstOrNull;

  /// Waits until every change so far has reached the To-dos.
  Future<List<Todo>> openTodos({required int count}) async {
    for (var i = 0; i < 200; i++) {
      if ((await todos.open(profileId: profileId)).length == count) break;
      await Future<void>.delayed(const Duration(milliseconds: 5));
    }
    await pumpEventQueue();
    return await todos.open(profileId: profileId);
  }

  Set<String> stored() => {for (final value in storage.values.values) utf8.decode(value)};
  int renewals() => signInServer.tokenRequests.where((fields) => fields["grant_type"] == "refresh_token").length;

  test("a refused token is renewed once for uses at the same time, which then work", () async {
    final log = captureLogOutput();
    final server = await addServer();
    await use(server: server);
    mcp.key = "Bearer revoked";

    await Future.wait([use(server: server), use(server: server), use(server: server)]);

    expect(renewals(), 1);
    expect(stored(), {"access-token-2", "renewal-token-2"});
    expect(await stateOf(server: server), AddedMcpServerState.ready);
    expect(await openTodos(count: 0), isEmpty);
    expect(log.text, isNot(contains("token-")));

    mcp.key = "Bearer revoked";
    await use(server: server);
    expect(stored(), {"access-token-3", "renewal-token-3"});
  });

  test("a token about to end is renewed before it is used", () async {
    final server = await addServer();
    now = now.add(const Duration(minutes: 58));
    await use(server: server);
    expect(renewals(), 0);

    now = now.add(const Duration(minutes: 2));
    mcp.requests.clear();
    await use(server: server);
    expect(renewals(), 1);
    expect({for (final request in mcp.requests) request.headers.value("authorization")}, {"Bearer access-token-2"});
  });

  test("a renewal without a new renewal token keeps the old one", () async {
    signInServer.keepsRenewalToken = true;
    final server = await addServer();
    for (final token in ["access-token-2", "access-token-3"]) {
      mcp.key = "Bearer revoked";
      await use(server: server);
      expect(stored(), {token, "renewal-token-1"});
    }
  });

  for (final error in ["invalid_grant", "invalid_client", "unauthorized_client"]) {
    test("$error ends the sign-in, with one To-do until the user signed in again", () async {
      final server = await addServer();
      mcp.key = "Bearer revoked";
      signInServer.tokenAnswer = (status: 400, body: jsonEncode({"error": error}));

      final ended = throwsA(
        isA<AddedMcpRefusedException>().having((error) => error.refusal, "refusal", AddedMcpRefusal.keyMissing),
      );
      await Future.wait([for (var i = 0; i < 3; i++) expectLater(use(server: server), ended)]);
      expect(await stateOf(server: server), AddedMcpServerState.signInNeeded);
      final todo = (await openTodos(count: 1)).single;
      expect(todo.title, "Sign in to Posts again");
      await expectLater(use(server: server), ended);
      expect((await openTodos(count: 1)).single.id, todo.id);

      signInServer
        ..tokenAnswer = null
        ..protects(mcp: mcp);
      await signIn(purpose: AddedMcpSignInToAdded(serverId: server.id));
      expect(await openTodos(count: 0), isEmpty);
      expect((await todos.find(id: todo.id))?.state, isA<TodoDone>());
      await use(server: server);
      expect(await stateOf(server: server), AddedMcpServerState.ready);
    });
  }

  test("a To-do filed while another sign-in is tried settles once that is stored", () async {
    final server = await addServer();
    final holdsList = Completer<void>();
    mcp.holdsList = holdsList.future;
    mcp.requests.clear();
    final change = servers.change(
      attemptId: null,
      id: server.id,
      name: null,
      address: "${mcp.address}",
      signIn: AddedMcpServerService.bearerSignIn(typed: signInServer.accessToken),
      access: null,
      allowed: null,
    );
    while (mcp.count(rpcMethod: "tools/list") == 0) {
      await Future<void>.delayed(const Duration(milliseconds: 1));
    }
    mcp.key = "Bearer revoked";
    signInServer.tokenAnswer = (status: 400, body: '{"error":"invalid_grant"}');
    await expectLater(use(server: server), throwsA(isA<AddedMcpRefusedException>()));
    expect(await openTodos(count: 1), hasLength(1));

    holdsList.complete();
    await change;
    expect(await openTodos(count: 0), isEmpty);
  });

  test("removing the server withdraws its To-do and deletes its tokens", () async {
    final server = await addServer();
    mcp.key = "Bearer revoked";
    signInServer.tokenAnswer = (status: 400, body: '{"error":"invalid_grant"}');
    await expectLater(use(server: server), throwsA(isA<AddedMcpRefusedException>()));
    final todo = (await openTodos(count: 1)).single;

    await servers.remove(id: server.id);
    expect(await openTodos(count: 0), isEmpty);
    expect((await todos.find(id: todo.id))?.state, isA<TodoWithdrawn>());
    expect(storage.values, isEmpty);
  });

  for (final answer in [
    (status: 400, body: '{"error":"invalid_request"}'),
    (status: 400, body: "<html></html>"),
    (status: 401, body: ""),
    (status: 403, body: ""),
    (status: 500, body: ""),
  ]) {
    test("an unclear answer (${answer.status} ${answer.body}) keeps the sign-in, and a later use renews", () async {
      final server = await addServer();
      mcp.key = "Bearer revoked";
      signInServer.tokenAnswer = answer;
      await expectLater(
        use(server: server),
        throwsA(
          isA<AddedMcpException>().having(
            (error) => "${error.problem}",
            "problem",
            AddedMcpProblemKind.unreachable.name,
          ),
        ),
      );
      expect(await stateOf(server: server), AddedMcpServerState.ready);
      expect(stored(), {"access-token-1", "renewal-token-1"});

      signInServer.tokenAnswer = null;
      await use(server: server);
      expect(stored(), {"access-token-2", "renewal-token-2"});
      expect(await openTodos(count: 0), isEmpty);
    });
  }

  test("a server removed while its sign-in is renewed leaves no token", () async {
    final server = await addServer();
    mcp.key = "Bearer revoked";
    final result = expectLater(use(server: server), throwsA(anything));
    while (renewals() == 0) {
      await Future<void>.delayed(const Duration(milliseconds: 1));
    }
    await servers.remove(id: server.id);
    await result;
    expect(storage.values, isEmpty);
  });
}
