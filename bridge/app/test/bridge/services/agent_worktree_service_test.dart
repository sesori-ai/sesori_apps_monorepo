import "dart:async";
import "dart:convert";
import "dart:io";

import "package:clock/clock.dart";
import "package:path/path.dart" as p;
import "package:sesori_bridge/src/api/database/daos/sesori_agent_worktree_dao.dart";
import "package:sesori_bridge/src/api/database/daos/sesori_tool_record_dao.dart";
import "package:sesori_bridge/src/api/database/daos/session_interruption_dao.dart";
import "package:sesori_bridge/src/api/database/database.dart";
import "package:sesori_bridge/src/api/git_cli_api.dart";
import "package:sesori_bridge/src/foundation/process_runner.dart";
import "package:sesori_bridge/src/repositories/agent_worktree_repository.dart";
import "package:sesori_bridge/src/repositories/models/agent_worktree.dart";
import "package:sesori_bridge/src/repositories/models/sesori_agent.dart";
import "package:sesori_bridge/src/repositories/models/stored_session.dart";
import "package:sesori_bridge/src/repositories/models/work_item.dart";
import "package:sesori_bridge/src/repositories/project_catalog_identity_calculator.dart";
import "package:sesori_bridge/src/repositories/sesori_agent_repository.dart";
import "package:sesori_bridge/src/repositories/session_interruption_repository.dart";
import "package:sesori_bridge/src/repositories/session_repository.dart";
import "package:sesori_bridge/src/repositories/work_list_repository.dart";
import "package:sesori_bridge/src/routing/agent_worktree_handlers.dart";
import "package:sesori_bridge/src/routing/request_handler.dart";
import "package:sesori_bridge/src/services/agent_worktree_cleanup_calculator.dart";
import "package:sesori_bridge/src/services/agent_worktree_cleanup_service.dart";
import "package:sesori_bridge/src/services/agent_worktree_service.dart";
import "package:sesori_bridge/src/services/project_mutation_service.dart";
import "package:sesori_bridge_foundation/sesori_bridge_foundation.dart" show CommandExecutor, CommandResult;
import "package:sesori_plugin_interface/sesori_plugin_interface.dart" show NativeProjectsPluginApi;
import "package:sesori_shared/sesori_shared.dart";
import "package:sesori_tool_interface/sesori_tool_interface.dart";
import "package:sesori_tool_pr_monitor/sesori_tool_pr_monitor.dart" show GhCliApi;
import "package:test/test.dart";

import "../../helpers/fake_command_executor.dart";
import "../../helpers/fake_network_reachability.dart";
import "../../helpers/sesori_roster_test_support.dart";
import "../../helpers/test_database.dart";
import "../routing/routing_test_helpers.dart";

