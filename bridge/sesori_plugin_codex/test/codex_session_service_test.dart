import "dart:async";
import "dart:io";

import "package:codex_plugin/src/api/codex_app_server_api.dart";
import "package:codex_plugin/src/api/codex_rollout_api.dart";
import "package:codex_plugin/src/api/codex_tool_outcome_storage.dart";
import "package:codex_plugin/src/api/models/codex_tool_outcome_dto.dart";
import "package:codex_plugin/src/codex_app_server_client.dart";
import "package:codex_plugin/src/codex_config_reader.dart";
import "package:codex_plugin/src/codex_metadata_repository.dart";
import "package:codex_plugin/src/models/codex_background_terminals.dart";
import "package:codex_plugin/src/models/codex_collaboration_mode.dart";
import "package:codex_plugin/src/models/codex_replay_tool_disposition.dart";
import "package:codex_plugin/src/models/codex_unsubscribe_result.dart";
import "package:codex_plugin/src/repositories/codex_catalog_repository.dart";
import "package:codex_plugin/src/repositories/codex_message_repository.dart";
import "package:codex_plugin/src/repositories/codex_model_repository.dart";
import "package:codex_plugin/src/repositories/codex_skill_repository.dart";
import "package:codex_plugin/src/repositories/codex_sub_agent_tracker.dart";
import "package:codex_plugin/src/repositories/codex_thread_repository.dart";
import "package:codex_plugin/src/repositories/codex_tool_outcome_repository.dart";
import "package:codex_plugin/src/repositories/mappers/codex_image_attachment_mapper.dart";
import "package:codex_plugin/src/repositories/mappers/codex_rollout_tool_mapper.dart";
import "package:codex_plugin/src/repositories/mappers/codex_session_mapper.dart";
import "package:codex_plugin/src/repositories/mappers/codex_user_content_mapper.dart";
import "package:codex_plugin/src/repositories/models/codex_resumed_thread.dart";
import "package:codex_plugin/src/repositories/models/codex_session_deletion.dart";
import "package:codex_plugin/src/repositories/models/codex_session_record.dart";
import "package:codex_plugin/src/repositories/models/codex_thread_record.dart";
import "package:codex_plugin/src/runtime/codex_runtime_policy.dart";
import "package:codex_plugin/src/services/codex_account_server_service.dart";
import "package:codex_plugin/src/services/codex_idle_thread_release_service.dart";
import "package:codex_plugin/src/services/codex_session_service.dart";
import "package:sesori_plugin_interface/sesori_plugin_interface.dart";
import "package:test/test.dart";

import "support/codex_account_server_test_support.dart";
import "support/codex_plugin_test_factory.dart";
import "support/fake_sesori_mcp_access.dart";

