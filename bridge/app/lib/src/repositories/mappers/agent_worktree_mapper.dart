import "package:sesori_shared/sesori_shared.dart" show SesoriAgentWorktree, SesoriAgentWorktreeVerdict;

import "../models/agent_worktree.dart";

extension AgentWorktreeMapper on AgentWorktree {
  /// The worktree as `GET /agents/:id/worktrees` lists it, with what the
  /// cleanup pass would do with it now.
  SesoriAgentWorktree toShared({required AgentWorktreeVerdict verdict}) =>
      SesoriAgentWorktree(id: id, path: path, branch: branch, verdict: verdict.toShared());
}

extension AgentWorktreeVerdictMapper on AgentWorktreeVerdict {
  SesoriAgentWorktreeVerdict toShared() => switch (this) {
    AgentWorktreeRemovable() => SesoriAgentWorktreeVerdict.removable,
    AgentWorktreeFolderGone() => SesoriAgentWorktreeVerdict.folderGone,
    AgentWorktreeKept(:final reason) => switch (reason) {
      AgentWorktreeKeepReason.outsideRoot => SesoriAgentWorktreeVerdict.outsideRoot,
      AgentWorktreeKeepReason.otherAgentInside => SesoriAgentWorktreeVerdict.otherAgentInside,
      AgentWorktreeKeepReason.agentPaused => SesoriAgentWorktreeVerdict.agentPaused,
      AgentWorktreeKeepReason.agentRunning => SesoriAgentWorktreeVerdict.agentRunning,
      AgentWorktreeKeepReason.agentHasOpenWork => SesoriAgentWorktreeVerdict.agentHasOpenWork,
      AgentWorktreeKeepReason.uncommittedChanges => SesoriAgentWorktreeVerdict.uncommittedChanges,
      AgentWorktreeKeepReason.ownEnvFiles => SesoriAgentWorktreeVerdict.ownEnvFiles,
      AgentWorktreeKeepReason.commitsOnNoBranch => SesoriAgentWorktreeVerdict.commitsOnNoBranch,
      AgentWorktreeKeepReason.noPullRequest => SesoriAgentWorktreeVerdict.noPullRequest,
      AgentWorktreeKeepReason.pullRequestOpen => SesoriAgentWorktreeVerdict.pullRequestOpen,
      AgentWorktreeKeepReason.pullRequestClosed => SesoriAgentWorktreeVerdict.pullRequestClosed,
      AgentWorktreeKeepReason.commitsAfterMerge => SesoriAgentWorktreeVerdict.commitsAfterMerge,
      AgentWorktreeKeepReason.pullRequestUnchecked => SesoriAgentWorktreeVerdict.pullRequestUnchecked,
      AgentWorktreeKeepReason.removalFailed => SesoriAgentWorktreeVerdict.removalFailed,
    },
  };
}
