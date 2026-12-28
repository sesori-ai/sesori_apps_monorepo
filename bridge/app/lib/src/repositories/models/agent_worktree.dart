/// A git worktree an orchestrator or agent made with `create_worktree`.
final class const AgentWorktree({
  required final String id,

  /// The orchestrator or agent that made it.
  required final String agentId,

  /// The catalog project of the repository it belongs to.
  required final String projectId,
  required final String path,
  required final String branch,
  required final DateTime createdAt,
});

enum BranchPullRequestState() {
  open,
  closed,
  merged,
}

/// GitHub could not be asked about a worktree's branch.
final class const BranchPullRequestUncheckedException() implements Exception;

/// The pull request whose head is a worktree's branch.
final class const BranchPullRequest({
  required final BranchPullRequestState state,

  /// The commit the pull request's head is at; for a merged one, the commit
  /// it was merged at.
  required final String headCommit,
});

/// What the cleanup pass would do with a tracked worktree.
sealed class const AgentWorktreeVerdict();

/// Its pull request merged at the worktree's HEAD, the worktree is clean and
/// its agent is done: the pass would remove the worktree and forget it.
final class const AgentWorktreeRemovable() extends AgentWorktreeVerdict;

/// Its folder is gone: the pass would only forget it.
final class const AgentWorktreeFolderGone() extends AgentWorktreeVerdict;

final class const AgentWorktreeKept({required final AgentWorktreeKeepReason reason}) extends AgentWorktreeVerdict;

/// Why the cleanup pass would keep a tracked worktree.
enum AgentWorktreeKeepReason() {
  /// It is not under the bridge's worktrees root, so the bridge never
  /// deletes it.
  outsideRoot,

  /// Another agent on the roster has its session in it.
  otherAgentInside,

  /// Its agent is paused, so it may go on when it resumes.
  agentPaused,

  /// Its agent has a turn running.
  agentRunning,

  /// Its agent has open or blocked items on its work list.
  agentHasOpenWork,

  /// It has uncommitted changes or untracked files.
  uncommittedChanges,

  /// It has an ignored `.env`-like file that its main checkout lacks or has
  /// with other content.
  ownEnvFiles,

  /// Its HEAD has commits that no branch, tag or remote reaches.
  commitsOnNoBranch,

  /// Its branch has no pull request.
  noPullRequest,
  pullRequestOpen,

  /// Its branch's pull request was closed without merging.
  pullRequestClosed,

  /// Its HEAD is not the commit its pull request merged at.
  commitsAfterMerge,

  /// GitHub could not be asked about its branch's pull request.
  pullRequestUnchecked,

  /// Every check let it go, but `git worktree remove` refused.
  removalFailed,
}