void main() {
  group("account routing", () {
    late Directory root;
    late List<FakeCodexAccountClient> clients;
    late CodexAccountServerService accountServers;
    late _StubThreadRepository shared;
    late _StubThreadRepository account;
    late CodexSessionService service;
    late CodexSubAgentTracker subAgents;

    setUp(() {
      root = Directory.systemTemp.createTempSync("codex-session-accounts-");
      Directory("${root.path}/shared").createSync();
      clients = [];
      accountServers = fakeAccountServers(
        stateDirectory: "${root.path}/state",
        sharedHome: "${root.path}/shared",
        clients: clients,
        skillRoots: const [],
        results: const {},
      );
      shared = _StubThreadRepository();
      account = _StubThreadRepository();
      subAgents = CodexSubAgentTracker();
      service = _newService(accountServers: accountServers, subAgentTracker: subAgents);
      shared.unloadsTo = service;
      account.unloadsTo = service;
      service.attachAppServerRepositories(
        threadRepository: shared,
        accountThreadRepository: ({required accountId}) => account,
        modelRepository: _StubModelRepository(),
        skillRepository: _StubSkillRepository(),
      );
    });

    tearDown(() async {
      await accountServers.stopAll();
      root.deleteSync(recursive: true);
    });

    test("a thread started on an account lives on its server", () async {
      final thread = await service.startThread(accountId: "account-a", cwd: "/repo", model: null, fastMode: false);

      expect(account.startCount, 1);
      expect(shared.startCount, 0);
      expect(accountServers.accountOf(threadId: thread.id), "account-a");
    });

    test("a session whose account was removed runs on the computer's login", () async {
      service.useAccount(threadId: "t-1", accountId: "account-a");
      await service.releaseThread(threadId: "t-1");

      service.useAccount(threadId: "t-1", accountId: null);

      expect(accountServers.isRouted(threadId: "t-1"), isTrue);
      expect(accountServers.accountOf(threadId: "t-1"), isNull);
    });

    test("a loaded session whose account was removed resumes on the computer's login", () async {
      service.useAccount(threadId: "t-1", accountId: "account-a");
      await accountServers
          .forAccount(accountId: "account-a")
          .request(method: "thread/start", params: null, timeout: const Duration(seconds: 1));
      await service.resumeThreadIfNeeded(threadId: "t-1", force: false);

      service.useAccount(threadId: "t-1", accountId: null);
      await pumpEventQueue();
      await service.resumeThreadIfNeeded(threadId: "t-1", force: false);

      expect(accountServers.accountOf(threadId: "t-1"), isNull);
      expect(clients.single.disposed, isTrue);
      expect(shared.resumeCount, 2);
    });

    test("a sub-agent follows its root session's account", () async {
      service.useAccount(threadId: "t-root", accountId: "account-a");
      subAgents.record(
        child: const CodexThreadRecord(
          id: "t-child",
          name: null,
          directory: "/repo",
          createdAt: null,
          updatedAt: null,
          model: null,
          reasoningEffort: null,
          modelProvider: null,
          parentId: "t-root",
          agentNickname: null,
          agentPath: null,
        ),
      );

      service.useAccount(threadId: "t-child", accountId: null);

      expect(accountServers.accountOf(threadId: "t-child"), "account-a");
    });

    test("releasing an account's last thread stops its server", () async {
      await accountServers
          .forAccount(accountId: "account-a")
          .request(
            method: "thread/start",
            params: null,
            timeout: const Duration(seconds: 1),
          );
      for (final threadId in ["t-1", "t-2"]) {
        accountServers.assign(threadId: threadId, accountId: "account-a");
        await service.resumeThreadIfNeeded(threadId: threadId, force: false);
      }

      await service.releaseThread(threadId: "t-1");
      expect(clients.single.disposed, isFalse);
      await service.releaseThread(threadId: "t-2");
      expect(clients.single.disposed, isTrue);
    });
  }, skip: Platform.isWindows ? "account homes link entries" : null);

  test("detaching clears app-server loaded-thread state", () async {
    final service = _newService();
    final firstRepository = _StubThreadRepository();
    service.attachAppServerRepositories(
      accountThreadRepository: unusedAccountThreadRepository,
      threadRepository: firstRepository,
      modelRepository: _StubModelRepository(),
      skillRepository: _StubSkillRepository(),
    );
    await service.resumeThreadIfNeeded(threadId: "thread-id", force: false);

    service.detachAppServerRepositories();
    final secondRepository = _StubThreadRepository();
    service.attachAppServerRepositories(
      accountThreadRepository: unusedAccountThreadRepository,
      threadRepository: secondRepository,
      modelRepository: _StubModelRepository(),
      skillRepository: _StubSkillRepository(),
    );
    await service.resumeThreadIfNeeded(threadId: "thread-id", force: false);

    expect(firstRepository.resumeCount, 1);
    expect(secondRepository.resumeCount, 1);
  });

  test("a resume a reconnect overtook sends no thread/resume on the new connection", () async {
    final lookupGate = Completer<void>();
    final service = _newService(catalogRepository: _HeldLookupCatalogRepository(lookupGate: lookupGate.future));
    service.attachAppServerRepositories(
      accountThreadRepository: unusedAccountThreadRepository,
      threadRepository: _StubThreadRepository(),
      modelRepository: _StubModelRepository(),
      skillRepository: _StubSkillRepository(),
    );
    final stale = service.resumeThreadIfNeeded(threadId: "thread-id", force: false);

    service.detachAppServerRepositories();
    final newRepository = _StubThreadRepository();
    service.attachAppServerRepositories(
      accountThreadRepository: unusedAccountThreadRepository,
      threadRepository: newRepository,
      modelRepository: _StubModelRepository(),
      skillRepository: _StubSkillRepository(),
    );
    lookupGate.complete();

    await expectLater(stale, throwsA(isA<StateError>()));
    expect(newRepository.resumeCount, 0);
    expect(service.releasableThreadIds, isEmpty);
  });

  // Shorter than the release's unload wait: a release that registered its
  // wait after the unsubscribe would miss the stub's `thread/closed`.
  group("releaseThread", () {
    late CodexSessionService service;
    late _StubThreadRepository threadRepository;

    setUp(() async {
      service = _newService();
      threadRepository = _StubThreadRepository()..unloadsTo = service;
      service.attachAppServerRepositories(
        accountThreadRepository: unusedAccountThreadRepository,
        threadRepository: threadRepository,
        modelRepository: _StubModelRepository(),
        skillRepository: _StubSkillRepository(),
      );
      await service.resumeThreadIfNeeded(threadId: "thread-id", force: false);
    });

    test("returns only once Codex unloaded the thread, so its writer lock is free", () async {
      threadRepository.unloadsTo = null;
      var returned = false;
      final release = service.releaseThread(threadId: "thread-id").whenComplete(() => returned = true);

      await pumpEventQueue();
      expect(threadRepository.unsubscribeCount, 1);
      expect(returned, isFalse);
      // The next turn's resume, on whichever server, waits for the unload too.
      final resume = service.resumeThreadIfNeeded(threadId: "thread-id", force: false);
      await pumpEventQueue();
      expect(threadRepository.resumeCount, 1);

      service.markThreadUnloaded(threadId: "thread-id");
      expect(await release, PluginSessionRelease.released);
      await resume;
      expect(threadRepository.resumeCount, 2);
    });

    test("keeps a thread loaded when Codex refuses the unsubscribe", () async {
      threadRepository.unsubscribeResult = CodexUnsubscribeResult.refused;

      await service.releaseThread(threadId: "thread-id");

      expect(await service.resumeThreadIfNeeded(threadId: "thread-id", force: false), isNull);
      expect(threadRepository.resumeCount, 1);
      expect(service.releasableThreadIds, {"thread-id"});
    });

    test("tells which thread left each background command running", () async {
      expect(await service.allBackgroundCommands(), [
        (sessionId: "thread-id", command: "npm run dev"),
        (sessionId: "thread-id", command: null),
      ]);
    });

    test("resumes afresh and retries when the unsubscribe gets no answer", () async {
      threadRepository.unsubscribeError = TimeoutException("no reply");

      await service.releaseThread(threadId: "thread-id");

      expect(service.releasableThreadIds, {"thread-id"});
      threadRepository.unsubscribeError = null;
      await service.releaseThread(threadId: "thread-id");
      expect(threadRepository.unsubscribeCount, 2);
      expect(service.releasableThreadIds, isEmpty);
    });

    test("resumes a thread whose unsubscribe got no answer on its next turn", () async {
      threadRepository.unsubscribeError = TimeoutException("no reply");
      await service.releaseThread(threadId: "thread-id");

      await service.resumeThreadIfNeeded(threadId: "thread-id", force: false);

      expect(threadRepository.resumeCount, 2);
    });

    test("resumes afresh when the retry of an unanswered unsubscribe is refused", () async {
      threadRepository.unsubscribeError = TimeoutException("no reply");
      await service.releaseThread(threadId: "thread-id");
      threadRepository.unsubscribeError = null;
      threadRepository.unsubscribeResult = CodexUnsubscribeResult.refused;
      await service.releaseThread(threadId: "thread-id");

      await service.resumeThreadIfNeeded(threadId: "thread-id", force: false);

      expect(threadRepository.unsubscribeCount, 2);
      expect(threadRepository.resumeCount, 2);
    });

    test("a sweep during an in-flight resume sends no unsubscribe", () async {
      threadRepository.unsubscribeError = TimeoutException("no reply");
      await service.releaseThread(threadId: "thread-id");
      threadRepository.unsubscribeError = null;
      final resumeGate = Completer<void>();
      threadRepository.resumeGate = resumeGate.future;
      final resume = service.resumeThreadIfNeeded(threadId: "thread-id", force: false);
      const idleTimeout = Duration(milliseconds: 20);
      final idleThreads = CodexIdleThreadReleaseService(idleTimeout: idleTimeout, sessionService: service)
        ..start(holdsWork: ({required threadId}) => false);
      addTearDown(idleThreads.stop);

      await Future<void>.delayed(idleTimeout * 4);
      resumeGate.complete();
      await resume;

      expect(threadRepository.unsubscribeCount, 1);
    });

    test("concurrent sends share one resume, and a release between them sends no unsubscribe", () async {
      threadRepository.unsubscribeError = TimeoutException("no reply");
      await service.releaseThread(threadId: "thread-id");
      threadRepository.unsubscribeError = null;
      final resumeGate = Completer<void>();
      threadRepository.resumeGate = resumeGate.future;

      final first = service.resumeThreadIfNeeded(threadId: "thread-id", force: false);
      final second = service.resumeThreadIfNeeded(threadId: "thread-id", force: false);
      await service.releaseThread(threadId: "thread-id");
      resumeGate.complete();

      expect(await first, isNotNull);
      expect(await second, isNull);
      expect(threadRepository.resumeCount, 2);
      expect(threadRepository.unsubscribeCount, 1);
    });

    test("a resume with no answer leaves the thread releasable and resumes it again next turn", () async {
      await service.releaseThread(threadId: "thread-id");
      threadRepository.resumeError = TimeoutException("no reply");

      await expectLater(
        service.resumeThreadIfNeeded(threadId: "thread-id", force: false),
        throwsA(isA<TimeoutException>()),
      );

      expect(service.releasableThreadIds, {"thread-id"});
      threadRepository.resumeError = null;
      await service.resumeThreadIfNeeded(threadId: "thread-id", force: false);
      expect(threadRepository.resumeCount, 3);
    });

    test("a forced resume with no answer on a loaded thread makes the next turn resume it", () async {
      threadRepository.resumeError = TimeoutException("no reply");
      await expectLater(
        service.resumeThreadIfNeeded(threadId: "thread-id", force: true),
        throwsA(isA<TimeoutException>()),
      );
      threadRepository.resumeError = null;

      expect(await service.resumeThreadIfNeeded(threadId: "thread-id", force: false), isNotNull);
      expect(threadRepository.resumeCount, 3);
    });

    test("a turn on a loaded thread waits for a forced resume in flight", () async {
      final resumeGate = Completer<void>();
      threadRepository.resumeGate = resumeGate.future;
      final forced = service.resumeThreadIfNeeded(threadId: "thread-id", force: true);
      var ordinaryDone = false;
      final ordinary = service
          .resumeThreadIfNeeded(threadId: "thread-id", force: false)
          .whenComplete(() => ordinaryDone = true);

      await Future<void>.delayed(Duration.zero);
      expect(ordinaryDone, isFalse);
      resumeGate.complete();
      await forced;
      expect(await ordinary, isNull);
      expect(threadRepository.resumeCount, 2);
    });
  }, timeout: const Timeout(Duration(seconds: 2)));

  group("askSideQuestion", () {
    late CodexSessionService service;
    late _StubThreadRepository threadRepository;

    setUp(() {
      service = _newService();
      threadRepository = _StubThreadRepository();
      service.attachAppServerRepositories(
        accountThreadRepository: unusedAccountThreadRepository,
        threadRepository: threadRepository,
        modelRepository: _StubModelRepository(),
        skillRepository: _StubSkillRepository(),
      );
    });

    test("samples the running turn without listing turns", () async {
      final answer = await service.askSideQuestion(
        threadId: "thread-id",
        activeTurnId: "turn-running",
        question: "Why?",
        history: const [PluginSideExchange(question: "Before?", answer: "Earlier.")],
      );

      expect(answer, isA<PluginSideAnswered>());
      expect(threadRepository.latestTurnReads, 0);
      final sample = threadRepository.samples.single;
      expect(sample.threadId, "thread-id");
      expect(sample.expectedTurnId, "turn-running");
      expect(sample.prompt, contains("Question: Before?\nAnswer: Earlier."));
      expect(sample.prompt, contains("Side question: Why?"));
    });

    test("an idle thread is sampled after its latest turn", () async {
      await service.askSideQuestion(threadId: "thread-id", activeTurnId: null, question: "Why?", history: const []);

      expect(threadRepository.latestTurnReads, 1);
      expect(threadRepository.samples.single.expectedTurnId, "turn-latest");
    });

    test("a thread with no turn refuses without sampling", () async {
      threadRepository.latestTurn = null;

      final answer = await service.askSideQuestion(
        threadId: "thread-id",
        activeTurnId: null,
        question: "Why?",
        history: const [],
      );

      expect(answer, isA<PluginSideRefused>().having((r) => r.reason, "reason", PluginSideRefusal.noTurnYet));
      expect(threadRepository.samples, isEmpty);
    });

    test("a question too long for Codex refuses without sampling", () async {
      final answer = await service.askSideQuestion(
        threadId: "thread-id",
        activeTurnId: "turn-running",
        question: "x" * 4000,
        history: const [],
      );

      expect(answer, isA<PluginSideRefused>().having((r) => r.reason, "reason", PluginSideRefusal.tooLong));
      expect(threadRepository.samples, isEmpty);
    });

    test("a Codex without the prompt cap gets the whole side chat", () async {
      threadRepository.samplePromptCap = null;
      final history = [
        for (var i = 0; i < 6; i++) PluginSideExchange(question: "Old $i?", answer: "${"x" * 900} end $i."),
      ];

      final answer = await service.askSideQuestion(
        threadId: "thread-id",
        activeTurnId: "turn-running",
        question: "x" * 4000,
        history: history,
      );

      expect(answer, isA<PluginSideAnswered>());
      final prompt = threadRepository.samples.single.prompt;
      for (var i = 0; i < 6; i++) {
        expect(prompt, contains("Question: Old $i?"));
        expect(prompt, contains("end $i."));
      }
      expect(prompt, contains("Side question: ${"x" * 4000}"));
    });
  });

  test("getCommands always includes compact without duplicating an advertised command", () async {
    final service = _newService();
    final threadRepository = _StubThreadRepository();
    final skillRepository = _StubSkillRepository(
      commands: const [
        PluginCommand(
          name: "review",
          provider: null,
          source: PluginCommandSource.skill,
        ),
      ],
    );
    service.attachAppServerRepositories(
      accountThreadRepository: unusedAccountThreadRepository,
      threadRepository: threadRepository,
      modelRepository: _StubModelRepository(),
      skillRepository: skillRepository,
    );

    final commands = await service.getCommands(projectId: "/repo");
    expect(commands.map((command) => command.name), ["review", "compact"]);

    skillRepository.commands = const [
      PluginCommand(
        name: "compact",
        provider: null,
        source: PluginCommandSource.skill,
      ),
    ];
    final deduplicated = await service.getCommands(projectId: "/repo");
    expect(deduplicated.where((command) => command.name == "compact"), hasLength(1));
  });

  test("getCommands still exposes compact when skill discovery fails", () async {
    final service = _newService();
    service.attachAppServerRepositories(
      accountThreadRepository: unusedAccountThreadRepository,
      threadRepository: _StubThreadRepository(),
      modelRepository: _StubModelRepository(),
      skillRepository: _StubSkillRepository(error: StateError("skills unavailable")),
    );

    final commands = await service.getCommands(projectId: "/repo");

    expect(commands.map((command) => command.name), ["compact"]);
  });

  test("sendCommand invokes skills with dollar syntax and uses native compaction", () async {
    final service = _newService();
    final threadRepository = _StubThreadRepository();
    service.attachAppServerRepositories(
      accountThreadRepository: unusedAccountThreadRepository,
      threadRepository: threadRepository,
      modelRepository: _StubModelRepository(),
      skillRepository: _StubSkillRepository(skillPaths: const {"review": "/skills/review/SKILL.md"}),
    );

    final dispatched = await service.sendCommand(
      threadId: "thread-id",
      cwd: "/repo",
      command: "review",
      arguments: "staged changes",
      clientUserMessageId: "prm_1",
      model: "gpt-5.6",
      effort: "high",
      collaborationMode: CodexCollaborationMode.plan,
      fastMode: true,
    );

    final input = threadRepository.lastParts.single as PluginPromptPartText;
    expect(input.text, r"$review staged changes");
    expect(threadRepository.lastModel, "gpt-5.6");
    expect(threadRepository.lastEffort, "high");
    expect(threadRepository.lastClientUserMessageId, "prm_1");
    expect(threadRepository.lastFastMode, isTrue);
    expect(threadRepository.lastSkill, (name: "review", path: "/skills/review/SKILL.md"));
    expect(dispatched.turnId, "turn");

    final compacted = await service.sendCommand(
      threadId: "thread-id",
      cwd: "/repo",
      command: "compact",
      arguments: "",
      clientUserMessageId: "prm_2",
      model: null,
      effort: null,
      collaborationMode: null,
      fastMode: false,
    );
    expect(threadRepository.compactCount, 1);
    expect(compacted.turnId, isNull);
  });

  test("sendCommand names the skill it invokes so its bubble can show the picked command", () async {
    final service = _newService();
    final threadRepository = _StubThreadRepository();
    final skillRepository = _StubSkillRepository(
      skillPaths: const {"fixture-greeter": "/repo/.agents/skills/fixture-greeter/SKILL.md"},
    );
    service.attachAppServerRepositories(
      accountThreadRepository: unusedAccountThreadRepository,
      threadRepository: threadRepository,
      modelRepository: _StubModelRepository(),
      skillRepository: skillRepository,
    );

    await service.sendCommand(
      threadId: "thread-id",
      cwd: "/repo",
      command: "fixture-greeter",
      arguments: "hello",
      clientUserMessageId: "prm_1",
      model: null,
      effort: null,
      collaborationMode: null,
      fastMode: false,
    );

    final input = threadRepository.lastParts.single as PluginPromptPartText;
    expect(input.text, r"$fixture-greeter hello");
    expect(threadRepository.lastSkill, (
      name: "fixture-greeter",
      path: "/repo/.agents/skills/fixture-greeter/SKILL.md",
    ));
    expect(skillRepository.lastCwd, "/repo");
  });

  group("a command Codex no longer lists", () {
    late _StubThreadRepository threadRepository;
    late CodexSessionService service;

    void attach({required _StubSkillRepository skillRepository}) {
      service = _newService();
      threadRepository = _StubThreadRepository();
      service.attachAppServerRepositories(
        accountThreadRepository: unusedAccountThreadRepository,
        threadRepository: threadRepository,
        modelRepository: _StubModelRepository(),
        skillRepository: skillRepository,
      );
    }

    Future<void> send({required String command}) => service.sendCommand(
      threadId: "thread-id",
      cwd: "/repo/worktree",
      command: command,
      arguments: "hello",
      clientUserMessageId: "prm_1",
      model: null,
      effort: null,
      collaborationMode: null,
      fastMode: false,
    );

    PluginCommand listed({required String name}) =>
        PluginCommand(name: name, description: null, provider: null, source: PluginCommandSource.skill);

    test("is refused as stale before the turn starts", () async {
      attach(
        skillRepository: _StubSkillRepository(commands: [listed(name: "gone")]),
      );
      await service.getCommands(projectId: "/repo");

      await expectLater(send(command: "gone"), throwsA(isA<PluginStaleOptionsException>()));

      expect(threadRepository.lastParts, isEmpty);
    });

    // Only the project folder may have it, and the worktree's list lacks it.
    test("runs after a restart, before any list was read", () async {
      attach(skillRepository: _StubSkillRepository());

      await send(command: "review");

      expect((threadRepository.lastParts.single as PluginPromptPartText).text, r"$review hello");
    });

    test("runs while only another folder's list was read", () async {
      attach(
        skillRepository: _StubSkillRepository(commands: [listed(name: "other")]),
      );
      await service.getCommands(projectId: "/other");

      await send(command: "review");

      expect((threadRepository.lastParts.single as PluginPromptPartText).text, r"$review hello");
    });

    test("still runs when the project folder the client listed has it", () async {
      final skillRepository = _StubSkillRepository(
        commands: [listed(name: "review")],
        skillPaths: const {"review": "/skills/review/SKILL.md"},
        onlyCwd: "/repo",
      );
      attach(skillRepository: skillRepository);
      await service.getCommands(projectId: "/repo");

      await send(command: "review");

      expect((threadRepository.lastParts.single as PluginPromptPartText).text, r"$review hello");
    });
  });

  test("sendCommand still invokes a skill by text when the skill lookup fails", () async {
    final service = _newService();
    final threadRepository = _StubThreadRepository();
    service.attachAppServerRepositories(
      accountThreadRepository: unusedAccountThreadRepository,
      threadRepository: threadRepository,
      modelRepository: _StubModelRepository(),
      skillRepository: _StubSkillRepository(error: StateError("skills unavailable")),
    );

    final dispatched = await service.sendCommand(
      threadId: "thread-id",
      cwd: "/repo",
      command: "fixture-greeter",
      arguments: "hello",
      clientUserMessageId: "prm_1",
      model: null,
      effort: null,
      collaborationMode: null,
      fastMode: false,
    );

    final input = threadRepository.lastParts.single as PluginPromptPartText;
    expect(input.text, r"$fixture-greeter hello");
    expect(threadRepository.lastSkill, isNull);
    expect(dispatched.turnId, "turn");
  });

  test("a mode turn without a model uses the rollout's model on a cold catalog", () async {
    const threadId = "019a0000-1111-2222-3333-aaaaaaaaaaaa";
    final codexHome = Directory.systemTemp.createTempSync("codex-turn-model-");
    addTearDown(() => codexHome.deleteSync(recursive: true));
    File("${codexHome.path}/sessions/2026/08/01/rollout-2026-08-01T00-00-00-$threadId.jsonl")
      ..createSync(recursive: true)
      ..writeAsStringSync(
        '{"type":"session_meta","payload":{"id":"$threadId","cwd":"/repo"}}\n'
        '{"type":"turn_context","payload":{"model":"rollout-model"}}\n',
      );
    final service = _newService(
      catalogRepository: CodexCatalogRepository(
        rolloutApi: CodexRolloutApi(environment: {"CODEX_HOME": codexHome.path}),
      ),
      metadataRepository: _StubMetadataRepository(
        defaults: const CodexConfigDefaults(model: "configured-model", modelProvider: "openai"),
      ),
    );
    final threadRepository = _StubThreadRepository();
    service.attachAppServerRepositories(
      accountThreadRepository: unusedAccountThreadRepository,
      threadRepository: threadRepository,
      modelRepository: _StubModelRepository(),
      skillRepository: _StubSkillRepository(skillPaths: const {"review": "/skills/review/SKILL.md"}),
    );

    await service.sendCommand(
      threadId: threadId,
      cwd: "/repo",
      command: "review",
      arguments: "",
      clientUserMessageId: null,
      model: null,
      effort: null,
      collaborationMode: CodexCollaborationMode.plan,
      fastMode: false,
    );

    expect(threadRepository.lastModel, "rollout-model");
  });

  test("getSessionOptions uses one model catalog read for coherent agents and providers", () async {
    final service = _newService(
      metadataRepository: _StubMetadataRepository(
        defaults: const CodexConfigDefaults(
          model: "gpt-project",
          modelProvider: "azure",
        ),
      ),
    );
    final modelRepository = _StubModelRepository(
      catalog: (
        defaultModelID: "gpt-default",
        models: const [
          PluginModel(
            fastMode: null,
            id: "gpt-default",
            name: "Default model",
            variants: [],
            family: null,
            isAvailable: true,
            releaseDate: null,
          ),
          PluginModel(
            fastMode: null,
            id: "gpt-project",
            name: "Project model",
            variants: ["medium", "high"],
            family: null,
            isAvailable: true,
            releaseDate: null,
          ),
        ],
      ),
    );
    service.attachAppServerRepositories(
      accountThreadRepository: unusedAccountThreadRepository,
      threadRepository: _StubThreadRepository(),
      modelRepository: modelRepository,
      skillRepository: _StubSkillRepository(
        commands: const [
          PluginCommand(
            name: "review",
            provider: null,
            source: PluginCommandSource.skill,
          ),
        ],
      ),
    );

    final result = await service.getSessionOptions(projectId: "/repo");

    expect(modelRepository.listCount, 1);
    expect(result, isA<PluginSessionOptionsDiscoveryObserved>());
    final options = (result as PluginSessionOptionsDiscoveryObserved).options;
    expect(options.completeness, PluginSessionOptionsCompleteness.complete);
    expect(options.agents.map((agent) => agent.name), ["Agent"]);
    expect(
      options.agents.map((agent) => agent.model?.modelID),
      everyElement("gpt-project"),
    );
    final provider = options.providers.providers.single;
    expect(provider.id, "azure");
    expect(provider.name, "Azure OpenAI");
    expect(provider.defaultModelID, "gpt-project");
    expect(provider.models.map((model) => model.id), [
      "gpt-default",
      "gpt-project",
    ]);
    expect(options.commands.map((command) => command.name), [
      "review",
      "compact",
    ]);
  });

  test("model discovery failure retains the configured model fallback", () async {
    final service = _newService(
      metadataRepository: _StubMetadataRepository(
        defaults: const CodexConfigDefaults(
          model: "configured-model",
          modelProvider: "openai",
        ),
      ),
    );
    service.attachAppServerRepositories(
      accountThreadRepository: unusedAccountThreadRepository,
      threadRepository: _StubThreadRepository(),
      modelRepository: _StubModelRepository(
        error: StateError("models unavailable"),
      ),
      skillRepository: _StubSkillRepository(),
    );

    final providers = await service.getProviders(projectId: "/repo");

    final provider = providers.providers.single;
    expect(provider.defaultModelID, "configured-model");
    expect(provider.models.single.id, "configured-model");
    expect(provider.models.single.name, "configured-model");
  });

  test("aggregate marks model fallback partial and still lists models exactly once", () async {
    final service = _newService(
      metadataRepository: _StubMetadataRepository(
        defaults: const CodexConfigDefaults(
          model: "configured-model",
          modelProvider: "openai",
        ),
      ),
    );
    final modelRepository = _StubModelRepository(error: StateError("models unavailable"));
    service.attachAppServerRepositories(
      accountThreadRepository: unusedAccountThreadRepository,
      threadRepository: _StubThreadRepository(),
      modelRepository: modelRepository,
      skillRepository: _StubSkillRepository(),
    );

    final result = await service.getSessionOptions(projectId: "/repo");

    expect(modelRepository.listCount, 1);
    final options = (result as PluginSessionOptionsDiscoveryObserved).options;
    expect(options.completeness, PluginSessionOptionsCompleteness.partial);
    expect(options.providers.providers.single.defaultModelID, "configured-model");
    expect(options.commands.single.name, "compact");
  });

  test("aggregate marks the deliberate skill fallback partial", () async {
    final service = _newService();
    service.attachAppServerRepositories(
      accountThreadRepository: unusedAccountThreadRepository,
      threadRepository: _StubThreadRepository(),
      modelRepository: _StubModelRepository(),
      skillRepository: _StubSkillRepository(error: StateError("skills unavailable")),
    );

    final result = await service.getSessionOptions(projectId: "/repo");

    final options = (result as PluginSessionOptionsDiscoveryObserved).options;
    expect(options.completeness, PluginSessionOptionsCompleteness.partial);
    expect(options.commands.single.name, "compact");
  });

  test("deleting a session removes persisted structured tool errors", () async {
    final outcomes = createMemoryCodexToolOutcomeRepository();
    await outcomes.recordError(sessionId: "session-1", callId: "call-1");
    final service = _newService(toolOutcomeRepository: outcomes);

    await service.deleteSessionSubtree(sessionIds: const ["session-1"]);

    expect(await outcomes.readStatuses(sessionId: "session-1"), isEmpty);
  });

  test("keeps structured tool errors when session deletion fails", () async {
    final outcomes = createMemoryCodexToolOutcomeRepository();
    await outcomes.recordError(sessionId: "session-1", callId: "call-1");
    final service = _newService(
      catalogRepository: _DeleteFailingCatalogRepository(),
      toolOutcomeRepository: outcomes,
    );

    await service.deleteSessionSubtree(sessionIds: const ["session-1"]);

    expect(
      await outcomes.readStatuses(sessionId: "session-1"),
      {"call-1": PluginToolStatus.error},
    );
  });

  test("reads history without overlays when outcome storage fails", () async {
    final messageRepository = _RecordingMessageRepository();
    final service = _newService(
      catalogRepository: _FixedPathCatalogRepository(),
      messageRepository: messageRepository,
      toolOutcomeRepository: CodexToolOutcomeRepository(
        storage: _ReadFailingToolOutcomeStorage(),
      ),
    );

    expect(
      service.getSessionMessages(
        sessionId: "session-1",
        read: await service.prepareSessionMessageRead(sessionId: "session-1") ?? fail("message read was not prepared"),
        sessionStatus: const PluginSessionStatus.idle(),
      ),
      isEmpty,
    );
    expect(messageRepository.statuses, isEmpty);
    expect(
      messageRepository.replayToolDisposition,
      CodexReplayToolDisposition.terminalize,
    );
  });

  test("preserves unfinished replay tools for active session states", () async {
    final messageRepository = _RecordingMessageRepository();
    final service = _newService(
      catalogRepository: _FixedPathCatalogRepository(),
      messageRepository: messageRepository,
    );
    final read =
        await service.prepareSessionMessageRead(
          sessionId: "session-1",
        ) ??
        fail("message read was not prepared");

    for (final status in const [
      PluginSessionStatus.busy(),
      PluginSessionStatus.retry(attempt: 1, message: "retrying", next: 2),
    ]) {
      service.getSessionMessages(
        sessionId: "session-1",
        read: read,
        sessionStatus: status,
      );
      expect(
        messageRepository.replayToolDisposition,
        CodexReplayToolDisposition.preserveRunning,
      );
    }
  });

  test("scoped descendant ids include nested children and exclude named-child siblings", () {
    final tracker = CodexSubAgentTracker();
    final service = _newService(subAgentTracker: tracker);
    CodexThreadRecord child({required String id, required String parentId}) => CodexThreadRecord(
      id: id,
      name: null,
      directory: "/repo",
      createdAt: null,
      updatedAt: null,
      model: null,
      reasoningEffort: null,
      modelProvider: null,
      parentId: parentId,
      agentNickname: null,
      agentPath: null,
    );
    tracker
      ..record(
        child: child(id: "child", parentId: "root"),
      )
      ..record(
        child: child(id: "sibling", parentId: "root"),
      )
      ..record(
        child: child(id: "grandchild", parentId: "child"),
      );

    expect(
      service.scopedDescendantSessionIds(sessionId: "root"),
      {"child", "sibling", "grandchild"},
    );
    expect(
      service.scopedDescendantSessionIds(sessionId: "child"),
      {"grandchild"},
    );
    expect(service.scopedDescendantSessionIds(sessionId: "sibling"), isEmpty);
  });

  test("prepares the transcript before replay activity is supplied", () async {
    final messageRepository = _RecordingMessageRepository();
    final outcomes = _DelayedToolOutcomeRepository();
    final service = _newService(
      catalogRepository: _FixedPathCatalogRepository(),
      messageRepository: messageRepository,
      toolOutcomeRepository: outcomes,
    );
    var sessionStatus = const PluginSessionStatus.idle();

    final readFuture = service.prepareSessionMessageRead(
      sessionId: "session-1",
    );
    await outcomes.readStarted.future;
    outcomes.allowRead.complete();
    final read = await readFuture ?? fail("message read was not prepared");
    expect(messageRepository.prepareCount, 1);
    sessionStatus = const PluginSessionStatus.busy();
    service.getSessionMessages(
      sessionId: "session-1",
      read: read,
      sessionStatus: sessionStatus,
    );

    expect(
      messageRepository.replayToolDisposition,
      CodexReplayToolDisposition.preserveRunning,
    );
  });
}

