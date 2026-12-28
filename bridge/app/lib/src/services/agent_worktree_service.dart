import "package:clock/clock.dart";
import "package:path/path.dart" as p;
import "package:sesori_plugin_interface/sesori_plugin_interface.dart" show Log;
import "package:sesori_shared/sesori_shared.dart";
import "package:sesori_tool_interface/sesori_tool_interface.dart" show SesoriToolCaller;

import "../repositories/agent_worktree_repository.dart";
import "../repositories/mappers/agent_worktree_mapper.dart";
import "../repositories/models/agent_worktree.dart";
import "../repositories/models/sesori_agent.dart";
import "../repositories/project_catalog_identity_calculator.dart";
import "../repositories/sesori_agent_repository.dart";
import "../repositories/session_interruption_repository.dart";
import "../repositories/session_repository.dart";
import "../repositories/work_list_repository.dart";
import "../repositories/worktree_repository.dart";
import "agent_worktree_cleanup_calculator.dart";
import "project_mutation_service.dart";

/// Why [AgentWorktreeService] refused a call.
enum AgentWorktreeRefusal() {
  /// The caller is neither an orchestrator nor an agent.
  notSesori,

  /// Only an orchestrator may name another member.
  orchestratorOnly,

  /// The caller's profile has no member of that id.
  unknownAgent,
  blankBranch,
  folderNotAbsolute,
  folderNotFound,
  folderNotDirectory,

  /// No folder was given and the caller works in no project.
  projectless,

  /// The folder is not a git repository with at least one commit.
  notGitRepository,

  /// Something is already at the worktree's path.
  pathTaken,

  /// No base was given and the default branch could not be resolved.
  noBase,

  /// Git could not add the worktree.
  gitFailed,

  /// The caller made no tracked worktree at that path.
  unknownWorktree,
}

class const AgentWorktreeRefusedException({required final AgentWorktreeRefusal reason}) implements Exception {
  @override
  String toString() => "AgentWorktreeRefusedException: ${reason.name}";
}

/// A tracked worktree with the member that made it and what the cleanup
/// pass would do with it now.
final class const AgentWorktreeListing({
  required final AgentWorktree worktree,
  required final SesoriAgent agent,
  required final AgentWorktreeVerdict verdict,
});

