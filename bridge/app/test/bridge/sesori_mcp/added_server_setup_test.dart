import "package:sesori_bridge/src/api/added_mcp_client.dart";
import "package:sesori_bridge/src/api/database/daos/sesori_profile_dao.dart";
import "package:sesori_bridge/src/api/database/database.dart";
import "package:sesori_bridge/src/repositories/added_mcp_connection_repository.dart";
import "package:sesori_bridge/src/repositories/models/added_mcp_server.dart";
import "package:sesori_bridge/src/repositories/models/sesori_agent.dart";
import "package:sesori_bridge/src/repositories/sesori_agent_repository.dart";
import "package:sesori_bridge/src/routing/sesori_mcp/groups/added_tools/added_server_text_builder.dart";
import "package:sesori_bridge/src/routing/sesori_mcp/groups/added_tools/added_tool_group.dart";
import "package:sesori_bridge/src/routing/sesori_mcp/groups/added_tools/added_tool_text_builder.dart";
import "package:sesori_bridge/src/services/added_mcp_server_service.dart";
import "package:sesori_bridge/src/services/added_mcp_setup_service.dart";
import "package:sesori_bridge/src/services/added_tool_service.dart";
import "package:sesori_tool_interface/sesori_tool_interface.dart";
import "package:test/test.dart";

import "../../helpers/added_mcp_test_support.dart";
import "../../helpers/scripted_session_notices.dart";
import "../../helpers/secret_test_support.dart";
import "../../helpers/sesori_roster_test_support.dart";
import "../../helpers/stub_mcp_server.dart";
import "../../helpers/test_database.dart";