CodexSessionService _newService({
  CodexCatalogRepository? catalogRepository,
  CodexMessageRepository? messageRepository,
  CodexMetadataRepository? metadataRepository,
  CodexToolOutcomeRepository? toolOutcomeRepository,
  CodexSubAgentTracker? subAgentTracker,
  CodexAccountServerService? accountServers,
}) {
  final rolloutApi = CodexRolloutApi(environment: const {});
  return CodexSessionService(
    accountServers: accountServers ?? unusedAccountServers(),
    catalogRepository: catalogRepository ?? CodexCatalogRepository(rolloutApi: rolloutApi),
    messageRepository:
        messageRepository ??
        CodexMessageRepository(
          rolloutApi: rolloutApi,
          rolloutToolMapper: const CodexRolloutToolMapper(
            imageAttachmentMapper: CodexImageAttachmentMapper(),
          ),
          userContentMapper: const CodexUserContentMapper(),
        ),
    metadataRepository:
        metadataRepository ??
        CodexMetadataRepository(
          configReader: CodexConfigReader(environment: const {}),
        ),
    toolOutcomeRepository: toolOutcomeRepository ?? createMemoryCodexToolOutcomeRepository(),
    subAgentTracker: subAgentTracker ?? CodexSubAgentTracker(),
    sessionMapper: const CodexSessionMapper(),
    sesoriMcp: FakeSesoriMcpAccess(enabled: false),
    launchDirectory: "/repo",
  );
}