/// Creates the git worktrees Sesori's orchestrators and agents work in,
/// under the bridge's worktrees root, and tracks each with the member that
/// made it, so it can be removed once that member is done with it.
class AgentWorktreeService({
  required final SesoriAgentRepository _agents,
  required final SessionRepository _sessions,
  required final SessionInterruptionRepository _interruptions,
  required final WorkListRepository _work,
  required final ProjectMutationService _projects,
  required final ProjectCatalogIdentityCalculator _projectIdentity,
  required final WorktreeRepository _worktrees,
  required final AgentWorktreeRepository _agentWorktrees,
  required final AgentWorktreeCleanupCalculator _calculator,
  required final Clock _clock,
}) {
  /// Adds a worktree on [branch] for the repository in [folder], or in the
  /// caller's own project when null, and records it as the caller's. An
  /// existing [branch] is checked out; a new one starts at [base], or at the
  /// freshly fetched default branch when null.
  Future<AgentWorktree> createWorktree({
    required SesoriToolCaller caller,
    required String? folder,
    required String branch,
    required String? base,
  }) async {
    final member = await _member(caller: caller);
    final branchName = branch.trim();
    if (branchName.isEmpty) throw const AgentWorktreeRefusedException(reason: AgentWorktreeRefusal.blankBranch);
    final projectId = folder == null ? await _projectOfMember(member: member) : await _projectOf(folder: folder);
    final projectPath = await _worktrees.resolveProjectPath(projectId: projectId);
    if (!await _worktrees.isGitInitialized(projectPath: projectPath) ||
        !await _worktrees.hasAtLeastOneCommit(projectPath: projectPath)) {
      throw const AgentWorktreeRefusedException(reason: AgentWorktreeRefusal.notGitRepository);
    }
    final path = _worktrees.worktreePathFor(projectPath: projectPath, slug: branchName.replaceAll("/", "-"));
    if (_worktrees.worktreePathExists(worktreePath: path)) {
      throw const AgentWorktreeRefusedException(reason: AgentWorktreeRefusal.pathTaken);
    }
    final bool added;
    // A branch only on origin is checked out too, whatever the base, so it continues where it was pushed.
    if (await _worktrees.branchExists(projectPath: projectPath, branchName: branchName) ||
        await _worktrees.originHasBranch(projectPath: projectPath, branchName: branchName)) {
      added = await _worktrees.addWorktreeOnBranch(
        projectPath: projectPath,
        worktreePath: path,
        branchName: branchName,
      );
    } else {
      final startPoint =
          base ??
          (await _worktrees.resolveBaseBranchAndCommit(
            projectId: projectId,
            projectPath: projectPath,
            refreshOrigin: true,
          ))?.startPoint ??
          (throw const AgentWorktreeRefusedException(reason: AgentWorktreeRefusal.noBase));
      added = await _worktrees.addWorktreeOnNewBranch(
        projectPath: projectPath,
        worktreePath: path,
        branchName: branchName,
        startPoint: startPoint,
      );
    }
    if (!added) throw const AgentWorktreeRefusedException(reason: AgentWorktreeRefusal.gitFailed);
    final worktree = await _agentWorktrees.record(
      agentId: member.id,
      projectId: projectId,
      path: path,
      branch: branchName,
      now: _clock.now().toUtc(),
    );
    Log.i("Agent ${member.id} added worktree $path on $branchName");
    return worktree;
  }

  /// The tracked worktrees the caller may see, oldest first, each with what
  /// the cleanup pass would do with it now: an agent's own, or for an
  /// orchestrator those of [agentId], or of its whole profile when null.
  Future<List<AgentWorktreeListing>> listWorktrees({required SesoriToolCaller caller, required String? agentId}) async {
    final member = await _member(caller: caller);
    final List<SesoriAgent> members;
    if (agentId == null) {
      members = switch (member.role) {
        SesoriAgentRole.orchestrator => await _agents.membersIncludingRetired(profileId: member.profileId),
        SesoriAgentRole.agent => [member],
      };
    } else {
      if (member.role != SesoriAgentRole.orchestrator) {
        throw const AgentWorktreeRefusedException(reason: AgentWorktreeRefusal.orchestratorOnly);
      }
      final agent = await _agents.agentIncludingRetired(agentId: agentId);
      if (agent == null || agent.profileId != member.profileId) {
        throw const AgentWorktreeRefusedException(reason: AgentWorktreeRefusal.unknownAgent);
      }
      members = [agent];
    }
    return await _listingsOf(members: members, askingSessionId: caller.sessionId);
  }

  /// The tracked worktrees of [agentId], for the user's app, as
  /// [listWorktrees] lists them to an orchestrator; null when no member has
  /// that id.
  Future<SesoriAgentWorktreeList?> listForUser({required String agentId}) async {
    final agent = await _agents.agentIncludingRetired(agentId: agentId);
    if (agent == null) return null;
    return SesoriAgentWorktreeList(
      worktrees: [
        for (final AgentWorktreeListing(:worktree, :verdict) in await _listingsOf(
          members: [agent],
          askingSessionId: null,
        ))
          worktree.toShared(verdict: verdict),
      ],
    );
  }

  /// Removes [agentId]'s worktree [worktreeId] for the user now, under the
  /// full rule of the cleanup pass, its "agent is still working" check
  /// included, and never forced. Returns what happened, or null when
  /// [agentId] made no tracked worktree of that id. It lists nothing else, so
  /// GitHub lookups for other worktrees never delay the answer.
  Future<SesoriAgentWorktreeRemoval?> removeForUser({required String agentId, required String worktreeId}) async {
    final agent = await _agents.agentIncludingRetired(agentId: agentId);
    if (agent == null) return null;
    final worktree = (await _agentWorktrees.ofAgents(agentIds: [agent.id]))
        .where((it) => it.id == worktreeId)
        .firstOrNull;
    if (worktree == null) return null;
    final verdict = await cleanUp(worktree: worktree, agent: agent, checkLiveness: true);
    return SesoriAgentWorktreeRemoval(verdict: verdict.toShared());
  }

  Future<List<AgentWorktreeListing>> _listingsOf({
    required List<SesoriAgent> members,
    required String? askingSessionId,
  }) async {
    final membersById = {for (final member in members) member.id: member};
    return [
      for (final worktree in await _agentWorktrees.ofAgents(agentIds: membersById.keys.toList()))
        if (membersById[worktree.agentId] case final agent?)
          AgentWorktreeListing(
            worktree: worktree,
            agent: agent,
            verdict: await verdictOf(
              worktree: worktree,
              agent: agent,
              checkLiveness: true,
              askingSessionId: askingSessionId,
            ),
          ),
    ];
  }

  /// Removes the caller's own worktree at [path] now, under the cleanup
  /// rule without its "agent is still working" check, since the caller is
  /// the one working. Returns what happened: removed, forgotten, or kept and why.
  Future<AgentWorktreeVerdict> removeWorktree({required SesoriToolCaller caller, required String path}) async {
    final member = await _member(caller: caller);
    final worktree =
        (await _agentWorktrees.ofAgents(agentIds: [member.id])).where((it) => p.equals(it.path, path)).firstOrNull ??
        (throw const AgentWorktreeRefusedException(reason: AgentWorktreeRefusal.unknownWorktree));
    return await cleanUp(worktree: worktree, agent: member, checkLiveness: false);
  }

  /// Removes [worktree], made by [agent], when the cleanup rule lets it go,
  /// or only forgets it when its folder is gone, and returns the verdict
  /// that was acted on.
  Future<AgentWorktreeVerdict> cleanUp({
    required AgentWorktree worktree,
    required SesoriAgent agent,
    required bool checkLiveness,
  }) async {
    final verdict = await verdictOf(
      worktree: worktree,
      agent: agent,
      checkLiveness: checkLiveness,
      askingSessionId: null,
    );
    switch (verdict) {
      case AgentWorktreeKept():
        return verdict;
      case AgentWorktreeFolderGone():
        // Drops only this worktree's git registration; its result does not
        // matter, since the folder is gone either way.
        await _worktrees.removeAgentWorktree(
          projectPath: await _worktrees.resolveProjectPath(projectId: worktree.projectId),
          worktreePath: worktree.path,
        );
        await _agentWorktrees.forget(worktree: worktree);
        Log.i("Forgot worktree ${worktree.path} of ${agent.id}: its folder is gone");
        return verdict;
      case AgentWorktreeRemovable():
        // The agent may have resumed while GitHub was asked; non-forced
        // removal only checks git state, so its liveness is checked again.
        final current = await _agents.agentIncludingRetired(agentId: agent.id) ?? agent;
        final recheck = await _localVerdict(
          worktree: worktree,
          agent: current,
          checkLiveness: checkLiveness,
          askingSessionId: null,
        );
        if (recheck != null) return recheck;
        final removed = await _worktrees.removeAgentWorktree(
          projectPath: await _worktrees.resolveProjectPath(projectId: worktree.projectId),
          worktreePath: worktree.path,
        );
        if (!removed) {
          Log.w("git could not remove worktree ${worktree.path} of ${agent.id}; keeping it");
          return const AgentWorktreeKept(reason: AgentWorktreeKeepReason.removalFailed);
        }
        await _agentWorktrees.forget(worktree: worktree);
        Log.i("Removed worktree ${worktree.path} of ${agent.id} on ${worktree.branch}: its PR merged");
        return verdict;
    }
  }

  /// What the cleanup pass would do with [worktree], made by [agent], now.
  /// Without [checkLiveness], whether [agent] is still working counts for
  /// nothing. The turn of [askingSessionId] is the one asking, so it never
  /// counts as [agent] working: an agent listing its own worktrees sees what
  /// happens once that turn ends.
  Future<AgentWorktreeVerdict> verdictOf({
    required AgentWorktree worktree,
    required SesoriAgent agent,
    required bool checkLiveness,
    required String? askingSessionId,
  }) async {
    final local = await _localVerdict(
      worktree: worktree,
      agent: agent,
      checkLiveness: checkLiveness,
      askingSessionId: askingSessionId,
    );
    if (local != null) return local;
    final BranchPullRequest? pullRequest;
    try {
      pullRequest = await _agentWorktrees.pullRequestOf(worktree: worktree);
    } on BranchPullRequestUncheckedException {
      return const AgentWorktreeKept(reason: AgentWorktreeKeepReason.pullRequestUnchecked);
    }
    return _calculator.pullRequestVerdict(
      pullRequest: pullRequest,
      head: await _worktrees.headCommit(worktreePath: worktree.path),
    );
  }

  /// The verdict [worktree]'s local state settles now, or null when only
  /// its branch's pull request can.
  Future<AgentWorktreeVerdict?> _localVerdict({
    required AgentWorktree worktree,
    required SesoriAgent agent,
    required bool checkLiveness,
    required String? askingSessionId,
  }) async => _calculator.localVerdict(
    underRoot: _worktrees.isUnderWorktreesRoot(path: worktree.path),
    folderExists: _worktrees.worktreePathExists(worktreePath: worktree.path),
    otherAgentInside: await _otherAgentInside(worktree: worktree, agent: agent),
    agent: agent,
    runningTurn: agent.sessionId != askingSessionId && await _interruptions.hasRunningTurn(sessionId: agent.sessionId),
    items: await _work.itemsOf(sessionId: agent.sessionId),
    safety: await _worktrees.checkWorktreeSafety(worktreePath: worktree.path, baseCommit: null),
    hasOwnEnvFiles: await _worktrees.hasOwnEnvFiles(worktreePath: worktree.path),
    checkLiveness: checkLiveness,
  );

  /// Whether a roster member other than [agent], on any profile, has its
  /// session in [worktree], so removing it would strand that session. An
  /// agent moved to another profile still counts; only the answer leaves here.
  Future<bool> _otherAgentInside({required AgentWorktree worktree, required SesoriAgent agent}) async {
    for (final member in await _agents.activeMembers()) {
      if (member.id == agent.id) continue;
      final session = await _sessions.getStoredSession(sessionId: member.sessionId);
      if (session == null) continue;
      for (final folder in [session.directory, ?session.worktreePath]) {
        if (p.equals(folder, worktree.path) || p.isWithin(worktree.path, folder)) return true;
      }
    }
    return false;
  }

  Future<SesoriAgent> _member({required SesoriToolCaller caller}) async =>
      await _agents.agentForSession(sessionId: caller.sessionId) ??
      (throw const AgentWorktreeRefusedException(reason: AgentWorktreeRefusal.notSesori));

  /// The catalog project [member]'s session works in.
  Future<String> _projectOfMember({required SesoriAgent member}) async {
    final session =
        await _sessions.getStoredSession(sessionId: member.sessionId) ??
        (throw StateError("Session ${member.sessionId} of ${member.id} is not stored"));
    if (_projectIdentity.isScratchRoot(path: session.projectId)) {
      throw const AgentWorktreeRefusedException(reason: AgentWorktreeRefusal.projectless);
    }
    return session.projectId;
  }

  /// The catalog project of [folder], opened when it is not listed yet.
  Future<String> _projectOf({required String folder}) async {
    if (!p.isAbsolute(folder)) {
      throw const AgentWorktreeRefusedException(reason: AgentWorktreeRefusal.folderNotAbsolute);
    }
    return switch (await _projects.openProject(path: folder, gitAction: OpenProjectGitAction.openWithoutGit)) {
      OpenProjectSuccess(:final project) => project.id,
      OpenProjectDirectoryNotFound() => throw const AgentWorktreeRefusedException(
        reason: AgentWorktreeRefusal.folderNotFound,
      ),
      OpenProjectPathNotDirectory() => throw const AgentWorktreeRefusedException(
        reason: AgentWorktreeRefusal.folderNotDirectory,
      ),
      OpenProjectGitChoiceRequired() => throw StateError("Opening without Git never asks about Git"),
    };
  }
}
