import "package:sesori_bridge/src/api/database/daos/sesori_tool_record_dao.dart";
import "package:sesori_bridge/src/api/database/database.dart";
import "package:sesori_bridge/src/repositories/models/sesori_agent.dart";
import "package:sesori_bridge/src/repositories/models/work_item.dart";
import "package:sesori_bridge/src/repositories/work_list_repository.dart";
import "package:sesori_bridge/src/server/host/bridge_pull_request_linked_work_repository_impl.dart";
import "package:sesori_tool_pr_monitor/sesori_tool_pr_monitor.dart";
import "package:test/test.dart";

import "../../helpers/sesori_roster_test_support.dart";
import "../../helpers/test_database.dart";

void main() {
  late AppDatabase db;
  late WorkListRepository work;
  late BridgePullRequestLinkedWorkRepositoryImpl linked;
  final now = DateTime.utc(2026, 12, 12, 9);
  const target = PullRequestTarget(owner: "Sesori-AI", repo: "Example", number: 42);

  setUp(() async {
    db = createTestDatabase();
    addTearDown(db.close);
    final profiles = await loadTestSesoriProfiles(database: db);
    final agents = await loadTestSesoriAgents(database: db);
    work = WorkListRepository(dao: SesoriToolRecordDao(database: db));
    linked = BridgePullRequestLinkedWorkRepositoryImpl(work: work, agents: agents);
    final profile = await profiles.createProfile(name: "A", orchestratorPluginId: "fake", orchestratorAccountId: null);
    await insertTestSession(
      db: db,
      sessionId: "ada-session",
      backendSessionId: "backend-ada",
      pluginId: "fake",
      projectId: "/scratch",
      isDedicated: false,
      createdAt: 1,
      worktreePath: null,
      baseBranch: null,
      baseCommit: null,
      agent: null,
      agentModel: null,
    );
    await agents.addAgent(
      profileId: profile.id,
      role: SesoriAgentRole.agent,
      name: "Ada",
      label: null,
      sessionId: "ada-session",
      pluginId: "fake",
    );
  });

  /// Stores an item on Ada's list in [state], with one subtask completed or
  /// not per [subtasksDone].
  Future<WorkItem> store({required WorkItemState state, required List<bool> subtasksDone}) async {
    final item = await work.add(
      sessionId: "ada-session",
      draft: WorkItemDraft(
        name: "Address review",
        summary: null,
        details: null,
        subtasks: [for (var i = 0; i < subtasksDone.length; i++) "step $i"],
        dutyId: null,
        inboxItemId: null,
      ),
      now: now,
    );
    final stored = item.copyWith(
      state: state,
      subtasks: [
        for (final (i, subtask) in item.subtasks.indexed) subtask.copyWith(completedAt: subtasksDone[i] ? now : null),
      ],
    );
    await work.put(sessionId: "ada-session", item: stored);
    return stored;
  }

  WorkItemState blockedOn({required List<WorkLink> links}) => WorkItemState.blocked(
    block: WorkBlock(
      reason: "waiting",
      blockedAt: now,
      until: WorkUnblock.links(links: links),
    ),
  );

  const prLink = WorkLink.pullRequest(repo: "sesori-ai/example", number: 42, resolution: null);

  test("a blocked item linking the PR with an open subtask holds it, named with its owner", () async {
    final item = await store(
      state: blockedOn(links: [prLink]),
      subtasksDone: [true, false],
    );

    final found = await linked.openWorkLinking(target: target);

    expect(found, hasLength(1));
    expect(found.single.itemId, item.id);
    expect(found.single.itemName, "Address review");
    expect(found.single.ownerName, "Ada");
  });

  test("a link the PR's approval resolved still holds while the item stays blocked on something else", () async {
    await store(
      state: blockedOn(
        links: [
          WorkLink.pullRequest(
            repo: "sesori-ai/example",
            number: 42,
            resolution: WorkLinkResolution(outcome: WorkLinkOutcome.approved, resolvedAt: now, detail: null),
          ),
          const WorkLink.todo(todoId: "todo-1", title: "Sign in", resolution: null),
        ],
      ),
      subtasksDone: [false],
    );

    expect(await linked.openWorkLinking(target: target), hasLength(1));
  });

  test("an item that only waits for the PR, links another PR, or is completed holds nothing", () async {
    await store(
      state: blockedOn(links: [prLink]),
      subtasksDone: [true],
    );
    await store(
      state: blockedOn(links: [prLink]),
      subtasksDone: [],
    );
    await store(
      state: blockedOn(links: [const WorkLink.pullRequest(repo: "sesori-ai/example", number: 7, resolution: null)]),
      subtasksDone: [false],
    );
    await store(
      state: WorkItemState.completed(completion: WorkCompletion(completedAt: now, note: null)),
      subtasksDone: [false],
    );
    await store(state: const WorkItemState.open(), subtasksDone: [false]);

    expect(await linked.openWorkLinking(target: target), isEmpty);
  });
}