class _DeleteFailingCatalogRepository() extends CodexCatalogRepository {
  this : super(rolloutApi: CodexRolloutApi(environment: const {}));

  @override
  Future<CodexSessionDeletion> deleteSession({required String sessionId}) async => CodexSessionDeletion.failed;
}

class _DelayedToolOutcomeRepository() extends CodexToolOutcomeRepository {
  this
    : super(
        storage: _ReadFailingToolOutcomeStorage(),
      );

  final readStarted = Completer<void>();
  final allowRead = Completer<void>();

  @override
  Future<Map<String, PluginToolStatus>> readStatuses({required String sessionId}) async {
    readStarted.complete();
    await allowRead.future;
    return const {};
  }
}

class _HeldLookupCatalogRepository({required final Future<void> lookupGate}) extends CodexCatalogRepository {
  this : super(rolloutApi: CodexRolloutApi(environment: const {}));

  @override
  Future<CodexSessionRecord?> findSessionById({required String sessionId}) async {
    await lookupGate;
    return null;
  }
}

class _FixedPathCatalogRepository() extends CodexCatalogRepository {
  this : super(rolloutApi: CodexRolloutApi(environment: const {}));

  @override
  Future<String?> findRolloutPath({required String sessionId}) async => "/rollout.jsonl";
}