void main() {
  late Directory temp;
  late String repo;
  late String root;
  late AppDatabase db;
  late SesoriAgentRepository agents;
  late WorkListRepository work;
  late Map<String, CommandResult> ghResults;
  late _HeldCommandExecutor gh;
  late FakeCommandExecutor ghCommands;
  late Map<String, String> sessionProjects;
  late AgentWorktreeRepository agentWorktrees;
  late AgentWorktreeService service;
  late SesoriAgent orchestrator;
  late SesoriAgent builder;

  Future<String> git(List<String> arguments, {required String directory}) async {
    final result = await Process.run("git", arguments, workingDirectory: directory);
    if (result.exitCode != 0) fail("git ${arguments.join(" ")}: ${result.stderr}");
    return (result.stdout as String).trim();
  }

  Future<SesoriAgent> member({
    required String profileId,
    required SesoriAgentRole role,
    required String name,
    required String projectId,
  }) async {
    final sessionId = "session-$name";
    sessionProjects[sessionId] = projectId;
    await insertTestSession(
      db: db,
      sessionId: sessionId,
      backendSessionId: sessionId,
      pluginId: "fake",
      projectId: projectId,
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
      sessionId: sessionId,
      pluginId: "fake",
    );
  }

  setUp(() async {
    temp = Directory.systemTemp.createTempSync("agent_worktree_service_test").absolute;
    final base = temp.resolveSymbolicLinksSync();
    repo = p.join(base, "repo");
    root = p.join(base, "worktrees");
    Directory(repo).createSync();
    await git(["init", "--initial-branch=main"], directory: repo);
    await git(["config", "user.email", "test@example.com"], directory: repo);
    await git(["config", "user.name", "Test"], directory: repo);
    File(p.join(repo, "README.md")).writeAsStringSync("hello\n");
    await git(["add", "."], directory: repo);
    await git(["commit", "-m", "first"], directory: repo);

    db = createTestDatabase();
    await db.projectsDao.insertProjectsIfMissing(projectIds: [repo]);
    agents = await loadTestSesoriAgents(database: db);
    work = WorkListRepository(dao: SesoriToolRecordDao(database: db));
    ghResults = {};
    sessionProjects = {};
    final profiles = await loadTestSesoriProfiles(database: db);
    final profile = await profiles.createProfile(name: "A", orchestratorPluginId: "fake", orchestratorAccountId: null);
    orchestrator = await member(
      profileId: profile.id,
      role: SesoriAgentRole.orchestrator,
      name: "sesori",
      projectId: "/scratch",
    );
    builder = await member(profileId: profile.id, role: SesoriAgentRole.agent, name: "builder", projectId: repo);

    agentWorktrees = AgentWorktreeRepository(
      dao: SesoriAgentWorktreeDao(database: db),
      gh: GhCliApi(
        commandExecutor: gh = _HeldCommandExecutor(inner: ghCommands = FakeCommandExecutor(results: ghResults)),
        network: FakeNetworkReachability(),
      ),
    );
    service = AgentWorktreeService(
      agents: agents,
      sessions: _Sessions(projects: sessionProjects),
      interruptions: SessionInterruptionRepository(dao: SessionInterruptionDao(database: db)),
      work: work,
      projects: _Projects(db: db),
      projectIdentity: ProjectCatalogIdentityCalculator(
        scratchRoot: "/scratch",
        scratchRootRealPath: "/scratch",
        pathContext: p.context,
      ),
      worktrees: singlePluginWorktreeRepository(
        worktreesDirectory: root,
        projectsDao: db.projectsDao,
        gitApi: GitCliApi(
          processRunner: ProcessRunner(),
          gitPathExists: ({required String gitPath}) =>
              FileSystemEntity.typeSync(gitPath) != FileSystemEntityType.notFound,
        ),
        plugin: const _Plugin(),
      ),
      agentWorktrees: agentWorktrees,
      calculator: const AgentWorktreeCleanupCalculator(),
      clock: clock,
    );
  });

  tearDown(() async {
    await db.close();
    temp.deleteSync(recursive: true);
  });

  SesoriToolCaller callerOf(SesoriAgent agent) => SesoriToolCaller(sessionId: agent.sessionId);

  Future<AgentWorktreeRefusal?> refusalOf(Future<Object?> Function() call) async {
    try {
      await call();
      return null;
    } on AgentWorktreeRefusedException catch (error) {
      return error.reason;
    }
  }

  void answerPullRequest({required String branch, required String state, required String head}) {
    ghResults["gh pr view $branch --json state,headRefOid"] = commandOutput(
      stdout: '{"state":"$state","headRefOid":"$head"}',
    );
  }

  group("createWorktree", () {
    test("adds a new branch from the default branch in the caller's project and records it", () async {
      final worktree = await service.createWorktree(
        caller: callerOf(builder),
        folder: null,
        branch: " feature/login ",
        base: null,
      );

      expect(worktree.agentId, builder.id);
      expect(worktree.projectId, repo);
      expect(worktree.branch, "feature/login");
      expect(p.isWithin(root, worktree.path), isTrue);
      expect(p.basename(worktree.path), "feature-login");
      expect(await git(["rev-parse", "--abbrev-ref", "HEAD"], directory: worktree.path), "feature/login");
      expect(
        await git(["rev-parse", "HEAD"], directory: worktree.path),
        await git(["rev-parse", "main"], directory: repo),
      );
      final listings = await service.listWorktrees(caller: callerOf(builder), agentId: null);
      expect(listings.map((listing) => listing.worktree.path), [worktree.path]);
    });

    test("checks out an existing branch for a folder a project-less orchestrator names", () async {
      await git(["branch", "existing"], directory: repo);

      final worktree = await service.createWorktree(
        caller: callerOf(orchestrator),
        folder: repo,
        branch: "existing",
        base: null,
      );

      expect(worktree.agentId, orchestrator.id);
      expect(await git(["rev-parse", "--abbrev-ref", "HEAD"], directory: worktree.path), "existing");
    });

    test("continues a branch that exists only on origin, even with a base", () async {
      final origin = p.join(p.dirname(repo), "origin.git");
      await git(["init", "--bare", origin], directory: repo);
      await git(["remote", "add", "origin", origin], directory: repo);
      await git(["checkout", "-b", "pushed"], directory: repo);
      File(p.join(repo, "README.md")).writeAsStringSync("pushed\n");
      await git(["commit", "-am", "pushed"], directory: repo);
      final pushed = await git(["rev-parse", "HEAD"], directory: repo);
      await git(["push", "origin", "main", "pushed"], directory: repo);
      await git(["checkout", "main"], directory: repo);
      await git(["branch", "-D", "pushed"], directory: repo);

      final worktree = await service.createWorktree(
        caller: callerOf(builder),
        folder: null,
        branch: "pushed",
        base: "main",
      );

      expect(await git(["rev-parse", "HEAD"], directory: worktree.path), pushed);
    });

    test("starts a new branch at the given base", () async {
      final first = await git(["rev-parse", "HEAD"], directory: repo);
      File(p.join(repo, "README.md")).writeAsStringSync("later\n");
      await git(["commit", "-am", "second"], directory: repo);

      final worktree = await service.createWorktree(
        caller: callerOf(builder),
        folder: null,
        branch: "old",
        base: first,
      );

      expect(await git(["rev-parse", "HEAD"], directory: worktree.path), first);
    });

    test("refuses what it cannot place", () async {
      Future<AgentWorktreeRefusal?> create({
        SesoriAgent? caller,
        String? folder,
        String branch = "b",
      }) => refusalOf(
        () => service.createWorktree(
          caller: caller == null ? const SesoriToolCaller(sessionId: "plain") : callerOf(caller),
          folder: folder,
          branch: branch,
          base: null,
        ),
      );
      final file = File(p.join(temp.path, "file"))..writeAsStringSync("");
      final plain = Directory(p.join(temp.path, "plain"))..createSync();

      expect(await create(), AgentWorktreeRefusal.notSesori);
      expect(await create(caller: builder, branch: "  "), AgentWorktreeRefusal.blankBranch);
      expect(await create(caller: orchestrator), AgentWorktreeRefusal.projectless);
      expect(await create(caller: orchestrator, folder: "relative/repo"), AgentWorktreeRefusal.folderNotAbsolute);
      expect(
        await create(caller: orchestrator, folder: p.join(temp.path, "gone")),
        AgentWorktreeRefusal.folderNotFound,
      );
      expect(await create(caller: orchestrator, folder: file.path), AgentWorktreeRefusal.folderNotDirectory);
      expect(await create(caller: orchestrator, folder: plain.path), AgentWorktreeRefusal.notGitRepository);
      expect(await create(caller: builder, branch: "bad..name"), AgentWorktreeRefusal.gitFailed);

      await service.createWorktree(caller: callerOf(builder), folder: null, branch: "taken", base: null);
      expect(await create(caller: builder, branch: "taken"), AgentWorktreeRefusal.pathTaken);
      expect(await service.listWorktrees(caller: callerOf(orchestrator), agentId: null), hasLength(1));
    });
  });

  group("listWorktrees", () {
    test("an agent sees only its own, and only an orchestrator names another member", () async {
      await service.createWorktree(caller: callerOf(builder), folder: null, branch: "mine", base: null);
      await service.createWorktree(caller: callerOf(orchestrator), folder: repo, branch: "sesori", base: null);

      final own = await service.listWorktrees(caller: callerOf(builder), agentId: null);
      expect(own.map((listing) => listing.worktree.branch), ["mine"]);
      final all = await service.listWorktrees(caller: callerOf(orchestrator), agentId: null);
      expect(all.map((listing) => listing.worktree.branch), ["mine", "sesori"]);
      final named = await service.listWorktrees(caller: callerOf(orchestrator), agentId: builder.id);
      expect(named.map((listing) => listing.agent.id), [builder.id]);

      expect(
        await refusalOf(() => service.listWorktrees(caller: callerOf(builder), agentId: orchestrator.id)),
        AgentWorktreeRefusal.orchestratorOnly,
      );
      expect(
        await refusalOf(() => service.listWorktrees(caller: callerOf(orchestrator), agentId: "agent-missing")),
        AgentWorktreeRefusal.unknownAgent,
      );
    });

    test("says what cleanup would do with each worktree, deleting nothing", () async {
      final worktree = await service.createWorktree(
        caller: callerOf(builder),
        folder: null,
        branch: "done",
        base: null,
      );
      final head = await git(["rev-parse", "HEAD"], directory: worktree.path);
      Future<AgentWorktreeVerdict> verdict() async =>
          (await service.listWorktrees(caller: callerOf(builder), agentId: null)).single.verdict;
      Matcher kept(AgentWorktreeKeepReason reason) =>
          isA<AgentWorktreeKept>().having((verdict) => verdict.reason, "reason", reason);

      // No gh answer: the command fails to start.
      expect(await verdict(), kept(AgentWorktreeKeepReason.pullRequestUnchecked));
      ghResults["gh pr view done --json state,headRefOid"] = const CommandResult(
        exitCode: 1,
        stdout: "",
        stderr: 'no pull requests found for branch "done"',
      );
      expect(await verdict(), kept(AgentWorktreeKeepReason.noPullRequest));
      answerPullRequest(branch: "done", state: "OPEN", head: head);
      expect(await verdict(), kept(AgentWorktreeKeepReason.pullRequestOpen));
      answerPullRequest(branch: "done", state: "MERGED", head: "other");
      expect(await verdict(), kept(AgentWorktreeKeepReason.commitsAfterMerge));
      answerPullRequest(branch: "done", state: "MERGED", head: head);
      expect(await verdict(), isA<AgentWorktreeRemovable>());

      await work.put(
        sessionId: builder.sessionId,
        item: WorkItem(
          id: "item-1",
          name: "Ship",
          summary: null,
          details: null,
          subtasks: const [],
          dutyId: null,
          inboxItemId: null,
          lastReadAt: null,
          outputAddedAt: null,
          createdAt: DateTime.utc(2026),
          updatedAt: DateTime.utc(2026),
          state: const WorkItemState.open(),
        ),
      );
      expect(await verdict(), kept(AgentWorktreeKeepReason.agentHasOpenWork));
      await agents.retire(agentId: builder.id);
      expect(
        (await service.listWorktrees(caller: callerOf(orchestrator), agentId: builder.id)).single.verdict,
        isA<AgentWorktreeRemovable>(),
      );

      File(p.join(worktree.path, "notes.txt")).writeAsStringSync("draft\n");
      expect(
        (await service.listWorktrees(caller: callerOf(orchestrator), agentId: builder.id)).single.verdict,
        kept(AgentWorktreeKeepReason.uncommittedChanges),
      );
      expect(Directory(worktree.path).existsSync(), isTrue);

      Directory(worktree.path).deleteSync(recursive: true);
      expect(
        (await service.listWorktrees(caller: callerOf(orchestrator), agentId: builder.id)).single.verdict,
        isA<AgentWorktreeFolderGone>(),
      );
    });

    test("an agent's own running turn, the one asking, does not keep its worktree in its own list", () async {
      final worktree = await service.createWorktree(
        caller: callerOf(builder),
        folder: null,
        branch: "mine",
        base: null,
      );
      answerPullRequest(
        branch: "mine",
        state: "MERGED",
        head: await git(["rev-parse", "HEAD"], directory: worktree.path),
      );
      await SessionInterruptionDao(database: db).upsertRunning(sessionId: builder.sessionId, startedAt: 1);

      expect(
        (await service.listWorktrees(caller: callerOf(builder), agentId: null)).single.verdict,
        isA<AgentWorktreeRemovable>(),
      );
      expect(
        (await service.listWorktrees(caller: callerOf(orchestrator), agentId: builder.id)).single.verdict,
        isA<AgentWorktreeKept>().having((verdict) => verdict.reason, "reason", AgentWorktreeKeepReason.agentRunning),
      );
    });
  });

  group("removal", () {
    Matcher kept(AgentWorktreeKeepReason reason) =>
        isA<AgentWorktreeKept>().having((verdict) => verdict.reason, "reason", reason);

    Future<AgentWorktree> merged({required String branch}) async {
      final worktree = await service.createWorktree(
        caller: callerOf(builder),
        folder: null,
        branch: branch,
        base: null,
      );
      answerPullRequest(
        branch: branch,
        state: "MERGED",
        head: await git(["rev-parse", "HEAD"], directory: worktree.path),
      );
      return worktree;
    }

    Future<String> registrations() => git(["worktree", "list", "--porcelain"], directory: repo);

    Future<List<String>> tracked() async => [
      for (final listing in await service.listWorktrees(caller: callerOf(orchestrator), agentId: null))
        listing.worktree.path,
    ];

    Future<void> addOpenWork() => work.put(
      sessionId: builder.sessionId,
      item: WorkItem(
        id: "item-1",
        name: "Ship",
        summary: null,
        details: null,
        subtasks: const [],
        dutyId: null,
        inboxItemId: null,
        lastReadAt: null,
        outputAddedAt: null,
        createdAt: DateTime.utc(2026),
        updatedAt: DateTime.utc(2026),
        state: const WorkItemState.open(),
      ),
    );

    test("removes a merged, clean worktree of an idle agent and keeps its branch", () async {
      final worktree = await merged(branch: "done");

      expect(
        await service.cleanUp(worktree: worktree, agent: builder, checkLiveness: true),
        isA<AgentWorktreeRemovable>(),
      );

      expect(Directory(worktree.path).existsSync(), isFalse);
      expect(await registrations(), isNot(contains(worktree.path)));
      expect(await tracked(), isEmpty);
      expect(await git(["branch", "--list", "done"], directory: repo), contains("done"));
    });

    test("each rule keeps the worktree, its folder and its row", () async {
      final worktree = await merged(branch: "kept");
      Future<void> expectKept(AgentWorktreeKeepReason reason) async {
        expect(await service.cleanUp(worktree: worktree, agent: builder, checkLiveness: true), kept(reason));
        expect(Directory(worktree.path).existsSync(), isTrue);
        expect(await tracked(), [worktree.path]);
      }

      answerPullRequest(branch: "kept", state: "OPEN", head: "x");
      await expectKept(AgentWorktreeKeepReason.pullRequestOpen);
      ghResults.clear();
      await expectKept(AgentWorktreeKeepReason.pullRequestUnchecked);
      answerPullRequest(branch: "kept", state: "MERGED", head: "older");
      await expectKept(AgentWorktreeKeepReason.commitsAfterMerge);

      answerPullRequest(
        branch: "kept",
        state: "MERGED",
        head: await git(["rev-parse", "HEAD"], directory: worktree.path),
      );
      File(p.join(worktree.path, "notes.txt")).writeAsStringSync("draft\n");
      await expectKept(AgentWorktreeKeepReason.uncommittedChanges);
      File(p.join(worktree.path, "notes.txt")).deleteSync();
      await addOpenWork();
      await expectKept(AgentWorktreeKeepReason.agentHasOpenWork);
    });

    test("an ignored .env file the main checkout lacks or has otherwise keeps the worktree", () async {
      final worktree = await merged(branch: "env");
      File(p.join(repo, ".git", "info", "exclude")).writeAsStringSync(".env*\nnode_modules/\n");
      File envIn(String root) => File(p.join(root, "api", ".env.local"))..parent.createSync(recursive: true);
      Future<AgentWorktreeVerdict> cleanUp() =>
          service.cleanUp(worktree: worktree, agent: builder, checkLiveness: false);

      envIn(worktree.path).writeAsStringSync("KEY=worktree\n");
      expect(await cleanUp(), kept(AgentWorktreeKeepReason.ownEnvFiles));
      envIn(repo).writeAsStringSync("KEY=main\n");
      expect(await cleanUp(), kept(AgentWorktreeKeepReason.ownEnvFiles));
      expect(envIn(worktree.path).readAsStringSync(), "KEY=worktree\n");
      expect(await tracked(), [worktree.path]);

      // A plain copy, and one inside a dependency folder, are no loss.
      envIn(repo).writeAsStringSync("KEY=worktree\n");
      File(p.join(worktree.path, "node_modules", "x", ".env"))
        ..parent.createSync(recursive: true)
        ..writeAsStringSync("KEY=package\n");
      expect(await cleanUp(), isA<AgentWorktreeRemovable>());
      expect(Directory(worktree.path).existsSync(), isFalse);
    });

    test("an agent that resumes while GitHub is asked keeps its worktree", () async {
      final worktree = await merged(branch: "resumed");
      final release = Completer<void>();
      gh.hold = release.future;

      final cleanup = service.cleanUp(worktree: worktree, agent: builder, checkLiveness: true);
      await gh.reached.future;
      await addOpenWork();
      release.complete();

      expect(await cleanup, kept(AgentWorktreeKeepReason.agentHasOpenWork));
      expect(Directory(worktree.path).existsSync(), isTrue);
      expect(await tracked(), [worktree.path]);
    });

    test("a failed git removal keeps the row", () async {
      final worktree = await merged(branch: "locked");
      await git(["worktree", "lock", worktree.path], directory: repo);

      expect(
        await service.cleanUp(worktree: worktree, agent: builder, checkLiveness: true),
        kept(AgentWorktreeKeepReason.removalFailed),
      );
      expect(Directory(worktree.path).existsSync(), isTrue);
      expect(await tracked(), [worktree.path]);
    });

    test("a gone folder drops only its own registration, never another missing worktree's", () async {
      final worktree = await merged(branch: "gone");
      final unmanaged = p.join(temp.resolveSymbolicLinksSync(), "unmanaged");
      await git(["worktree", "add", "-b", "manual", unmanaged], directory: repo);
      Directory(worktree.path).deleteSync(recursive: true);
      Directory(unmanaged).deleteSync(recursive: true);

      expect(
        await service.cleanUp(worktree: worktree, agent: builder, checkLiveness: true),
        isA<AgentWorktreeFolderGone>(),
      );

      expect(await tracked(), isEmpty);
      final listed = await registrations();
      expect(listed, isNot(contains(worktree.path)));
      expect(listed, contains(unmanaged));
    });

    test("remove_worktree drops the caller's own worktree while it still works, and only its own", () async {
      final worktree = await merged(branch: "early");
      await addOpenWork();

      expect(
        await refusalOf(() => service.removeWorktree(caller: callerOf(orchestrator), path: worktree.path)),
        AgentWorktreeRefusal.unknownWorktree,
      );
      expect(
        await service.removeWorktree(caller: callerOf(builder), path: worktree.path),
        isA<AgentWorktreeRemovable>(),
      );
      expect(Directory(worktree.path).existsSync(), isFalse);

      final open = await service.createWorktree(caller: callerOf(builder), folder: null, branch: "open", base: null);
      answerPullRequest(branch: "open", state: "OPEN", head: "x");
      expect(
        await service.removeWorktree(caller: callerOf(builder), path: open.path),
        kept(AgentWorktreeKeepReason.pullRequestOpen),
      );
    });

    test(
      "another agent's session in it keeps it, even from remove_worktree or after a move, until it retires",
      () async {
        final worktree = await merged(branch: "shared");
        await db.projectsDao.insertProjectsIfMissing(projectIds: [worktree.path]);
        final reviewer = await member(
          profileId: builder.profileId,
          role: SesoriAgentRole.agent,
          name: "reviewer",
          projectId: worktree.path,
        );

        expect(
          await service.cleanUp(worktree: worktree, agent: builder, checkLiveness: true),
          kept(AgentWorktreeKeepReason.otherAgentInside),
        );
        expect(
          await service.removeWorktree(caller: callerOf(builder), path: worktree.path),
          kept(AgentWorktreeKeepReason.otherAgentInside),
        );
        expect(Directory(worktree.path).existsSync(), isTrue);

        final other = await (await loadTestSesoriProfiles(database: db)).createProfile(
          name: "B",
          orchestratorPluginId: "fake",
          orchestratorAccountId: null,
        );
        await agents.moveToProfile(agentId: reviewer.id, toProfileId: other.id);
        expect(
          await service.cleanUp(worktree: worktree, agent: builder, checkLiveness: true),
          kept(AgentWorktreeKeepReason.otherAgentInside),
        );

        await agents.retire(agentId: reviewer.id);
        expect(
          await service.cleanUp(worktree: worktree, agent: builder, checkLiveness: true),
          isA<AgentWorktreeRemovable>(),
        );
      },
    );

    test("the cleanup pass runs at once, then at most once an hour", () async {
      var now = DateTime.utc(2026, 12, 12, 9);
      final cleanup = AgentWorktreeCleanupService(
        agentWorktrees: agentWorktrees,
        agents: agents,
        worktrees: service,
        clock: Clock(() => now),
      );
      final first = await merged(branch: "first");

      await cleanup.runDue();
      expect(Directory(first.path).existsSync(), isFalse);

      final second = await merged(branch: "second");
      now = now.add(const Duration(minutes: 59));
      await cleanup.runDue();
      expect(Directory(second.path).existsSync(), isTrue);

      now = now.add(const Duration(minutes: 1));
      await cleanup.runDue();
      expect(Directory(second.path).existsSync(), isFalse);
      expect(await tracked(), isEmpty);
      cleanup.dispose();
    });

    group("the app's routes", () {
      Future<RelayResponse> route({required RequestHandlerBase handler, required RelayRequest request}) async {
        expect(handler.canHandle(request), isTrue);
        try {
          return await handler.handleInternal(
            request: request,
            targetParams: handler.extractTargetParams(target: Uri.parse(request.path)),
          );
          // A body handler throws its error responses for the router to send.
        } on RelayResponse catch (response) {
          return response;
        }
      }

      Future<SesoriAgentWorktreeList> list({required String agentId}) async {
        final response = await route(
          handler: GetAgentWorktreesHandler(worktrees: service),
          request: makeRequest("GET", "/agents/$agentId/worktrees"),
        );
        expect(response.status, 200);
        return SesoriAgentWorktreeList.fromJson(jsonDecode(response.body ?? "") as Map<String, dynamic>);
      }

      Future<RelayResponse> remove({required String agentId, required String worktreeId}) => route(
        handler: PostAgentWorktreeRemoveHandler(worktrees: service),
        request: makeRequest(
          "POST",
          "/agents/$agentId/worktrees/remove",
          body: jsonEncode(RemoveAgentWorktreeRequest(worktreeId: worktreeId).toJson()),
        ),
      );

      SesoriAgentWorktreeRemoval removal({required RelayResponse response}) {
        expect(response.status, 200);
        return SesoriAgentWorktreeRemoval.fromJson(jsonDecode(response.body ?? "") as Map<String, dynamic>);
      }

      test("GET lists an agent's worktrees with their verdicts, and 404s an unknown agent", () async {
        final done = await merged(branch: "done");
        final open = await service.createWorktree(caller: callerOf(builder), folder: null, branch: "open", base: null);
        answerPullRequest(branch: "open", state: "OPEN", head: "x");

        expect((await list(agentId: builder.id)).worktrees, [
          SesoriAgentWorktree(
            id: done.id,
            path: done.path,
            branch: "done",
            verdict: SesoriAgentWorktreeVerdict.removable,
          ),
          SesoriAgentWorktree(
            id: open.id,
            path: open.path,
            branch: "open",
            verdict: SesoriAgentWorktreeVerdict.pullRequestOpen,
          ),
        ]);
        expect((await list(agentId: orchestrator.id)).worktrees, isEmpty);
        final missing = await route(
          handler: GetAgentWorktreesHandler(worktrees: service),
          request: makeRequest("GET", "/agents/agent-missing/worktrees"),
        );
        expect(missing.status, 404);
      });

      test("POST remove refuses an unsafe worktree with its reason and removes a safe one", () async {
        final worktree = await merged(branch: "done");
        await addOpenWork();

        // Unlike remove_worktree, the user's remove keeps a working agent's worktree.
        final refused = removal(
          response: await remove(agentId: builder.id, worktreeId: worktree.id),
        );
        expect(refused.verdict, SesoriAgentWorktreeVerdict.agentHasOpenWork);
        expect(Directory(worktree.path).existsSync(), isTrue);

        await work.delete(sessionId: builder.sessionId, itemId: "item-1");
        File(p.join(worktree.path, "notes.txt")).writeAsStringSync("draft\n");
        expect(
          removal(
            response: await remove(agentId: builder.id, worktreeId: worktree.id),
          ).verdict,
          SesoriAgentWorktreeVerdict.uncommittedChanges,
        );
        File(p.join(worktree.path, "notes.txt")).deleteSync();

        final removed = removal(
          response: await remove(agentId: builder.id, worktreeId: worktree.id),
        );
        expect(removed.verdict, SesoriAgentWorktreeVerdict.removable);
        expect(Directory(worktree.path).existsSync(), isFalse);

        expect((await remove(agentId: builder.id, worktreeId: worktree.id)).status, 404);
        expect((await remove(agentId: orchestrator.id, worktreeId: worktree.id)).status, 404);
      });

      test("POST remove asks GitHub only about the removed worktree, never the others", () async {
        final worktree = await merged(branch: "done");
        await service.createWorktree(caller: callerOf(builder), folder: null, branch: "open", base: null);
        ghCommands.commands.clear();

        final removed = removal(
          response: await remove(agentId: builder.id, worktreeId: worktree.id),
        );

        expect(removed.verdict, SesoriAgentWorktreeVerdict.removable);
        expect(ghCommands.commands, everyElement(isNot(contains("open"))));
      });
    });
  });
}

