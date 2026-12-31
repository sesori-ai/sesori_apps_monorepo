import "dart:async";
import "dart:convert";

import "package:clock/clock.dart";
import "package:sesori_bridge/src/api/added_mcp_client.dart";
import "package:sesori_bridge/src/api/database/daos/sesori_profile_dao.dart";
import "package:sesori_bridge/src/api/database/database.dart";
import "package:sesori_bridge/src/api/os_secret_storage_api.dart";
import "package:sesori_bridge/src/models/added_mcp_call.dart";
import "package:sesori_bridge/src/repositories/added_mcp_connection_repository.dart";
import "package:sesori_bridge/src/repositories/mappers/added_mcp_server_mapper.dart";
import "package:sesori_bridge/src/repositories/models/added_mcp_server.dart";
import "package:sesori_bridge/src/repositories/models/sesori_agent.dart";
import "package:sesori_bridge/src/repositories/sesori_agent_repository.dart";
import "package:sesori_bridge/src/routing/add_added_mcp_server_handler.dart";
import "package:sesori_bridge/src/routing/cancel_added_mcp_server_add_handler.dart";
import "package:sesori_bridge/src/routing/get_added_mcp_servers_handler.dart";
import "package:sesori_bridge/src/routing/remove_added_mcp_server_handler.dart";
import "package:sesori_bridge/src/services/added_mcp_server_service.dart";
import "package:sesori_bridge_foundation/sesori_bridge_foundation.dart" show PlatformOs;
import "package:sesori_shared/sesori_shared.dart";
import "package:test/test.dart";

import "../../helpers/added_mcp_test_support.dart";
import "../../helpers/log_capture.dart";
import "../../helpers/scripted_session_notices.dart";
import "../../helpers/secret_test_support.dart";
import "../../helpers/sesori_roster_test_support.dart";
import "../../helpers/stub_mcp_server.dart";
import "../../helpers/test_database.dart";
import "routing_test_helpers.dart";

const _key = "sk-FAKE-51c2e8-DO-NOT-LEAK";