class _RecordingMessageRepository() extends CodexMessageRepository {
  this
    : super(
        rolloutApi: CodexRolloutApi(environment: const {}),
        rolloutToolMapper: const CodexRolloutToolMapper(
          imageAttachmentMapper: CodexImageAttachmentMapper(),
        ),
        userContentMapper: const CodexUserContentMapper(),
      );

  Map<String, PluginToolStatus>? statuses;
  CodexReplayToolDisposition? replayToolDisposition;
  int prepareCount = 0;

  @override
  Future<CodexPreparedMessageRead> prepareMessageRead({
    required String rolloutPath,
    required String sessionId,
  }) async {
    prepareCount += 1;
    return CodexPreparedMessageRead(lines: const []);
  }

  @override
  List<PluginMessageWithParts> projectMessages({
    required CodexPreparedMessageRead read,
    required String sessionId,
    required List<CodexThreadRecord> children,
    required CodexReplayToolDisposition replayToolDisposition,
    required Map<String, PluginToolStatus> structuredToolStatusByCallId,
    required Map<String, CodexSubAgentReplayData> childReplayDataById,
    required CodexConfigDefaults config,
  }) {
    statuses = structuredToolStatusByCallId;
    this.replayToolDisposition = replayToolDisposition;
    return const [];
  }
}