class _Sessions({required final Map<String, String> projects}) implements SessionRepository {
  @override
  Future<StoredSession?> getStoredSession({required String sessionId}) async => switch (projects[sessionId]) {
    final projectId? => StoredSession(
      id: sessionId,
      backendSessionId: sessionId,
      pluginId: "fake",
      projectId: projectId,
      parentSessionId: null,
      directory: projectId,
      worktreePath: null,
      branchName: null,
      isDedicated: false,
      archivedAt: null,
      baseBranch: null,
      baseCommit: null,
    ),
    null => null,
  };

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

/// Opens any existing directory as a project whose id is its path.
class _Projects({required final AppDatabase db}) implements ProjectMutationService {
  @override
  Future<OpenProjectOutcome> openProject({required String path, required OpenProjectGitAction gitAction}) async {
    final type = FileSystemEntity.typeSync(path);
    if (type == FileSystemEntityType.notFound) return const OpenProjectDirectoryNotFound();
    if (type != FileSystemEntityType.directory) return const OpenProjectPathNotDirectory();
    await db.projectsDao.insertProjectsIfMissing(projectIds: [path]);
    return OpenProjectSuccess(
      project: Project(id: path, name: null, path: path, time: null),
    );
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class const _Plugin() implements NativeProjectsPluginApi {
  @override
  String get id => "fake";

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

/// Answers through [inner], first waiting on [hold] when set; [reached]
/// completes once a command is waiting.
class _HeldCommandExecutor({required final CommandExecutor inner}) implements CommandExecutor {
  Future<void>? hold;
  final Completer<void> reached = Completer<void>();

  @override
  Future<CommandResult> run({
    required String executable,
    required List<String> arguments,
    required String? workingDirectory,
    required Map<String, String>? environment,
    required Duration? timeout,
  }) async {
    if (!reached.isCompleted) reached.complete();
    await hold;
    return await inner.run(
      executable: executable,
      arguments: arguments,
      workingDirectory: workingDirectory,
      environment: environment,
      timeout: timeout,
    );
  }
}