void main() {
  late AppDatabase database;
  late SesoriAgentRepository agents;
  late StubMcpServer stub;
  late AddedMcpServerService servers;
  late ScriptedSessionNotices notices;
  late AddedToolGroup tools;
  late SesoriAgent sesori;
  late SesoriAgent ana;
  late SesoriAgent ben;

  Future<SesoriAgent> addAgent({
    required String name,
    String profileId = "work",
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

  setUp(() async {
    database = createTestDatabase();
    addTearDown(database.close);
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
    servers = AddedMcpServerService(
      servers: await loadTestAddedMcpServers(
        database: database,
        storage: FakeOsSecretStorageApi(available: true),
      ),
      connections: AddedMcpConnectionRepository(
        createClient: AddedMcpClient.new,
        useLimit: const Duration(seconds: 10),
        idleLimit: const Duration(minutes: 1),
      ),
      agents: agents,
      notices: notices,
    );
    addTearDown(servers.dispose);
    tools = AddedToolGroup(
      tools: AddedToolService(agents: agents, servers: servers),
      texts: const AddedToolTextBuilder(),
      setup: AddedMcpSetupService(agents: agents, servers: servers),
      serverTexts: const AddedServerTextBuilder(),
    );
    sesori = await addAgent(name: "sesori", role: SesoriAgentRole.orchestrator);
    ana = await addAgent(name: "Ana");
    ben = await addAgent(name: "Ben");
  });

  Future<String> succeeds({required String tool, required Map<String, Object?> arguments}) async =>
      switch (await tools.call(
        tool: tool,
        caller: SesoriToolCaller(sessionId: sesori.sessionId),
        arguments: arguments,
      )) {
        SesoriToolSuccess(:final text) => text,
        SesoriToolFailure(:final text) => fail("$tool was refused: $text"),
      };

  Future<String> refused({
    required String tool,
    required Map<String, Object?> arguments,
    String session = "sesori",
  }) async => switch (await tools.call(
    tool: tool,
    caller: SesoriToolCaller(sessionId: session),
    arguments: arguments,
  )) {
    SesoriToolSuccess(:final text) => fail("$tool went through: $text"),
    SesoriToolFailure(:final text) => text,
  };

  Future<AddedMcpServer> stored() async => (await servers.serversOf(profileId: "work")).single;

  group("update_added_server", () {
    const tool = "update_added_server";

    Future<void> add({required AddedMcpAccess access}) async {
      await servers.add(
        attemptId: "try",
        profileId: "work",
        name: "Posts",
        address: "${stub.address}",
        signIn: const AddedMcpNewNoSignIn(),
        access: access,
      );
      await pumpEventQueue();
      notices.sent.clear();
    }

    test("gives a server to an agent, which is told, and takes it from another", () async {
      await add(access: AddedMcpChosenAgents(agentIds: {ana.id}));
      expect(
        await succeeds(
          tool: tool,
          arguments: {
            "server": "pOSTS",
            "give_to": [ben.id],
            "take_from": [ana.id],
          },
        ),
        "Posts: only Ben may use it.",
      );
      await pumpEventQueue();
      expect((await stored()).access, isA<AddedMcpChosenAgents>().having((a) => a.agentIds, "agentIds", {ben.id}));
      expect(notices.sent.single.sessionId, "Ben");
      expect(notices.sent.single.notice.guidance, contains("You may use it"));

      // One that could use it already hears nothing.
      await succeeds(
        tool: tool,
        arguments: {
          "server": "Posts",
          "give_to": [ben.id, "sesori"],
        },
      );
      await pumpEventQueue();
      expect(notices.sent, hasLength(1));
    });

    test("two calls at once both count", () async {
      await add(access: const AddedMcpChosenAgents(agentIds: {}));
      await Future.wait([
        for (final id in [ana.id, ben.id])
          succeeds(
            tool: tool,
            arguments: {
              "server": "Posts",
              "give_to": [id],
            },
          ),
      ]);
      expect(
        (await stored()).access,
        isA<AddedMcpChosenAgents>().having((access) => access.agentIds, "agentIds", {ana.id, ben.id}),
      );
    });

    test("gives it to all, wakes nobody, and from all takes it from one", () async {
      await add(access: const AddedMcpChosenAgents(agentIds: {}));
      expect(
        await succeeds(tool: tool, arguments: {"server": "Posts", "all_agents": true}),
        "Posts: you and all your agents may use it.",
      );
      expect(
        await succeeds(
          tool: tool,
          arguments: {
            "server": "Posts",
            "take_from": [ana.id],
          },
        ),
        "Posts: only you, Ben may use it.",
      );
      await pumpEventQueue();
      expect(notices.sent, isEmpty);
    });

    test("sets the line on what it is for, and keeps who may use it", () async {
      await add(access: const AddedMcpAllAgents());
      expect(
        await succeeds(tool: tool, arguments: {"server": "Posts", "purpose": " social posts "}),
        "Posts: you and all your agents may use it. In briefs: “Posts: social posts”.",
      );
      await succeeds(tool: tool, arguments: {"server": "Posts", "all_agents": true});
      expect((await stored()).purpose, "social posts");
    });

    test("refuses what it can't do, and changes nothing", () async {
      final hana = await addAgent(name: "Hana", profileId: "home");
      await add(access: const AddedMcpAllAgents());
      expect(
        await refused(tool: tool, arguments: {"server": "Posts", "purpose": "x"}, session: "Ana"),
        "Only Sesori, the orchestrator, can do this. Ask it with message_sesori and say what you need the service for.",
      );
      expect(
        await refused(tool: tool, arguments: {"server": "Mail", "all_agents": true}),
        "Your profile has no added service of that name. It has: Posts.",
      );
      for (final purpose in ["x" * 121, "one\ntwo", "hid\u200Bden"]) {
        expect(
          await refused(tool: tool, arguments: {"server": "Posts", "purpose": purpose}),
          "purpose must be one line of up to 120 characters.",
        );
      }
      expect(
        await refused(
          tool: tool,
          arguments: {
            "server": "Posts",
            "take_from": [hana.id],
          },
        ),
        "Your profile has no agent of the id “${hana.id}”. Find ids with list_agents; “sesori” is you.",
      );
      for (final arguments in [
        <String, Object?>{},
        {
          "all_agents": true,
          "give_to": [ana.id],
        },
      ]) {
        await expectLater(
          tools.call(
            tool: tool,
            caller: SesoriToolCaller(sessionId: sesori.sessionId),
            arguments: {"server": "Posts", ...arguments},
          ),
          throwsA(isA<InvalidToolArguments>()),
        );
      }
      expect((await stored()).access, isA<AddedMcpAllAgents>());
      expect((await stored()).purpose, isNull);
    });
  });
}
