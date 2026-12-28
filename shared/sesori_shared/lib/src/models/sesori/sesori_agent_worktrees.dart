import "package:freezed_annotation/freezed_annotation.dart";

part "sesori_agent_worktrees.freezed.dart";
part "sesori_agent_worktrees.g.dart";

/// `GET /agents/:id/worktrees`: the git worktrees an agent or orchestrator
/// made with `create_worktree`, oldest first.
@Freezed(fromJson: true, toJson: true)
sealed class SesoriAgentWorktreeList with _$SesoriAgentWorktreeList {
  const factory({required List<SesoriAgentWorktree> worktrees}) = _SesoriAgentWorktreeList;

  factory fromJson(Map<String, dynamic> json) => _$SesoriAgentWorktreeListFromJson(json);
}

/// One tracked worktree and what the bridge's cleanup would do with it now,
/// as `list_worktrees` says.
@Freezed(fromJson: true, toJson: true)
sealed class SesoriAgentWorktree with _$SesoriAgentWorktree {
  const factory({
    required String id,
    required String path,
    required String branch,
    @JsonKey(unknownEnumValue: SesoriAgentWorktreeVerdict.unknown) required SesoriAgentWorktreeVerdict verdict,
  }) = _SesoriAgentWorktree;

  factory fromJson(Map<String, dynamic> json) => _$SesoriAgentWorktreeFromJson(json);
}

/// What the bridge's cleanup would do with a tracked worktree, or, answering
/// a removal, what it did: removed it, forgot it, or kept it and why.
enum SesoriAgentWorktreeVerdict() {
  /// Its pull request merged at its HEAD, it is clean and its agent is done.
  removable,

  /// Its folder is gone, so it is only forgotten.
  folderGone,

  /// Kept: it is outside the bridge's worktrees folder.
  outsideRoot,

  /// Kept: another agent's session works in it.
  otherAgentInside,
  agentPaused,
  agentRunning,

  /// Kept: its agent has open or blocked work items.
  agentHasOpenWork,

  /// Kept: it has uncommitted changes or untracked files.
  uncommittedChanges,

  /// Kept: it has an ignored `.env`-like file that its main checkout lacks or
  /// has with other content. Bridges newer than 2.0.1 send it.
  ownEnvFiles,

  /// Kept: its HEAD has commits no branch, tag or remote reaches.
  commitsOnNoBranch,
  noPullRequest,
  pullRequestOpen,
  pullRequestClosed,

  /// Kept: its HEAD is not the commit its pull request merged at.
  commitsAfterMerge,

  /// Kept: GitHub could not be asked about its pull request.
  pullRequestUnchecked,

  /// Kept: every check let it go, but git refused to remove it.
  removalFailed,

  /// A verdict from a newer bridge.
  unknown,
}

/// Request body for `POST /agents/:id/worktrees/remove`: removes the agent's
/// worktree [worktreeId] under the same rule as the bridge's hourly cleanup,
/// never forced. Answers [SesoriAgentWorktreeRemoval], or 404 for an unknown
/// agent or worktree.
@Freezed(fromJson: true, toJson: true)
sealed class RemoveAgentWorktreeRequest with _$RemoveAgentWorktreeRequest {
  const factory({required String worktreeId}) = _RemoveAgentWorktreeRequest;

  factory fromJson(Map<String, dynamic> json) => _$RemoveAgentWorktreeRequestFromJson(json);
}

/// What a removal did, as a [SesoriAgentWorktreeVerdict]: [SesoriAgentWorktreeVerdict.removable]
/// means removed, [SesoriAgentWorktreeVerdict.folderGone] forgotten, and any
/// other kept for that reason. It carries no list: listing asks GitHub about
/// every other worktree, which must not hold up the answer.
@Freezed(fromJson: true, toJson: true)
sealed class SesoriAgentWorktreeRemoval with _$SesoriAgentWorktreeRemoval {
  const factory({
    @JsonKey(unknownEnumValue: SesoriAgentWorktreeVerdict.unknown) required SesoriAgentWorktreeVerdict verdict,
  }) = _SesoriAgentWorktreeRemoval;

  factory fromJson(Map<String, dynamic> json) => _$SesoriAgentWorktreeRemovalFromJson(json);
}