class _ReadFailingToolOutcomeStorage() implements CodexToolOutcomeStorage {
  @override
  Future<List<CodexStoredToolErrorDto>> readErrors() {
    throw const FileSystemException("denied");
  }

  @override
  Future<void> updateErrors({
    required List<CodexStoredToolErrorDto> Function(
      List<CodexStoredToolErrorDto> current,
    )
    transform,
  }) async {}
}

class _StubMetadataRepository({required final CodexConfigDefaults defaults}) extends CodexMetadataRepository {
  this : super(configReader: CodexConfigReader(environment: const {}));

  @override
  CodexConfigDefaults readConfigDefaults() => defaults;
}

class _StubModelRepository({
  final CodexModelCatalog catalog = const (
    defaultModelID: null,
    models: <PluginModel>[],
  ),
  final Object? error,
}) extends CodexModelRepository {
  this
    : super(
        appServerApi: CodexAppServerApi(
          client: CodexAppServerClient(
            serverUrl: "ws://127.0.0.1:0",
            channelFactory: codexChannelFactory(connectionKey: "test-key"),
            onDisconnected: null,
          ),
        ),
      );

  int listCount = 0;

  @override
  Future<CodexModelCatalog> listModels() async {
    listCount += 1;
    final failure = error;
    if (failure != null) throw failure;
    return catalog;
  }
}

