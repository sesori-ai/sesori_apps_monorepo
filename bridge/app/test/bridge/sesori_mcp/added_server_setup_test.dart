import "dart:async";
import "dart:convert";

import "package:clock/clock.dart";
import "package:drift/drift.dart" show Value;
import "package:sesori_bridge/src/api/added_mcp_client.dart";
import "package:sesori_bridge/src/api/database/daos/sesori_profile_dao.dart";
import "package:sesori_bridge/src/api/database/database.dart";
import "package:sesori_bridge/src/repositories/added_mcp_connection_repository.dart";
import "package:sesori_bridge/src/repositories/models/added_mcp_browser_sign_in.dart";
import "package:sesori_bridge/src/repositories/models/added_mcp_server.dart";
import "package:sesori_bridge/src/repositories/models/sesori_agent.dart";
import "package:sesori_bridge/src/repositories/models/todo.dart";
import "package:sesori_bridge/src/repositories/sesori_agent_repository.dart";
import "package:sesori_bridge/src/routing/answer_approval_handler.dart";
import "package:sesori_bridge/src/routing/sesori_mcp/groups/added_tools/added_server_text_builder.dart";
import "package:sesori_bridge/src/routing/sesori_mcp/groups/added_tools/added_tool_group.dart";
import "package:sesori_bridge/src/routing/sesori_mcp/groups/added_tools/added_tool_text_builder.dart";
import "package:sesori_bridge/src/services/added_mcp_server_service.dart";
import "package:sesori_bridge/src/services/added_mcp_setup_service.dart";
import "package:sesori_bridge/src/services/added_mcp_sign_in_service.dart";
import "package:sesori_bridge/src/services/added_tool_service.dart";
import "package:sesori_bridge/src/services/inbox_service.dart";
import "package:sesori_shared/sesori_shared.dart";
import "package:sesori_tool_interface/sesori_tool_interface.dart";
import "package:test/test.dart";

import "../../helpers/added_mcp_test_support.dart";
import "../../helpers/inbox_test_support.dart";
import "../../helpers/log_capture.dart";
import "../../helpers/scripted_session_notices.dart";
import "../../helpers/secret_test_support.dart";
import "../../helpers/sesori_roster_test_support.dart";
import "../../helpers/stub_mcp_server.dart";
import "../../helpers/stub_sign_in_server.dart";
import "../../helpers/test_database.dart";
import "../routing/routing_test_helpers.dart";