void main() {
  late FakeOsSecretStorageApi storage;
  late AppDatabase database;
  late SesoriAgentRepository agents;
  late ScriptedSessionNotices notices;
  late StubMcpServer stub;
  late AddedMcpServerService service;

  Future<AddedMcpServerService> startService({required OsSecretStorageApi storage}) async {
    final repository = await loadTestAddedMcpServers(database: database, storage: storage);
    final started = AddedMcpServerService(
      servers: repository,
      connections: AddedMcpConnectionRepository(
        createClient: AddedMcpClient.new,
        useLimit: const Duration(seconds: 10),
        idleLimit: const Duration(minutes: 1),
      ),
      tokens: testAddedMcpTokens(servers: repository, clock: clock),
      agents: agents,
      notices: notices,
    );
    addTearDown(started.dispose);
    return started;
  }

  setUp(() async {
    database = createTestDatabase();
    addTearDown(database.close);
    await SesoriProfileDao(database: database).insertProfile(
      row: const SesoriProfileDto(
        id: "work",
        name: "Work",
        orchestratorPluginId: "codex",
        orchestratorAccountId: null,
        createdAt: 1,
        archivedAt: null,
      ),
    );
    agents = await loadTestSesoriAgents(database: database);
    notices = ScriptedSessionNotices();
    stub = await StubMcpServer.start();
    addTearDown(stub.stop);
    storage = FakeOsSecretStorageApi(available: true);
    service = await startService(storage: storage);
  });

  Future<AddAddedMcpServerResult> add({String name = "Posts", String? address, String? key}) async {
    final response = await AddAddedMcpServerHandler(servers: service).routeForTest(
      makeRequest(
        "POST",
        "/added-mcp-servers/add",
        body: jsonEncode(
          AddAddedMcpServerRequest(
            attemptId: "try",
            profileId: "work",
            name: name,
            address: address ?? "${stub.address}",
            key: key,
          ),
        ),
      ),
    );
    expect(response.status, 200);
    expect(response.body, isNot(contains(_key)));
    return AddAddedMcpServerResult.fromJson(jsonDecodeMap(response.body ?? ""));
  }

  Future<List<AddedMcpServerSummary>> list() async {
    final response = await GetAddedMcpServersHandler(servers: service).routeForTest(
      makeRequest("GET", "/added-mcp-servers?profile=work"),
    );
    expect(response.status, 200);
    expect(response.body, isNot(contains(_key)));
    return AddedMcpServerList.fromJson(jsonDecodeMap(response.body ?? "")).servers;
  }

  for (final (how, moves) in [("retired", false), ("moved", true)]) {
    test("lists whether all, some or none of the agents may use a server, none once the only one is $how", () async {
      await insertTestSession(
        db: database,
        sessionId: "ana",
        backendSessionId: "ana",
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
      final ana = await agents.addAgent(
        profileId: "work",
        role: SesoriAgentRole.agent,
        name: "ana",
        label: null,
        sessionId: "ana",
        pluginId: "codex",
      );
      await add();
      await service.add(
        attemptId: "chosen",
        profileId: "work",
        name: "Chosen",
        address: "${stub.address}",
        signIn: const AddedMcpNewNoSignIn(),
        access: AddedMcpChosenAgents(agentIds: {ana.id}),
        purpose: null,
        allowed: null,
      );
      Future<Map<String, AddedMcpServerUsers>> users() async => {
        for (final server in await list()) server.name: server.users,
      };
      expect(await users(), {"Posts": AddedMcpServerUsers.all, "Chosen": AddedMcpServerUsers.some});

      await SesoriProfileDao(database: database).insertProfile(
        row: const SesoriProfileDto(
          id: "home",
          name: "Home",
          orchestratorPluginId: "codex",
          orchestratorAccountId: null,
          createdAt: 1,
          archivedAt: null,
        ),
      );
      moves ? await agents.moveToProfile(agentId: ana.id, toProfileId: "home") : await agents.retire(agentId: ana.id);
      expect(await users(), {"Posts": AddedMcpServerUsers.all, "Chosen": AddedMcpServerUsers.none});
    });
  }

  for (final typed in [_key, "Bearer $_key", " bearer  $_key\n"]) {
    test("adds a server with the key once after Bearer: ${jsonEncode(typed.replaceAll(_key, "…"))}", () async {
      stub.key = "Bearer $_key";
      final log = captureLogOutput();
      final result = await add(key: typed);

      final server = (result as AddAddedMcpServerAdded).server;
      expect(server.signIn, AddedMcpServerSignIn.key);
      expect(server.status, AddedMcpServerStatus.ready);
      expect(server.users, AddedMcpServerUsers.all);
      expect(server.toolCount, 1);
      expect(await list(), [server]);
      expect(storage.values.values.map(utf8.decode), ["Bearer $_key"]);
      expect(log.text, isNot(contains(_key)));
    });
  }

  test("answers why nothing was added, without the key in the log", () async {
    final log = captureLogOutput();
    Future<void> expectProblem(AddedMcpServerProblem problem, Future<AddAddedMcpServerResult> result) async =>
        expect(await result, AddAddedMcpServerResult.notAdded(problem: problem));

    await expectProblem(AddedMcpServerProblem.invalidAddress, add(address: "http://a.example"));
    await expectProblem(AddedMcpServerProblem.invalidName, add(name: ""));
    await expectProblem(AddedMcpServerProblem.invalidKey, add(key: "Bearer "));
    stub.key = "another";
    for (final (status, withKey, without) in [
      (401, AddedMcpServerProblem.keyRefused, AddedMcpServerProblem.keyNeeded),
      (403, AddedMcpServerProblem.keyRefused, AddedMcpServerProblem.accessRefused),
      (404, AddedMcpServerProblem.notAnMcpServer, AddedMcpServerProblem.notAnMcpServer),
      (503, AddedMcpServerProblem.serverError, AddedMcpServerProblem.serverError),
    ]) {
      stub.keyRefusal = status;
      await expectProblem(withKey, add(key: _key));
      await expectProblem(without, add());
    }
    final address = "${stub.address}";
    await stub.stop();
    await expectProblem(AddedMcpServerProblem.unreachable, add(address: address, key: _key));
    expect(await list(), isEmpty);
    expect(storage.values, isEmpty);
    expect(log.text, isNot(contains(_key)));
    expect(
      const AddAddedMcpServerRequest(attemptId: "", profileId: "", name: "", address: "", key: _key).toString(),
      isNot(contains(_key)),
    );
  });

  test("every kind of failed connection has an answer of its own", () {
    expect(
      {
        for (final kind in AddedMcpProblemKind.values)
          kind: AddedMcpConnectionProblem(kind: kind).toAddProblem(hasKey: true),
      },
      {
        AddedMcpProblemKind.unreachable: AddedMcpServerProblem.unreachable,
        AddedMcpProblemKind.timeout: AddedMcpServerProblem.timeout,
        AddedMcpProblemKind.redirect: AddedMcpServerProblem.redirect,
        AddedMcpProblemKind.otherAddress: AddedMcpServerProblem.redirect,
        AddedMcpProblemKind.tooLarge: AddedMcpServerProblem.tooLarge,
        AddedMcpProblemKind.compressed: AddedMcpServerProblem.compressed,
        AddedMcpProblemKind.invalidAnswer: AddedMcpServerProblem.notAnMcpServer,
        AddedMcpProblemKind.serverError: AddedMcpServerProblem.serverError,
        AddedMcpProblemKind.closed: AddedMcpServerProblem.cancelled,
      },
    );
  });

  test("Linux, without a secret store, refuses a key and adds a server without a sign-in", () async {
    service = await startService(
      storage: OsSecretStorageApi.forPlatform(platform: PlatformOs.linux, scope: "test"),
    );
    expect(
      await add(key: _key),
      const AddAddedMcpServerResult.notAdded(problem: AddedMcpServerProblem.noSecretStore),
    );
    expect(stub.count(rpcMethod: "initialize"), 0);

    final added = await add() as AddAddedMcpServerAdded;
    expect(added.server.signIn, AddedMcpServerSignIn.none);
    expect(await list(), [added.server]);
  });

  test("a cancelled try answers so and adds nothing", () async {
    final held = Completer<void>();
    addTearDown(held.complete);
    stub.holdsList = held.future;
    final adding = add();
    while (stub.count(rpcMethod: "tools/list") == 0) {
      await Future<void>.delayed(const Duration(milliseconds: 5));
    }
    final response = await CancelAddedMcpServerAddHandler(servers: service).routeForTest(
      makeRequest(
        "POST",
        "/added-mcp-servers/add/cancel",
        body: jsonEncode(const CancelAddedMcpServerAddRequest(attemptId: "try")),
      ),
    );
    expect(response.status, 200);
    expect(await adding, const AddAddedMcpServerResult.notAdded(problem: AddedMcpServerProblem.cancelled));
    expect(await list(), isEmpty);
  });

  test("a try cancelled while its server is being stored leaves neither the server nor its key", () async {
    storage.onWrite = () => service.cancelAdd(attemptId: "try");
    expect(
      await add(key: _key),
      const AddAddedMcpServerResult.notAdded(problem: AddedMcpServerProblem.cancelled),
    );
    expect(await list(), isEmpty);
    expect(storage.values, isEmpty);
  });

  test("remove deletes the server and its key, and again does nothing", () async {
    final added = await add(key: _key) as AddAddedMcpServerAdded;
    for (var i = 0; i < 2; i++) {
      final response = await RemoveAddedMcpServerHandler(servers: service).routeForTest(
        makeRequest(
          "POST",
          "/added-mcp-servers/remove",
          body: jsonEncode(RemoveAddedMcpServerRequest(serverId: added.server.id)),
        ),
      );
      expect(response.status, 200);
      expect(await list(), isEmpty);
      expect(storage.values, isEmpty);
    }
  });
}