class _StubSkillRepository({
  var List<PluginCommand> commands = const [],
  final Object? error,
  final Map<String, String> skillPaths = const {},
  final String? onlyCwd,
}) extends CodexSkillRepository {
  this
    : super(
        appServerApi: CodexAppServerApi(
          client: CodexAppServerClient(
            serverUrl: "ws://127.0.0.1:0",
            channelFactory: codexChannelFactory(connectionKey: "test-key"),
            onDisconnected: null,
          ),
        ),
      );

  @override
  Future<List<PluginCommand>> listCommands({required String cwd}) async {
    final failure = error;
    if (failure != null) throw failure;
    return commands;
  }

  String? lastCwd;

  @override
  Future<String?> findSkillPath({required String cwd, required String name}) async {
    lastCwd = cwd;
    final failure = error;
    if (failure != null) throw failure;
    if (onlyCwd != null && cwd != onlyCwd) return null;
    return skillPaths[name];
  }
}

class _StubThreadRepository() extends CodexThreadRepository {
  this
    : super(
        appServerApi: CodexAppServerApi(
          client: CodexAppServerClient(
            serverUrl: "ws://127.0.0.1:0",
            channelFactory: codexChannelFactory(connectionKey: "test-key"),
            onDisconnected: null,
          ),
        ),
        codexVersion: null,
      );

