import "dart:async";
import "dart:convert";
import "dart:io";

import "package:sesori_bridge/src/api/added_mcp_client.dart";
import "package:sesori_bridge/src/api/database/daos/sesori_profile_dao.dart";
import "package:sesori_bridge/src/api/database/database.dart";
import "package:sesori_bridge/src/models/added_mcp_call.dart";
import "package:sesori_bridge/src/repositories/added_mcp_connection_repository.dart";
import "package:sesori_bridge/src/repositories/added_mcp_server_repository.dart";
import "package:sesori_bridge/src/repositories/models/added_mcp_server.dart";
import "package:sesori_bridge/src/repositories/models/sesori_agent.dart";
import "package:sesori_bridge/src/repositories/sesori_agent_repository.dart";
import "package:sesori_bridge/src/services/added_mcp_server_service.dart";
import "package:test/test.dart";

import "../../helpers/added_mcp_test_support.dart";
import "../../helpers/log_capture.dart";
import "../../helpers/scripted_session_notices.dart";
import "../../helpers/secret_test_support.dart";
import "../../helpers/sesori_roster_test_support.dart";
import "../../helpers/stub_mcp_server.dart";
import "../../helpers/test_database.dart";

const _keySignIn = AddedMcpNewKeySignIn(header: "x-key", key: "sk-one");

