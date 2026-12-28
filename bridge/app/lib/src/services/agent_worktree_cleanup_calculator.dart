import "../repositories/models/agent_worktree.dart";
import "../repositories/models/sesori_agent.dart";
import "../repositories/models/work_item.dart";
import "../repositories/models/worktree_types.dart";

/// Decides what the cleanup pass does with a tracked worktree. It removes one
/// only when all of these hold: it is under the bridge's worktrees root, no
/// other agent's session works in it, its agent is done with it, it is clean,
/// it holds no `.env` file of its own, and its branch's pull request merged at its HEAD. One whose folder is gone is only forgotten.
///
/// The checks run in two steps so GitHub is asked only about worktrees that
/// every local check lets through.
class const AgentWorktreeCleanupCalculator() {
  /// The verdict the worktree's local state settles, or null when only its
  /// branch's pull request can. [items] is its agent's work list; [safety]
  /// is what the worktree's folder holds, and [hasOwnEnvFiles] whether an
  /// ignored `.env`-like file in it would be lost. [otherAgentInside] is whether
  /// another agent on the roster has its session in the worktree. Without
  /// [checkLiveness], whether its own agent is still working counts for
  /// nothing.
  AgentWorktreeVerdict? localVerdict({
    required bool underRoot,
    required bool folderExists,
    required bool otherAgentInside,
    required SesoriAgent agent,
    required bool runningTurn,
    required List<WorkItem> items,
    required WorktreeSafetyResult safety,
    required bool hasOwnEnvFiles,
    required bool checkLiveness,
  }) {
    if (!underRoot) return const AgentWorktreeKept(reason: AgentWorktreeKeepReason.outsideRoot);
    if (!folderExists) return const AgentWorktreeFolderGone();
    // Removing it would strand that agent's session, however its maker stands.
    if (otherAgentInside) return const AgentWorktreeKept(reason: AgentWorktreeKeepReason.otherAgentInside);
    // A retired agent is done for good, whatever it left behind.
    if (checkLiveness && agent.retiredAt == null) {
      if (agent.pause != null) return const AgentWorktreeKept(reason: AgentWorktreeKeepReason.agentPaused);
      if (runningTurn) return const AgentWorktreeKept(reason: AgentWorktreeKeepReason.agentRunning);
      // A series keeps open or blocked items until its last step. An item
      // about the user's answer belongs to no worktree, and can stay for long.
      if (items.any((item) => !item.isCompleted && item.inboxItemId == null)) {
        return const AgentWorktreeKept(reason: AgentWorktreeKeepReason.agentHasOpenWork);
      }
    }
    return switch (safety) {
      WorktreeSafe() when hasOwnEnvFiles => const AgentWorktreeKept(reason: AgentWorktreeKeepReason.ownEnvFiles),
      WorktreeSafe() => null,
      WorktreeUnsafe(:final issues) => AgentWorktreeKept(
        reason: switch (issues.first) {
          UnstagedChanges() => AgentWorktreeKeepReason.uncommittedChanges,
          CommitsOnNoBranch() => AgentWorktreeKeepReason.commitsOnNoBranch,
        },
      ),
    };
  }

  /// The verdict for a worktree every local check let through, from its
  /// branch's [pullRequest] and its [head] commit.
  AgentWorktreeVerdict pullRequestVerdict({required BranchPullRequest? pullRequest, required String? head}) {
    if (pullRequest == null) return const AgentWorktreeKept(reason: AgentWorktreeKeepReason.noPullRequest);
    return switch (pullRequest.state) {
      BranchPullRequestState.open => const AgentWorktreeKept(reason: AgentWorktreeKeepReason.pullRequestOpen),
      BranchPullRequestState.closed => const AgentWorktreeKept(reason: AgentWorktreeKeepReason.pullRequestClosed),
      // A commit made after the merge would be lost with the worktree.
      BranchPullRequestState.merged when head != pullRequest.headCommit => const AgentWorktreeKept(
        reason: AgentWorktreeKeepReason.commitsAfterMerge,
      ),
      BranchPullRequestState.merged => const AgentWorktreeRemovable(),
    };
  }
}
