import "dart:math";

import "package:sesori_plugin_interface/sesori_plugin_interface.dart" show Log;
import "package:sesori_tool_pr_monitor/sesori_tool_pr_monitor.dart"
    show GhBranchPullRequestDto, GhCliApi, GhCliException, GhPullRequestStateDto;

import "../api/database/daos/sesori_agent_worktree_dao.dart";
import "../api/database/database.dart";
import "models/agent_worktree.dart";
import "random_hex_id.dart";

/// The worktrees Sesori's orchestrators and agents made with
/// `create_worktree`, and what GitHub says about their branches.
class AgentWorktreeRepository({required final SesoriAgentWorktreeDao _dao, required final GhCliApi _gh}) {
  static final Random _secureRandom = Random.secure();

  /// Records the worktree at [path] that [agentId] made at [now]. A row left
  /// at that path, whose folder is gone, is replaced.
  Future<AgentWorktree> record({
    required String agentId,
    required String projectId,
    required String path,
    required String branch,
    required DateTime now,
  }) async {
    final worktree = AgentWorktree(
      id: generateRandomHexId(secureRandom: _secureRandom, prefix: "worktree-", byteLength: 8),
      agentId: agentId,
      projectId: projectId,
      path: path,
      branch: branch,
      createdAt: now,
    );
    await _dao.insertReplacingPath(
      row: SesoriAgentWorktreeDto(
        id: worktree.id,
        agentId: agentId,
        projectId: projectId,
        path: path,
        branch: branch,
        createdAt: now.millisecondsSinceEpoch,
      ),
    );
    return worktree;
  }

  /// The worktrees of [agentIds], oldest first.
  Future<List<AgentWorktree>> ofAgents({required List<String> agentIds}) async => [
    for (final row in await _dao.listOfAgents(agentIds: agentIds)) _toWorktree(row: row),
  ];

  /// Every tracked worktree, oldest first.
  Future<List<AgentWorktree>> all() async => [for (final row in await _dao.listAll()) _toWorktree(row: row)];

  /// Stops tracking [worktree].
  Future<void> forget({required AgentWorktree worktree}) => _dao.deleteById(id: worktree.id);

  static AgentWorktree _toWorktree({required SesoriAgentWorktreeDto row}) => AgentWorktree(
    id: row.id,
    agentId: row.agentId,
    projectId: row.projectId,
    path: row.path,
    branch: row.branch,
    createdAt: DateTime.fromMillisecondsSinceEpoch(row.createdAt, isUtc: true),
  );

  /// The pull request of [worktree]'s branch, or null when it has none.
  /// Throws [BranchPullRequestUncheckedException] when GitHub cannot be asked.
  Future<BranchPullRequest?> pullRequestOf({required AgentWorktree worktree}) async {
    final GhBranchPullRequestDto? dto;
    try {
      dto = await _gh.pullRequestForBranch(branch: worktree.branch, workingDirectory: worktree.path);
    } on GhCliException catch (error, stackTrace) {
      Log.w("Could not ask GitHub about the pull request of ${worktree.branch} in ${worktree.path}", error, stackTrace);
      throw const BranchPullRequestUncheckedException();
    }
    return dto == null ? null : _toPullRequest(dto: dto);
  }

  static BranchPullRequest _toPullRequest({required GhBranchPullRequestDto dto}) => BranchPullRequest(
    state: switch (dto.state) {
      GhPullRequestStateDto.open => BranchPullRequestState.open,
      GhPullRequestStateDto.closed => BranchPullRequestState.closed,
      GhPullRequestStateDto.merged => BranchPullRequestState.merged,
    },
    headCommit: dto.headRefOid,
  );
}