void main() {
  late AppDatabase database;
  late FakeOsSecretStorageApi storage;
  late StubMcpServer stub;
  late SesoriAgentRepository agents;
  late AddedMcpServerRepository servers;
  late AddedMcpServerService service;
  late ScriptedSessionNotices notices;

  Future<void> start({Duration idleLimit = const Duration(minutes: 1)}) async {
    servers = await loadTestAddedMcpServers(database: database, storage: storage);
    service = AddedMcpServerService(
      servers: servers,
      connections: AddedMcpConnectionRepository(
        createClient: AddedMcpClient.new,
        useLimit: const Duration(seconds: 10),
        idleLimit: idleLimit,
      ),
      agents: agents,
      notices: notices,
    );
    addTearDown(service.dispose);
  }

  setUp(() async {
    database = createTestDatabase();
    addTearDown(database.close);
    storage = FakeOsSecretStorageApi(available: true);
    stub = await StubMcpServer.start();
    addTearDown(stub.stop);
    for (final id in ["work", "home"]) {
      await SesoriProfileDao(database: database).insertProfile(
        row: SesoriProfileDto(
          id: id,
          name: id,
          orchestratorPluginId: "codex",
          orchestratorAccountId: null,
          createdAt: 1,
          archivedAt: null,
        ),
      );
    }
    agents = await loadTestSesoriAgents(database: database);
    notices = ScriptedSessionNotices();
    await start();
  });

  Future<SesoriAgent> addAgent({
    required String name,
    required String profileId,
    SesoriAgentRole role = SesoriAgentRole.agent,
  }) async {
    await insertTestSession(
      db: database,
      sessionId: name,
      backendSessionId: name,
      pluginId: "codex",
      projectId: "project",
      isDedicated: false,
      createdAt: 1,
      worktreePath: null,
      baseBranch: null,
      baseCommit: null,
      agent: null,
      agentModel: null,
    );
    return await agents.addAgent(
      profileId: profileId,
      role: role,
      name: name,
      label: null,
      sessionId: name,
      pluginId: "codex",
    );
  }

  Future<AddedMcpServer> add({
    String name = "Posts",
    String? address,
    AddedMcpNewSignIn signIn = const AddedMcpNewNoSignIn(),
    AddedMcpAccess access = const AddedMcpAllAgents(),
    String attemptId = "try",
  }) => service.add(
    attemptId: attemptId,
    profileId: "work",
    name: name,
    address: address ?? "${stub.address}",
    signIn: signIn,
    access: access,
    purpose: null,
    claimRequest: null,
  );

  Future<AddedMcpServer> change({required AddedMcpServer server, Uri? address, AddedMcpNewSignIn? signIn}) =>
      service.change(
        attemptId: null,
        id: server.id,
        name: server.name,
        address: "${address ?? server.address}",
        signIn: signIn,
        access: server.access,
        claimRequest: null,
      );

  Future<AddedMcpServer> stored({required String id}) async =>
      await servers.serverById(id: id) ?? fail("The server $id is gone");

  Future<String> call({required AddedMcpServer server}) async =>
      switch (await service.callTool(id: server.id, tool: "echo", arguments: const {})) {
        AddedMcpCallResult(:final text) => text,
        final other => fail("Nothing was called: $other"),
      };

  List<String> keys() => [for (final value in storage.values.values) utf8.decode(value)];

  Matcher refuses(AddedMcpRefusal refusal) =>
      throwsA(isA<AddedMcpRefusedException>().having((error) => error.refusal, "refusal", refusal));
  Matcher throwsStatus(int status) => throwsA(
    isA<AddedMcpException>().having(
      (error) => error.problem,
      "problem",
      isA<AddedMcpHttpStatusProblem>().having((problem) => problem.status, "status", status),
    ),
  );

  group("adding", () {
    test("stores a server that answered, with its key only in the secret store", () async {
      stub.key = "sk-one";
      final log = captureLogOutput();
      final server = await add(signIn: _keySignIn);

      expect((await service.listTools(id: server.id)).single.name, "echo");
      expect(await call(server: server), "hello");
      expect(server.state, AddedMcpServerState.ready);
      expect(keys(), ["sk-one"]);
      final row = await database.customSelect("SELECT * FROM added_mcp_servers").getSingle();
      expect("${row.data}", isNot(contains("sk-one")));
      expect("$server ${server.signIn} $_keySignIn ${log.text}", isNot(contains("sk-one")));

      await start();
      expect(await call(server: server), "hello", reason: "after a restart");
    });

    test("stores nothing of a server that refused", () async {
      stub.key = "another";
      await expectLater(add(signIn: _keySignIn), throwsStatus(401));
      expect(await servers.serversOf(profileId: "work"), isEmpty);
      expect(keys(), isEmpty);
    });

    test("refuses what can't be stored before it asks the server", () async {
      final elsewhere = await addAgent(name: "elsewhere", profileId: "home");
      await add();
      stub.requests.clear();

      await expectLater(add(name: "pOSTS"), refuses(AddedMcpRefusal.nameTaken));
      await expectLater(add(name: " "), refuses(AddedMcpRefusal.invalidName));
      for (final address in [
        "http://a.example/mcp",
        "https://user:pass@a.example",
        "https://a.example/#part",
        "ftp://127.0.0.1",
        "a.example",
        "https://",
      ]) {
        await expectLater(add(name: "Other", address: address), refuses(AddedMcpRefusal.invalidAddress));
      }
      for (final signIn in const [
        AddedMcpNewKeySignIn(header: "x-key", key: "a\r\nhost: b"),
        AddedMcpNewKeySignIn(header: "x-key", key: ""),
        AddedMcpNewKeySignIn(header: "x key", key: "a"),
        AddedMcpNewKeySignIn(header: "Host", key: "a"),
        AddedMcpNewKeySignIn(header: "Mcp-Session-Id", key: "a"),
      ]) {
        await expectLater(add(name: "Other", signIn: signIn), refuses(AddedMcpRefusal.invalidKey));
      }
      await expectLater(
        add(
          name: "Other",
          access: AddedMcpChosenAgents(agentIds: {elsewhere.id}),
        ),
        refuses(AddedMcpRefusal.unknownAgent),
      );
      expect(stub.rpcMethods, isEmpty);
    });

    test("refuses a key that is too long for the store", () async {
      storage.maxValueBytes = 5;
      await expectLater(add(signIn: _keySignIn), refuses(AddedMcpRefusal.keyTooLong));
      expect(stub.rpcMethods, isEmpty);
    });

    test("without a secret store takes only a server without a key", () async {
      storage.available = false;
      await start();
      await expectLater(add(signIn: _keySignIn), refuses(AddedMcpRefusal.noSecretStore));
      expect(await call(server: await add()), "hello");
    });
  });

  group("tells about a new server", () {
    late SesoriAgent sesori;
    late SesoriAgent ana;

    setUp(() async {
      sesori = await addAgent(name: "sesori", profileId: "work", role: SesoriAgentRole.orchestrator);
      await addAgent(name: "sesori-home", profileId: "home", role: SesoriAgentRole.orchestrator);
      ana = await addAgent(name: "Ana", profileId: "work");
      await addAgent(name: "Ben", profileId: "work");
    });

    Map<String, String> told() => {for (final sent in notices.sent) sent.sessionId: sent.notice.guidance};

    test("for all agents, only Sesori", () async {
      await add();
      await pumpEventQueue();
      expect(told(), {
        "sesori":
            "The user added the service “Posts” (an MCP server) in Sesori. You may use it: list_added_tools shows its "
            "tools, call_added_tool uses one. So may all your agents. They read it in their brief, so tell only one "
            "whose open work needs it. Nothing to do now, unless it helps with work that is open.",
      });
      expect(notices.sent.single.notice.summary, "The user added the service “Posts”.");
    });

    test("for chosen agents, Sesori and those", () async {
      await add(access: AddedMcpChosenAgents(agentIds: {ana.id}));
      await pumpEventQueue();
      expect(told(), {
        "sesori":
            "The user added the service “Posts” (an MCP server) in Sesori. You can't use it yourself. The agents chosen "
            "for it, who were told too: Ana. Nothing to do now, unless it helps with work that is open.",
        "Ana":
            "The user added the service “Posts” (an MCP server) in Sesori. You may use it: list_added_tools shows its "
            "tools, call_added_tool uses one. Nothing to do now, unless it helps with work that is open.",
      });
    });

    test("for Sesori alone, no other agent is named", () async {
      await add(access: AddedMcpChosenAgents(agentIds: {sesori.id}));
      await pumpEventQueue();
      expect(told().keys, ["sesori"]);
      expect(told()["sesori"], contains("uses one. No agent of yours was chosen for it."));
    });

    test("nobody of one that refused, or that is gone before the notice goes out", () async {
      stub.key = "another";
      await expectLater(add(signIn: _keySignIn), throwsStatus(401));
      stub.key = null;
      final turn = Completer<void>();
      notices.turnEnds = turn.future;
      final server = await add();
      await service.remove(id: server.id);
      turn.complete();
      await pumpEventQueue();
      expect(notices.sent, isEmpty);
    });

    test("nobody of a try cancelled while its server is asked or stored", () async {
      final held = Completer<void>();
      stub.holdsList = held.future;
      final asked = expectLater(add(), throwsA(isA<AddedMcpException>()));
      while (stub.count(rpcMethod: "tools/list") == 0) {
        await Future<void>.delayed(const Duration(milliseconds: 5));
      }
      service.cancelAdd(attemptId: "try");
      await asked;
      held.complete();

      storage.onWrite = () => service.cancelAdd(attemptId: "try");
      await expectLater(add(signIn: _keySignIn), throwsA(isA<AddedMcpException>()));
      await pumpEventQueue();
      expect(notices.sent, isEmpty);
      expect(notices.waiting, 0);
    });
  });

  test("an agent that loses access before the notice goes out isn't told", () async {
    final ana = await addAgent(name: "Ana", profileId: "work");
    final ben = await addAgent(name: "Ben", profileId: "work");
    final turn = Completer<void>();
    notices.turnEnds = turn.future;
    final server = await add(
      access: AddedMcpChosenAgents(agentIds: {ana.id, ben.id}),
    );
    while (notices.waiting < 2) {
      await Future<void>.delayed(const Duration(milliseconds: 5));
    }
    await service.change(
      attemptId: null,
      id: server.id,
      name: server.name,
      address: "${server.address}",
      signIn: null,
      access: AddedMcpChosenAgents(agentIds: {ben.id}),
      claimRequest: null,
    );
    turn.complete();
    await pumpEventQueue();
    expect(notices.sent.map((sent) => sent.sessionId), ["Ben"]);
  });

  test("a stop comes too late for a server whose setup request is answered", () async {
    final added = await service.add(
      attemptId: "todo",
      profileId: "work",
      name: "Posts",
      address: "${stub.address}",
      signIn: const AddedMcpNewNoSignIn(),
      access: const AddedMcpAllAgents(),
      purpose: null,
      claimRequest: () async => service.cancelAdd(attemptId: "todo"),
    );
    expect((await service.serversOf(profileId: "work")).single.id, added.id);
  });

  test("a cancelled try stores nothing, whatever the server answers later", () async {
    final held = Completer<void>();
    stub.holdsList = held.future;
    final adding = expectLater(
      add(attemptId: "one", signIn: _keySignIn),
      throwsA(isA<AddedMcpException>()),
    );
    while (stub.count(rpcMethod: "tools/list") == 0) {
      await Future<void>.delayed(const Duration(milliseconds: 5));
    }
    service
      ..cancelAdd(attemptId: "another")
      ..cancelAdd(attemptId: "one");
    await adding;
    held.complete();
    await pumpEventQueue();
    expect(await service.serversOf(profileId: "work"), isEmpty);
    expect(keys(), isEmpty);

    final added = await add(attemptId: "two");
    service.cancelAdd(attemptId: "two");
    expect((await service.serversOf(profileId: "work")).single.id, added.id);
  });

  group("changing", () {
    test("the address needs a new key, never sends the old one there and deletes it", () async {
      final server = await add(signIn: _keySignIn);
      final other = await StubMcpServer.start();
      addTearDown(other.stop);

      await expectLater(change(server: server, address: other.address), refuses(AddedMcpRefusal.keyNeeded));
      expect(other.requests, isEmpty);
      expect(keys(), ["sk-one"]);

      final changed = await change(
        server: server,
        address: other.address,
        signIn: const AddedMcpNewKeySignIn(header: "x-key", key: "sk-two"),
      );
      expect(changed.address, other.address);
      expect(keys(), ["sk-two"]);
      stub.requests.clear();
      await call(server: server);
      expect(stub.rpcMethods, isEmpty);
      expect(other.requests.map((request) => request.headers.value("x-key")).toSet(), {"sk-two"});
    });

    test("keeps everything when the new key doesn't work", () async {
      stub.key = "sk-one";
      final server = await add(signIn: _keySignIn);
      await expectLater(
        change(
          server: server,
          signIn: const AddedMcpNewKeySignIn(header: "x-key", key: "sk-two"),
        ),
        throwsStatus(401),
      );
      expect(keys(), ["sk-one"]);
      expect(await call(server: server), "hello");
    });

    test("only the name asks the server nothing and keeps the key", () async {
      final server = await add(signIn: _keySignIn);
      stub.requests.clear();
      final changed = await service.change(
        attemptId: null,
        id: server.id,
        name: "posts",
        address: "${server.address}",
        signIn: null,
        access: const AddedMcpChosenAgents(agentIds: {}),
        claimRequest: null,
      );
      expect(changed.name, "posts");
      expect((changed.access as AddedMcpChosenAgents).agentIds, isEmpty);
      expect(stub.rpcMethods, isEmpty);
      expect(keys(), ["sk-one"]);
    });
  });

  test("keeps how many tools the server offered last", () async {
    stub.tools = ["echo", "post"];
    final server = await add();
    expect(server.toolCount, 2);

    stub.tools = ["echo"];
    await service.listTools(id: server.id);
    expect((await stored(id: server.id)).toolCount, 1);

    final other = await StubMcpServer.start();
    addTearDown(other.stop);
    other.tools = ["echo", "post", "read"];
    expect((await change(server: server, address: other.address)).toolCount, 3);
    expect(
      (await change(server: await stored(id: server.id))).toolCount,
      3,
      reason: "it wasn't asked anew",
    );
  });

  test("a listing that began before the address changed doesn't write its number of tools", () async {
    final server = await add();
    final other = await StubMcpServer.start();
    addTearDown(other.stop);
    other.tools = ["echo", "post"];
    final hold = Completer<void>();
    stub
      ..tools = ["echo", "post", "read"]
      ..holdsList = hold.future
      ..requests.clear();
    final listing = service.listTools(id: server.id);
    while (stub.count(rpcMethod: "tools/list") == 0) {
      await Future<void>.delayed(const Duration(milliseconds: 5));
    }
    // Only the row: the service would also end the listing.
    await servers.change(
      id: server.id,
      name: server.name,
      address: other.address,
      signIn: null,
      access: server.access,
      toolCount: 2,
      onStore: null,
    );
    hold.complete();
    expect(await listing, hasLength(3));
    expect((await stored(id: server.id)).toolCount, 2);
  });

  test("removing deletes the key and ends the session", () async {
    final server = await add(signIn: _keySignIn);
    await call(server: server);
    expect(stub.sessions, hasLength(1));

    await service.remove(id: server.id);
    expect(keys(), isEmpty);
    expect(stub.sessions, isEmpty);
    await expectLater(call(server: server), refuses(AddedMcpRefusal.unknownServer));
  });

  for (final status in [401, 403]) {
    test("a key refused with $status while the tools are listed needs a new sign-in until a use works again", () async {
      final server = await add(signIn: _keySignIn);
      stub
        ..key = "another"
        ..keyRefusal = status;
      final changed = expectLater(service.changes, emitsInOrder([null, null]));
      await expectLater(call(server: server), throwsStatus(status));
      expect((await stored(id: server.id)).state, AddedMcpServerState.signInNeeded);

      stub.key = null;
      await call(server: server);
      await call(server: server);
      expect((await stored(id: server.id)).state, AddedMcpServerState.ready);
      await changed;
    });
  }

  Future<void> answerOnly({required String tool, required HttpRequest request, required Object? id}) {
    final called =
        (jsonDecode(stub.requests.lastWhere((request) => request.rpcMethod == "tools/call").body)
                as Map<String, dynamic>)["params"]
            as Map<String, dynamic>;
    return called["name"] == tool
        ? stub.answer(request: request, id: id, text: "from $tool")
        : stub.refuse(request: request, status: 403);
  }

  test("a key refused with 403 for one call fails only that call, and another tool still answers", () async {
    stub.tools = ["echo", "other"];
    final server = await add(signIn: _keySignIn);
    stub.onCall = ({required request, required id}) => answerOnly(tool: "other", request: request, id: id);
    await expectLater(call(server: server), throwsStatus(403));
    expect((await stored(id: server.id)).state, AddedMcpServerState.ready);
    expect(
      await service.callTool(id: server.id, tool: "other", arguments: const {}),
      isA<AddedMcpCallResult>().having((result) => result.text, "text", "from other"),
    );
    expect((await stored(id: server.id)).state, AddedMcpServerState.ready);
  });

  test("a key refused with 401 for one call needs a new sign-in", () async {
    final server = await add(signIn: _keySignIn);
    stub.onCall = ({required request, required id}) => stub.refuse(request: request, status: 401);
    await expectLater(call(server: server), throwsStatus(401));
    expect((await stored(id: server.id)).state, AddedMcpServerState.signInNeeded);
  });

  test("a server without a key needs a sign-in after a 401, not after a 403", () async {
    final server = await add();
    stub.status = 403;
    await expectLater(call(server: server), throwsStatus(403));
    expect((await stored(id: server.id)).state, AddedMcpServerState.ready);

    stub.status = 401;
    await expectLater(call(server: server), throwsStatus(401));
    expect((await stored(id: server.id)).state, AddedMcpServerState.signInNeeded);

    stub.status = null;
    await call(server: server);
    expect((await stored(id: server.id)).state, AddedMcpServerState.ready);
  });

  test("a lost key needs a new sign-in", () async {
    final server = await add(signIn: _keySignIn);
    storage.values.clear();
    await expectLater(call(server: server), refuses(AddedMcpRefusal.keyMissing));
    expect((await stored(id: server.id)).state, AddedMcpServerState.signInNeeded);
  });

  test("a start deletes only the keys no server names, and none while the store is locked", () async {
    await add(signIn: _keySignIn);
    storage.values["key-lost"] = utf8.encode("sk-lost");
    storage.available = false;
    await start();
    expect(keys(), ["sk-one", "sk-lost"]);

    storage.available = true;
    await start();
    expect(keys(), ["sk-one"]);
  });

  test("an idle connection closes, and the next use opens one", () async {
    await start(idleLimit: const Duration(milliseconds: 50));
    final server = await add();
    await call(server: server);
    while (stub.sessions.isNotEmpty) {
      await Future<void>.delayed(const Duration(milliseconds: 10));
    }
    expect(await call(server: server), "hello");
  });

  test("a stop ends a call that is running, and no later one starts", () async {
    final server = await add();
    final called = Completer<void>();
    stub.onCall = ({required request, required id}) async => called.complete();
    final running = expectLater(
      call(server: server),
      throwsA(isA<AddedMcpException>().having((error) => error.callMayHaveRun, "callMayHaveRun", isTrue)),
    );
    await called.future;
    await service.dispose();
    await running;
    expect(stub.sessions, isEmpty);
    await expectLater(call(server: server), throwsA(isA<AddedMcpException>()));
  });

  test("an agent that is retired or moves to another profile leaves a server's list", () async {
    final retired = await addAgent(name: "retired", profileId: "work");
    final moved = await addAgent(name: "moved", profileId: "work");
    final stays = await addAgent(name: "stays", profileId: "work");
    final server = await add(
      access: AddedMcpChosenAgents(agentIds: {retired.id, moved.id, stays.id}),
    );
    Future<Set<String>> chosen() async => ((await stored(id: server.id)).access as AddedMcpChosenAgents).agentIds;

    await expectLater(
      agents.transaction<void>(
        action: () async {
          await agents.retire(agentId: retired.id);
          throw const FormatException("rolled back");
        },
      ),
      throwsFormatException,
    );
    expect(await chosen(), {retired.id, moved.id, stays.id});

    await agents.retire(agentId: retired.id);
    await agents.moveToProfile(agentId: moved.id, toProfileId: "home");
    expect(await chosen(), {stays.id});
  });

  test("a tool runs freely until its setting says otherwise", () async {
    final server = await add();
    Future<AddedMcpToolSetting> setting() async => (await stored(id: server.id)).settingOf(tool: "echo");

    expect(await setting(), AddedMcpToolSetting.alwaysAllow);
    for (final next in AddedMcpToolSetting.values.reversed) {
      await servers.setToolSetting(serverId: server.id, tool: "echo", setting: next);
      expect(await setting(), next);
    }
  });
}
