import "package:sesori_bridge/src/repositories/models/agent_worktree.dart";
import "package:sesori_bridge/src/repositories/models/sesori_agent.dart";
import "package:sesori_bridge/src/repositories/models/work_item.dart";
import "package:sesori_bridge/src/repositories/models/worktree_types.dart";
import "package:sesori_bridge/src/services/agent_worktree_cleanup_calculator.dart";
import "package:test/test.dart";

const _calculator = AgentWorktreeCleanupCalculator();
final _at = DateTime.utc(2026, 12, 12);

SesoriAgent _agent({SesoriAgentPause? pause, DateTime? retiredAt}) => SesoriAgent(
  id: "agent-1",
  profileId: "profile-1",
  role: SesoriAgentRole.agent,
  name: "Builder",
  label: null,
  sessionId: "session-1",
  sessionNumber: 1,
  pluginId: "fake",
  pause: pause,
  createdAt: _at,
  retiredAt: retiredAt,
);

WorkItem _item({required WorkItemState state, String? inboxItemId}) => WorkItem(
  id: "item-1",
  name: "Step",
  summary: null,
  details: null,
  subtasks: const [],
  dutyId: null,
  inboxItemId: inboxItemId,
  lastReadAt: null,
  outputAddedAt: null,
  createdAt: _at,
  updatedAt: _at,
  state: state,
);

AgentWorktreeVerdict? _local({
  bool underRoot = true,
  bool folderExists = true,
  bool otherAgentInside = false,
  SesoriAgent? agent,
  bool runningTurn = false,
  List<WorkItem> items = const [],
  WorktreeSafetyResult? safety,
  bool hasOwnEnvFiles = false,
  bool checkLiveness = true,
}) => _calculator.localVerdict(
  underRoot: underRoot,
  folderExists: folderExists,
  otherAgentInside: otherAgentInside,
  agent: agent ?? _agent(),
  runningTurn: runningTurn,
  items: items,
  safety: safety ?? WorktreeSafe(),
  hasOwnEnvFiles: hasOwnEnvFiles,
  checkLiveness: checkLiveness,
);

Matcher _kept(AgentWorktreeKeepReason reason) =>
    isA<AgentWorktreeKept>().having((verdict) => verdict.reason, "reason", reason);

void main() {
  group("localVerdict", () {
    test("leaves a clean worktree of an idle agent with an empty list to its pull request", () {
      expect(_local(), isNull);
      expect(
        _local(
          items: [
            _item(
              state: WorkItemState.completed(completion: WorkCompletion(completedAt: _at, note: null)),
            ),
          ],
        ),
        isNull,
      );
    });

    test("keeps a worktree outside the root, even with its folder gone", () {
      expect(_local(underRoot: false, folderExists: false), _kept(AgentWorktreeKeepReason.outsideRoot));
    });

    test("only forgets a worktree whose folder is gone, even for a live agent", () {
      expect(_local(folderExists: false, runningTurn: true), isA<AgentWorktreeFolderGone>());
    });

    test("keeps a worktree another agent works in, even without liveness or once its maker retired", () {
      expect(
        _local(otherAgentInside: true, agent: _agent(retiredAt: _at), checkLiveness: false),
        _kept(AgentWorktreeKeepReason.otherAgentInside),
      );
    });

    test("keeps the worktree of a paused agent", () {
      final pause = SesoriAgentPause(pausedAt: _at, reason: "waits", pausedBy: SesoriAgentPauser.self);
      expect(_local(agent: _agent(pause: pause)), _kept(AgentWorktreeKeepReason.agentPaused));
    });

    test("keeps the worktree of an agent with a running turn", () {
      expect(_local(runningTurn: true), _kept(AgentWorktreeKeepReason.agentRunning));
    });

    test("keeps the worktree of an agent with open or blocked work", () {
      expect(
        _local(items: [_item(state: const WorkItemState.open())]),
        _kept(AgentWorktreeKeepReason.agentHasOpenWork),
      );
      final blocked = WorkItemState.blocked(
        block: WorkBlock(reason: "PR", blockedAt: _at, until: const WorkUnblock.sesoriDecides()),
      );
      expect(_local(items: [_item(state: blocked)]), _kept(AgentWorktreeKeepReason.agentHasOpenWork));
    });

    test("lets go of a worktree whose agent only has the user's answers to settle", () {
      final answer = _item(state: const WorkItemState.open(), inboxItemId: "todo-1");
      expect(_local(items: [answer]), isNull);
      expect(
        _local(
          items: [
            answer,
            _item(state: const WorkItemState.open()),
          ],
        ),
        _kept(AgentWorktreeKeepReason.agentHasOpenWork),
      );
      expect(_local(items: [answer], runningTurn: true), _kept(AgentWorktreeKeepReason.agentRunning));
    });

    test("does not ask a retired agent's liveness", () {
      final pause = SesoriAgentPause(pausedAt: _at, reason: "waits", pausedBy: SesoriAgentPauser.user);
      expect(
        _local(
          agent: _agent(pause: pause, retiredAt: _at),
          runningTurn: true,
          items: [_item(state: const WorkItemState.open())],
        ),
        isNull,
      );
    });

    test("skips the liveness checks when asked, as for the agent's own removal", () {
      final pause = SesoriAgentPause(pausedAt: _at, reason: "waits", pausedBy: SesoriAgentPauser.self);
      expect(
        _local(
          agent: _agent(pause: pause),
          runningTurn: true,
          items: [_item(state: const WorkItemState.open())],
          checkLiveness: false,
        ),
        isNull,
      );
      expect(
        _local(safety: WorktreeUnsafe(issues: [UnstagedChanges()]), checkLiveness: false),
        _kept(AgentWorktreeKeepReason.uncommittedChanges),
      );
    });

    test("keeps a worktree with uncommitted changes or commits on no branch", () {
      expect(
        _local(safety: WorktreeUnsafe(issues: [UnstagedChanges()])),
        _kept(AgentWorktreeKeepReason.uncommittedChanges),
      );
      expect(
        _local(safety: WorktreeUnsafe(issues: [CommitsOnNoBranch()])),
        _kept(AgentWorktreeKeepReason.commitsOnNoBranch),
      );
    });
  });

  group("pullRequestVerdict", () {
    BranchPullRequest pullRequest(BranchPullRequestState state) =>
        BranchPullRequest(state: state, headCommit: "merged-head");

    test("removes a worktree whose pull request merged at its HEAD", () {
      expect(
        _calculator.pullRequestVerdict(pullRequest: pullRequest(BranchPullRequestState.merged), head: "merged-head"),
        isA<AgentWorktreeRemovable>(),
      );
    });

    test("keeps a worktree with commits after the merge", () {
      expect(
        _calculator.pullRequestVerdict(pullRequest: pullRequest(BranchPullRequestState.merged), head: "later"),
        _kept(AgentWorktreeKeepReason.commitsAfterMerge),
      );
    });

    test("keeps a worktree without a merged pull request", () {
      expect(
        _calculator.pullRequestVerdict(pullRequest: null, head: "merged-head"),
        _kept(AgentWorktreeKeepReason.noPullRequest),
      );
      expect(
        _calculator.pullRequestVerdict(pullRequest: pullRequest(BranchPullRequestState.open), head: "merged-head"),
        _kept(AgentWorktreeKeepReason.pullRequestOpen),
      );
      expect(
        _calculator.pullRequestVerdict(pullRequest: pullRequest(BranchPullRequestState.closed), head: "merged-head"),
        _kept(AgentWorktreeKeepReason.pullRequestClosed),
      );
    });
  });
}