void main() {
  late AppDatabase database;
  late SesoriAgentRepository agents;
  late StubMcpServer stub;
  late FakeOsSecretStorageApi storage;
  late AddedMcpServerService servers;
  late ScriptedSessionNotices notices;
  late InboxService inbox;
  late AddedMcpSetupService setup;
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
    // Each agent joins later than the one before, which is the order they show in.
    var joined = 0;
    agents = await withClock(
      Clock(() => DateTime.fromMillisecondsSinceEpoch(joined++)),
      () => loadTestSesoriAgents(database: database),
    );
    notices = ScriptedSessionNotices();
    storage = FakeOsSecretStorageApi(available: true);
    final repository = await loadTestAddedMcpServers(
      database: database,
      storage: storage,
    );
    servers = AddedMcpServerService(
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
    addTearDown(servers.dispose);
    inbox = await loadTestInbox(database: database, agents: agents, notices: notices);
    setup = buildTestAddedMcpSetup(agents: agents, servers: servers, inbox: inbox, notices: notices);
    tools = AddedToolGroup(
      tools: AddedToolService(agents: agents, servers: servers),
      texts: const AddedToolTextBuilder(),
      setup: setup,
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
        purpose: null,
        allowed: null,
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

  group("request_added_server", () {
    const tool = "request_added_server";
    const key = "sk-FAKE-6f1c-DO-NOT-LEAK";

    Map<String, Object?> asked({
      String name = "Posts",
      String? address,
      String signIn = "none",
      List<String>? agentIds,
      String why = "Marketing needs it.",
    }) => {
      "name": name,
      "address": address ?? "${stub.address}",
      "sign_in": signIn,
      if (agentIds == null) "all_agents": true else "agent_ids": agentIds,
      "purpose": "social posts",
      "why": why,
    };

    Map<String, Object?> move({required Uri address, String signIn = "none"}) => {
      "name": "posts",
      "address": "$address",
      "sign_in": signIn,
      "why": "It moved.",
      "change_address": true,
    };

    Future<List<Todo>> waiting() => inbox.openApprovals();

    Future<Todo> request(Map<String, Object?> arguments) async {
      final text = await succeeds(tool: tool, arguments: arguments);
      return (await waiting()).singleWhere((todo) => text.contains(todo.id));
    }

    Future<TodoSettleResult> answer({
      required Todo todo,
      String decision = "approve",
      String? note,
      String? key,
      String? attemptId,
    }) async {
      final response = await AnswerApprovalHandler(inbox: inbox, setup: setup).routeForTest(
        makeRequest(
          "POST",
          "/todo/approval",
          body: jsonEncode({
            "todoId": todo.id,
            "decision": decision,
            "note": ?note,
            "key": ?key,
            "attemptId": ?attemptId,
          }),
        ),
      );
      await pumpEventQueue();
      expect(response.status, 200, reason: response.body);
      return TodoSettleResult.fromJson(jsonDecode(response.body ?? "") as Map<String, dynamic>);
    }

    Future<void> expectNothingStored() async {
      expect(await servers.serversOf(profileId: "work"), isEmpty);
      expect(storage.values, isEmpty);
    }

    List<String> toldSesori() => [
      for (final sent in notices.sent)
        if (sent.sessionId == "sesori") sent.notice.guidance,
    ];

    Future<AddedMcpServer> addDirectly({String name = "Posts", AddedMcpNewSignIn? signIn}) async {
      final added = await servers.add(
        attemptId: "direct",
        profileId: "work",
        name: name,
        address: "${stub.address}",
        signIn: signIn ?? const AddedMcpNewNoSignIn(),
        access: AddedMcpChosenAgents(agentIds: {ana.id}),
        purpose: "old line",
        allowed: null,
      );
      await pumpEventQueue();
      notices.sent.clear();
      return added;
    }

    test("files what the user will see, tries nothing, and says what happens next", () async {
      final text = await succeeds(
        tool: tool,
        arguments: asked(name: " Posts ", signIn: "key", agentIds: [ana.id, "sesori"]),
      );
      final todo = (await waiting()).single;
      expect(
        text,
        "Asked the user: “Set up Posts” waits in their inbox (To-do id: ${todo.id}). Nothing changes until they allow "
        "it, and you get a notice with the outcome. Calling again with the same name replaces it.",
      );
      expect(todo.title, "Set up Posts");
      expect(
        (todo.kind as TodoApproval).approval,
        SesoriInboxApproval.mcpServerSetup(
          serverName: "Posts",
          connection: McpServerSetupConnection.web(address: "${stub.address}", signIn: AddedMcpServerSignIn.key),
          replaces: null,
          access: McpServerSetupAccess.chosenAgents(
            agents: [
              McpServerSetupAgent(id: sesori.id, name: "Sesori"),
              McpServerSetupAgent(id: ana.id, name: "Ana"),
            ],
          ),
          purpose: "social posts",
          why: "Marketing needs it.",
        ),
      );
      expect(
        todo.details,
        "Sesori: “Marketing needs it.”\n\nWeb address:\n\n```\n${stub.address}\n```\n\nWho can use it: Sesori, Ana\n\n"
        "Tools: All its tools run without asking\n\nNeeds a key\n\nUpdate the Sesori app to answer this.",
      );
      expect(stub.requests, isEmpty);
      await expectNothingStored();
    });

    test("allowed with a key: one notice each, and the key is nowhere but in the secret store", () async {
      final log = captureLogOutput();
      stub.key = "Bearer $key";
      final todo = await request(asked(signIn: "key", agentIds: [ana.id]));

      expect(
        await answer(todo: todo, key: "wrong-$key"),
        const TodoSettleTryFailed(problem: AddedMcpServerProblem.keyRefused),
      );
      expect(await answer(todo: todo), const TodoSettleTryFailed(problem: AddedMcpServerProblem.keyNeeded));
      expect((await waiting()).single.id, todo.id);
      expect(notices.sent, isEmpty);
      await expectNothingStored();

      expect(await answer(todo: todo, note: " only drafts ", key: " $key "), const TodoSettleAccepted());
      final server = await stored();
      expect((server.name, server.purpose), ("Posts", "social posts"));
      expect(server.access, isA<AddedMcpChosenAgents>().having((a) => a.agentIds, "agentIds", {ana.id}));
      expect(storage.values.values.map(utf8.decode), ["Bearer $key"]);
      expect(notices.sent.map((sent) => sent.sessionId), unorderedEquals(["Ana", "sesori"]));
      final told = notices.sent.singleWhere((sent) => sent.sessionId == "sesori").notice;
      expect(told.summary, "You allowed “Set up Posts”.");
      expect(
        told.guidance,
        contains(
          "Setup request “Set up Posts” (id: ${todo.id}): the user allowed it, so the service “Posts” is added. It is "
          "for Ana; the agents among them were told. Their note: “only drafts”",
        ),
      );

      final rows = [
        for (final table in database.allTables)
          for (final row in await database.customSelect("SELECT * FROM ${table.actualTableName}").get()) "${row.data}",
      ].join("\n");
      expect(rows, contains("social posts"));
      for (final place in [
        rows,
        "$log",
        for (final sent in notices.sent) "${sent.notice.guidance}${sent.notice.summary}",
      ]) {
        expect(place, isNot(contains(key)));
      }
      final body = AnswerApprovalRequest(
        todoId: todo.id,
        decision: SesoriApprovalDecision.approve,
        allowForSeconds: null,
        note: null,
        key: key,
        attemptId: "try-1",
      );
      expect("$body", isNot(contains(key)));
    });

    test("declined, with and without a note: nothing is tried, and Sesori hears it once", () async {
      expect(
        await answer(todo: await request(asked()), decision: "deny", note: "Not this one"),
        const TodoSettleAccepted(),
      );
      expect(notices.sent.single.notice.summary, "You declined “Set up Posts”.");
      expect(toldSesori().single, contains("the user declined it, so nothing was added or changed."));
      expect(toldSesori().single, contains("Their note: “Not this one”"));

      final again = await request(asked());
      expect(await answer(todo: again, decision: "deny"), const TodoSettleAccepted());
      expect(toldSesori(), hasLength(2));
      expect(toldSesori().last, isNot(contains("Their note")));
      expect(await answer(todo: again), const TodoSettleAlreadySettled());
      expect(stub.requests, isEmpty);
      await expectNothingStored();
    });

    test("one that names a key is allowed without one when the server needs none", () async {
      expect(await answer(todo: await request(asked(signIn: "key"))), const TodoSettleAccepted());
      expect((await stored()).signIn, isA<AddedMcpNoSignIn>());
      expect(storage.values, isEmpty);
    });

    test("declined after a try that only another request can put right, tells Sesori how", () async {
      stub.key = "Bearer $key";
      final keyless = await request(asked());
      expect(await answer(todo: keyless), const TodoSettleTryFailed(problem: AddedMcpServerProblem.keyNeeded));
      expect(await answer(todo: keyless, decision: "deny"), const TodoSettleAccepted());
      expect(
        toldSesori().single,
        contains("the server asks for a sign-in. Unless their note says otherwise, ask again"),
      );
      expect(toldSesori().single, isNot(contains("Don't ask again")));

      stub
        ..key = null
        ..status = 307;
      final moved = await request(asked());
      expect(await answer(todo: moved), const TodoSettleTryFailed(problem: AddedMcpServerProblem.redirect));
      expect(await answer(todo: moved, decision: "deny"), const TodoSettleAccepted());
      expect(toldSesori().last, contains("its address leads to a different one."));

      stub.status = 500;
      final broken = await request(asked());
      expect(await answer(todo: broken), const TodoSettleTryFailed(problem: AddedMcpServerProblem.serverError));
      expect(await answer(todo: broken, decision: "deny"), const TodoSettleAccepted());
      expect(toldSesori().last, contains("Don't ask again by yourself."));
      await expectNothingStored();
    });

    test("asking again replaces the waiting request, also while the old one is tried", () async {
      final first = await request(asked());
      final other = await request(asked(name: "Mail"));
      final held = Completer<void>();
      stub.holdsList = held.future;
      final answering = answer(todo: first);
      while (stub.count(rpcMethod: "tools/list") == 0) {
        await Future<void>.delayed(const Duration(milliseconds: 5));
      }
      final second = await request(asked(name: "pOSTS", why: "Now for sales."));
      expect(await answering, const TodoSettleAlreadySettled());
      held.complete();
      await pumpEventQueue();

      expect((await waiting()).map((todo) => todo.id), unorderedEquals([other.id, second.id]));
      expect(
        (await inbox.approval(todoId: first.id))?.state,
        isA<TodoWithdrawn>().having((state) => state.reason, "reason", "Sesori asked again."),
      );
      expect(await answer(todo: first), const TodoSettleAlreadySettled());
      await expectNothingStored();
      expect(await answer(todo: second), const TodoSettleAccepted());
    });

    test("a request that was allowed, declined or replaced is handled everywhere, once it is stored", () async {
      final handled = <(String, bool)>[];
      final listening = inbox.handledItems.listen((item) async {
        final todo = await inbox.approval(todoId: item.itemId);
        handled.add((item.itemId, todo?.state is TodoOpen));
      });
      addTearDown(listening.cancel);

      final replaced = await request(asked());
      final allowed = await request(asked());
      await pumpEventQueue();
      expect(handled, [(replaced.id, false)]);
      expect(await answer(todo: allowed), const TodoSettleAccepted());
      final declined = await request(asked(name: "Mail"));
      expect(await answer(todo: declined, decision: "deny"), const TodoSettleAccepted());
      await pumpEventQueue();
      expect(handled, [(replaced.id, false), (allowed.id, false), (declined.id, false)]);
    });

    test("of two requests at the same moment only one stays open", () async {
      final texts = await Future.wait([
        for (final address in [stub.address, stub.address.replace(path: "/other")])
          succeeds(tool: tool, arguments: {...asked(), "address": "$address"}),
      ]);
      final open = (await waiting()).single;
      final ids = [for (final text in texts) RegExp("todo-[0-9a-f]+").firstMatch(text)?.group(0) ?? ""];
      expect(ids.toSet(), hasLength(2));
      expect(ids, contains(open.id));
      final replaced = await inbox.approval(todoId: ids.singleWhere((id) => id != open.id));
      expect(replaced?.state, isA<TodoWithdrawn>());
    });

    test("a stop comes too late once the server is being stored", () async {
      final todo = await request(asked(signIn: "key"));
      storage.onWrite = () => servers.cancelAdd(attemptId: "try-1");
      expect(await answer(todo: todo, key: key, attemptId: "try-1"), const TodoSettleAccepted());
      expect(await servers.serversOf(profileId: "work"), hasLength(1));
      expect(storage.values, hasLength(1));
    });

    test("allowed on two devices, a stop of one try leaves the other running", () async {
      final todo = await request(asked());
      final held = Completer<void>();
      stub.holdsList = held.future;
      final first = answer(todo: todo, attemptId: "try-1");
      final second = answer(todo: todo, attemptId: "try-2");
      while (stub.count(rpcMethod: "tools/list") < 2) {
        await Future<void>.delayed(const Duration(milliseconds: 5));
      }
      servers.cancelAdd(attemptId: "try-1");
      expect(await first, const TodoSettleTryFailed(problem: AddedMcpServerProblem.cancelled));
      expect((await waiting()).single.id, todo.id);
      await expectNothingStored();
      held.complete();
      expect(await second, const TodoSettleAccepted());
      expect((await stored()).name, "Posts");
    });

    test("asked again or declined, every running try of the request stops", () async {
      Future<List<TodoSettleResult>> twoTries({required Todo todo, required Future<void> Function() end}) async {
        final held = Completer<void>();
        stub.holdsList = held.future;
        final before = stub.count(rpcMethod: "tools/list");
        final answers = [
          for (final id in ["try-1", "try-2"]) answer(todo: todo, attemptId: id),
        ];
        while (stub.count(rpcMethod: "tools/list") < before + 2) {
          await Future<void>.delayed(const Duration(milliseconds: 5));
        }
        await end();
        final results = await Future.wait(answers);
        held.complete();
        return results;
      }

      final replaced = await request(asked());
      expect(
        await twoTries(todo: replaced, end: () => request(asked())),
        everyElement(const TodoSettleAlreadySettled()),
      );
      final declined = (await waiting()).single;
      expect(
        await twoTries(
          todo: declined,
          end: () async => expect(await answer(todo: declined, decision: "deny"), const TodoSettleAccepted()),
        ),
        everyElement(const TodoSettleAlreadySettled()),
      );
      await expectNothingStored();
    });

    test("of two answers at once one wins, whatever they are", () async {
      final todo = await request(asked());
      final results = await Future.wait([answer(todo: todo), answer(todo: todo)]);
      expect(results, unorderedEquals([const TodoSettleAccepted(), const TodoSettleAlreadySettled()]));
      expect(await servers.serversOf(profileId: "work"), hasLength(1));
      expect(toldSesori(), hasLength(1));

      final mail = await request(asked(name: "Mail"));
      final held = Completer<void>();
      stub.holdsList = held.future;
      final before = stub.count(rpcMethod: "tools/list");
      final allowing = answer(todo: mail);
      while (stub.count(rpcMethod: "tools/list") == before) {
        await Future<void>.delayed(const Duration(milliseconds: 5));
      }
      expect(await answer(todo: mail, decision: "deny"), const TodoSettleAccepted());
      expect(await allowing, const TodoSettleAlreadySettled());
      held.complete();
      await pumpEventQueue();
      expect((await stored()).name, "Posts");
    });

    test("a waiting request outlives a bridge restart and Approve everything, and can still be answered", () async {
      await (database.update(database.sessionTable)..where((row) => row.sessionId.equals("sesori"))).write(
        const SessionTableCompanion(approvalOverride: Value(SessionApprovalMode.yolo)),
      );
      final todo = await request(asked());
      await pumpEventQueue();
      expect((await waiting()).single.id, todo.id);
      expect(stub.requests, isEmpty);

      inbox = await loadTestInbox(database: database, agents: agents, notices: notices);
      setup = buildTestAddedMcpSetup(agents: agents, servers: servers, inbox: inbox, notices: notices);
      await inbox.resumePending();
      expect((await waiting()).single.id, todo.id);
      expect(await answer(todo: todo), const TodoSettleAccepted());
      expect((await stored()).name, "Posts");
    });

    group("a new address", () {
      late StubMcpServer moved;

      setUp(() async {
        moved = await StubMcpServer.start();
        addTearDown(moved.stop);
      });

      test("shows both, says that the key is needed again, and keeps agents and purpose", () async {
        stub.key = "Bearer old-key";
        final server = await addDirectly(signIn: AddedMcpServerService.bearerSignIn(typed: "old-key"));
        final todo = await request(move(address: moved.address, signIn: "key"));
        expect(todo.title, "Change Posts");
        expect(
          todo.details,
          allOf(
            contains("Old web address:\n\n```\n${stub.address}\n```"),
            contains("New web address:\n\n```\n${moved.address}\n```"),
            contains("Needs a key. You'll need to enter the key again."),
          ),
        );
        expect(
          ((todo.kind as TodoApproval).approval as SesoriApprovalMcpServerSetup).replaces,
          McpServerSetupReplaced(
            serverId: server.id,
            connection: McpServerSetupConnection.web(address: "${stub.address}", signIn: AddedMcpServerSignIn.key),
          ),
        );
        expect((await stored()).address, stub.address);

        expect(moved.requests, isEmpty);
        moved.key = "Bearer $key";
        expect(
          await answer(todo: todo),
          const TodoSettleTryFailed(problem: AddedMcpServerProblem.keyNeeded),
        );
        expect((await stored()).address, stub.address);
        expect(await answer(todo: todo, key: key), const TodoSettleAccepted());
        final after = await stored();
        expect((after.id, after.address, after.purpose), (server.id, moved.address, "old line"));
        expect(after.access, isA<AddedMcpChosenAgents>().having((a) => a.agentIds, "agentIds", {ana.id}));
        expect(storage.values.values.map(utf8.decode), ["Bearer $key"]);
        expect(notices.sent.single.notice.summary, "You allowed “Change Posts”.");
        expect(toldSesori().single, contains("the service “Posts” uses the new address now."));
      });

      test("cancelled while it is tried, keeps the old address and its key, and stays open", () async {
        stub.key = "Bearer old-key";
        await addDirectly(signIn: AddedMcpServerService.bearerSignIn(typed: "old-key"));
        moved.key = "Bearer $key";
        final todo = await request(move(address: moved.address, signIn: "key"));
        final held = Completer<void>();
        moved.holdsList = held.future;
        final answering = answer(todo: todo, key: key, attemptId: "try-1");
        while (moved.count(rpcMethod: "tools/list") == 0) {
          await Future<void>.delayed(const Duration(milliseconds: 5));
        }
        servers.cancelAdd(attemptId: "try-1");
        expect(await answering, const TodoSettleTryFailed(problem: AddedMcpServerProblem.cancelled));
        held.complete();
        await pumpEventQueue();
        final after = await stored();
        expect(after.address, stub.address);
        expect(storage.values.values.map(utf8.decode), ["Bearer old-key"]);
        expect(await servers.listTools(id: after.id), isNotEmpty);
        expect((await waiting()).single.id, todo.id);

        expect(await answer(todo: todo, key: key), const TodoSettleAccepted());
        expect((await stored()).address, moved.address);
      });

      test("without an old key doesn't say that it is needed again, and changes nothing when declined", () async {
        await addDirectly();
        final todo = await request(move(address: moved.address, signIn: "key"));
        expect(todo.details, allOf(contains("Needs a key"), isNot(contains("again"))));

        await agents.retire(agentId: ana.id);
        final unused = await request(move(address: moved.address));
        expect(unused.details, isNot(contains("Who can use it")));
        await answer(todo: unused, decision: "deny");
        expect((await stored()).address, stub.address);
        expect(moved.requests, isEmpty);
      });

      test("is refused for the present address and an unknown server", () async {
        await addDirectly();
        expect(
          await refused(
            tool: tool,
            arguments: move(address: stub.address),
          ),
          "The service has that address already. For a new key, the user has to remove the server in Settings and add "
          "it again.",
        );
        expect(
          await refused(
            tool: tool,
            arguments: {
              ...move(address: moved.address),
              "name": "Mail",
            },
          ),
          "Your profile has no added service of that name. It has: Posts.",
        );
        expect(await waiting(), isEmpty);
      });
    });

    group("no longer fits when allowed, so it closes and Sesori hears why:", () {
      Future<void> expectClosed({required Todo todo, required String because}) async {
        notices.sent.clear();
        expect(await answer(todo: todo), const TodoSettleAlreadySettled());
        expect(
          (await inbox.approval(todoId: todo.id))?.state,
          isA<TodoWithdrawn>().having(
            (state) => state.reason,
            "reason",
            "Something changed after Sesori asked, so nothing was added or changed.",
          ),
        );
        expect(
          notices.sent.single.notice.summary,
          "“${todo.title}” no longer fits, so nothing was added or changed.",
        );
        expect(toldSesori().single, contains("because $because. The request is closed."));
        await answer(todo: todo);
        expect(notices.sent, hasLength(1));
      }

      test("the name is taken", () async {
        final todo = await request(asked());
        final server = await addDirectly(name: "POSTS");
        await expectClosed(todo: todo, because: "a service of that name was added meanwhile");
        expect((await stored()).id, server.id);
      });

      test("a chosen agent left", () async {
        final todo = await request(asked(agentIds: [ana.id, ben.id]));
        await agents.retire(agentId: ben.id);
        await expectClosed(todo: todo, because: "an agent chosen for it has left your profile");
        await expectNothingStored();
      });

      test("the server to change was removed, or has another address by now", () async {
        final moved = await StubMcpServer.start();
        addTearDown(moved.stop);
        final server = await addDirectly();
        final todo = await request(move(address: moved.address));
        await servers.change(
          attemptId: null,
          id: server.id,
          name: null,
          address: "${stub.address}/other",
          signIn: null,
          access: null,
          allowed: null,
        );
        await expectClosed(todo: todo, because: "the service's address was changed meanwhile");
        final next = await request(move(address: moved.address));
        await servers.remove(id: server.id);
        await expectClosed(todo: next, because: "the service was removed meanwhile");
        expect(moved.requests, isEmpty);
      });
    });

    test("refuses at once what can't be asked, and files nothing", () async {
      await addDirectly();
      expect(await refused(tool: tool, arguments: asked(), session: "Ana"), contains("Ask it with message_sesori"));
      expect(await refused(tool: tool, arguments: asked()), contains("pass change_address"));
      expect(
        await refused(
          tool: tool,
          arguments: asked(name: "x" * 61),
        ),
        "name must be one line of up to 60 characters.",
      );
      for (final address in ["npx -y some-server", "http://mcp.example/mcp", "https://user:pw@mcp.example"]) {
        expect(
          await refused(
            tool: tool,
            arguments: asked(name: "Mail", address: address),
          ),
          startsWith("address must be a full https web address"),
        );
      }
      expect(
        await refused(
          tool: tool,
          arguments: asked(name: "Mail", agentIds: ["nobody"]),
        ),
        contains("no agent of the id “nobody”"),
      );
      expect(
        await refused(
          tool: tool,
          arguments: asked(name: "Mail", why: "one\ntwo"),
        ),
        "why must be one line of up to 300 characters.",
      );
      for (final arguments in [
        asked(name: "Mail", signIn: "other"),
        asked(name: "Mail", agentIds: []),
        {...asked(name: "Mail"), "purpose": " "},
        {...asked(), "change_address": true},
      ]) {
        await expectLater(
          tools.call(
            tool: tool,
            caller: SesoriToolCaller(sessionId: sesori.sessionId),
            arguments: arguments,
          ),
          throwsA(isA<InvalidToolArguments>()),
        );
      }
      expect(await waiting(), isEmpty);
    });

    group("for a server with a sign-in in the browser,", () {
      late StubSignInServer signInServer;
      late AddedMcpSignInService signIns;

      setUp(() async {
        signInServer = await StubSignInServer.start();
        addTearDown(signInServer.stop);
        signInServer.protects(mcp: stub);
        signIns = AddedMcpSignInService(
          signIns: testAddedMcpSignIns(clock: clock),
          servers: servers,
          setup: setup,
          openLimit: AddedMcpSignInService.defaultOpenLimit,
        );
        addTearDown(signIns.dispose);
      });

      Future<String> agreed({required Todo todo, String? note}) async {
        final (:page, :serverHost, returnAddress: _) = await signIns.start(
          attemptId: "try",
          purpose: AddedMcpSignInToSetUp(todoId: todo.id, note: note),
        );
        expect(serverHost, stub.address.host);
        return "${signInServer.agree(page: "$page")}";
      }

      Matcher fails(AddedMcpSignInProblem problem) =>
          throwsA(isA<AddedMcpSignInException>().having((error) => error.problem, "problem", problem));

      test("signing in allows it: the server is as asked, and Sesori hears it once", () async {
        final todo = await request(asked(signIn: "browser", agentIds: [ana.id]));
        // Allowing without a sign-in changes nothing.
        expect(
          await answer(todo: todo),
          const TodoSettleResult.tryFailed(problem: AddedMcpServerProblem.signInRefused),
        );
        await expectNothingStored();

        await signIns.finish(
          attemptId: "try",
          returned: await agreed(todo: todo, note: " Only drafts "),
        );
        await pumpEventQueue();
        final server = await stored();
        expect(server.signIn, isA<AddedMcpBrowserSignIn>());
        expect(server.access, isA<AddedMcpChosenAgents>().having((access) => access.agentIds, "agentIds", {ana.id}));
        expect(server.purpose, "social posts");
        expect(await waiting(), isEmpty);
        expect(toldSesori().single, allOf(contains("the service “Posts” is added"), contains("Only drafts")));
        await expectLater(agreed(todo: todo), fails(AddedMcpSignInProblem.setupClosed));
      });

      for (final named in ["none", "key"]) {
        test("one that names “$named” is allowed by signing in, once the server refused it without", () async {
          final todo = await request(asked(signIn: named));
          expect(stub.requests, isEmpty);
          expect(await answer(todo: todo), const TodoSettleTryFailed(problem: AddedMcpServerProblem.keyNeeded));
          await expectNothingStored();

          await signIns.finish(
            attemptId: "try",
            returned: await agreed(todo: todo),
          );
          await pumpEventQueue();
          expect((await stored()).signIn, isA<AddedMcpBrowserSignIn>());
          expect(await waiting(), isEmpty);
        });
      }

      test("one that can't be signed in to is allowed with a key", () async {
        signInServer.metadata = {"registration_endpoint": null};
        final todo = await request(asked(signIn: "browser"));
        await expectLater(agreed(todo: todo), fails(AddedMcpSignInProblem.unavailable));
        stub.key = "Bearer $key";
        expect(await answer(todo: todo, key: key), const TodoSettleAccepted());
        expect((await stored()).signIn, isA<AddedMcpKeySignIn>());
      });

      test("one declined meanwhile stores nothing", () async {
        final todo = await request(asked(signIn: "browser"));
        final returned = await agreed(todo: todo);
        expect(await answer(todo: todo, decision: "deny"), const TodoSettleResult.accepted());
        await expectLater(
          signIns.finish(attemptId: "try", returned: returned),
          fails(AddedMcpSignInProblem.setupClosed),
        );
        await expectNothingStored();
      });

      test("one that can't be signed in to stays open, and declining it says what to ask for", () async {
        signInServer.metadata = {"registration_endpoint": null};
        final todo = await request(asked(signIn: "browser"));
        await expectLater(agreed(todo: todo), fails(AddedMcpSignInProblem.unavailable));
        expect(await waiting(), hasLength(1));
        await answer(todo: todo, decision: "deny");
        expect(toldSesori().single, contains("Sesori can't sign in to the server in the browser"));
      });

      test("a sign-in that starts after all forgets why the last one didn't", () async {
        signInServer.metadata = {"registration_endpoint": null};
        final todo = await request(asked(signIn: "browser"));
        await expectLater(agreed(todo: todo), fails(AddedMcpSignInProblem.unavailable));
        signInServer.metadata = {};
        await agreed(todo: todo);
        await answer(todo: todo, decision: "deny");
        expect(toldSesori().single, isNot(contains("can't sign in")));
      });
    });

    test("without a secret store, asks only for a server that needs no key", () async {
      storage.available = false;
      final repository = await loadTestAddedMcpServers(database: database, storage: storage);
      servers = AddedMcpServerService(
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
      addTearDown(servers.dispose);
      setup = buildTestAddedMcpSetup(agents: agents, servers: servers, inbox: inbox, notices: notices);
      tools = AddedToolGroup(
        tools: AddedToolService(agents: agents, servers: servers),
        texts: const AddedToolTextBuilder(),
        setup: setup,
        serverTexts: const AddedServerTextBuilder(),
      );
      expect(
        await refused(
          tool: tool,
          arguments: asked(signIn: "key"),
        ),
        contains("no open secret store"),
      );
      expect(await answer(todo: await request(asked())), const TodoSettleAccepted());
    });
  });
}