  int resumeCount = 0;
  int startCount = 0;
  int compactCount = 0;
  int unsubscribeCount = 0;
  CodexUnsubscribeResult unsubscribeResult = CodexUnsubscribeResult.unsubscribed;
  Object? unsubscribeError;

  /// Gets `thread/closed` for a thread this connection unsubscribed from, as
  /// Codex sends it once the idle thread unloads. Null leaves it unsent.
  CodexSessionService? unloadsTo;
  Future<void>? resumeGate;
  Object? resumeError;
  List<PluginPromptPart> lastParts = const [];
  String? lastModel;
  String? lastEffort;
  String? lastClientUserMessageId;
  bool? lastFastMode;
  ({String name, String path})? lastSkill;

  @override
  Future<String?> readDeveloperInstructions({required String? cwd}) async => null;

  @override
  Future<CodexUnsubscribeResult> unsubscribeThread({required String threadId}) async {
    unsubscribeCount += 1;
    final error = unsubscribeError;
    if (error != null) throw error;
    if (unsubscribeResult == CodexUnsubscribeResult.unsubscribed) unloadsTo?.markThreadUnloaded(threadId: threadId);
    return unsubscribeResult;
  }

  @override
  Future<CodexBackgroundTerminals> backgroundTerminals({required String threadId}) async =>
      CodexBackgroundTerminals.none;

  @override
  Future<List<String?>?> backgroundCommands({required String threadId}) async => ["npm run dev", null];

  @override
  Future<CodexResumedThread> resumeThread({
    required String threadId,
    required String developerInstructions,
    required SesoriMcpLaunch? sesoriMcp,
  }) async {
    resumeCount += 1;
    await resumeGate;
    final error = resumeError;
    if (error != null) throw error;
    return CodexResumedThread(
      thread: CodexThreadRecord(
        id: threadId,
        name: null,
        directory: "/repo",
        createdAt: null,
        updatedAt: null,
        model: null,
        reasoningEffort: null,
        modelProvider: null,
        parentId: null,
        agentNickname: null,
        agentPath: null,
      ),
      runningTurnId: null,
    );
  }

  @override
  Future<CodexThreadRecord> startThread({
    required String cwd,
    required String? model,
    required bool fastMode,
    required String developerInstructions,
    required SesoriMcpLaunch? sesoriMcp,
  }) async {
    startCount += 1;
    return const CodexThreadRecord(
      id: "t-new",
      name: null,
      directory: "/repo",
      createdAt: null,
      updatedAt: null,
      model: null,
      reasoningEffort: null,
      modelProvider: null,
      parentId: null,
      agentNickname: null,
      agentPath: null,
    );
  }

  @override
  Future<String?> startTurn({
    required String threadId,
    required List<PluginPromptPart> parts,
    required ({String name, String path})? skill,
    required String? clientUserMessageId,
    required String? model,
    required String? effort,
    required CodexCollaborationMode? collaborationMode,
    required bool? fastMode,
  }) async {
    lastParts = parts;
    lastSkill = skill;
    lastModel = model;
    lastEffort = effort;
    lastClientUserMessageId = clientUserMessageId;
    lastFastMode = fastMode;
    return "turn";
  }

  @override
  Future<void> compactThread({required String threadId}) async {
    compactCount += 1;
  }

  int? samplePromptCap = CodexThreadRepository.cappedSamplePromptBytes;

  @override
  int? get samplePromptMaxBytes => samplePromptCap;

  String? latestTurn = "turn-latest";
  int latestTurnReads = 0;
  final samples = <({String threadId, String expectedTurnId, String prompt})>[];

  @override
  Future<String?> latestTurnId({required String threadId}) async {
    latestTurnReads += 1;
    return latestTurn;
  }

  @override
  Future<PluginSideAnswer> sampleThread({
    required String threadId,
    required String expectedTurnId,
    required String prompt,
  }) async {
    samples.add((threadId: threadId, expectedTurnId: expectedTurnId, prompt: prompt));
    return const PluginSideAnswered(text: "Answer.", notice: null);
  }
}
