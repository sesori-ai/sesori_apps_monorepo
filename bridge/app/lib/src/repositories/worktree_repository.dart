import "dart:async";
import "dart:convert";
import "dart:io";

import "package:crypto/crypto.dart";
import "package:path/path.dart" as p;
import "package:sesori_plugin_interface/sesori_plugin_interface.dart" show Log;

import "../api/database/daos/projects_dao.dart";
import "../api/filesystem_api.dart";
import "../api/git_cli_api.dart";
import "../runtime/plugin_runtime.dart";
import "models/project_not_found_exception.dart";
import "models/worktree_types.dart";

class WorktreeRepository({
  required final String _worktreesDirectory,
  required final ProjectsDao _projectsDao,
  required final FilesystemApi _filesystemApi,
  required final GitCliApi _gitApi,
  required final PluginRuntime _runtime,
}) {
  /// The last operation holding each worktree path.
  final Map<String, Future<void>> _heldPaths = {};

  /// Runs [body] while no other caller of this holds [worktreePath], so a
  /// worktree is never removed while a session is being started in it.
  Future<T> holdPath<T>({required String worktreePath, required Future<T> Function() body}) async {
    final previous = _heldPaths[worktreePath];
    final released = Completer<void>();
    _heldPaths[worktreePath] = released.future;
    try {
      await previous;
      return await body();
    } finally {
      released.complete();
      if (identical(_heldPaths[worktreePath], released.future)) unawaited(_heldPaths.remove(worktreePath));
    }
  }

  Future<bool> isGitInitialized({required String projectPath}) {
    return _gitApi.isGitInitialized(projectPath: projectPath);
  }

  Future<bool> isInsideGitWorkTree({required String projectPath}) {
    return _gitApi.isInsideGitWorkTree(projectPath: projectPath);
  }

  Future<bool> initRepository({required String path}) {
    return _gitApi.initRepository(path: path);
  }

  Future<bool> stageAll({required String projectPath}) {
    return _gitApi.stageAll(projectPath: projectPath);
  }

  Future<bool> commitAll({required String projectPath, required String message}) {
    return _gitApi.commitAll(projectPath: projectPath, message: message);
  }

  Future<bool> hasAtLeastOneCommit({required String projectPath}) {
    return _gitApi.hasAtLeastOneCommit(projectPath: projectPath);
  }

  Future<bool> createWorktree({
    required String projectPath,
    required String worktreePath,
    required String startPoint,
  }) {
    return _gitApi.createWorktree(
      projectPath: projectPath,
      worktreePath: worktreePath,
      startPoint: startPoint,
    );
  }

  bool worktreePathExists({required String worktreePath}) =>
      _filesystemApi.entityType(path: worktreePath) != FileSystemEntityType.notFound;

  /// Whether a worktree of the repository at [projectPath] is checked out at
  /// [worktreePath], rather than nothing, some other folder, or a checkout of
  /// another repository.
  Future<bool> worktreeExists({required String projectPath, required String worktreePath}) async {
    if (_filesystemApi.entityType(path: worktreePath) != FileSystemEntityType.directory) return false;
    if (!await _gitApi.isWorkTreeRoot(path: worktreePath)) return false;
    final commonDir = await _gitApi.readGitCommonDir(path: worktreePath);
    return commonDir != null && commonDir == await _gitApi.readGitCommonDir(path: projectPath);
  }

  /// Keeps where the worktree at [worktreePath] stands before it is removed:
  /// pins its HEAD commit under a bridge-owned ref, so garbage collection
  /// keeps detached work, and returns the branch it is on, or null for a
  /// detached HEAD. Uncommitted changes are not kept.
  Future<String?> keepWorktreeHead({required String projectPath, required String worktreePath}) async {
    final commit = await _gitApi.resolveCommit(projectPath: worktreePath, ref: "HEAD");
    if (commit == null) {
      throw StateError("worktree $worktreePath has no HEAD commit");
    }
    await _gitApi.updateRef(
      projectPath: projectPath,
      ref: _headRef(worktreePath: worktreePath),
      commit: commit,
    );
    return await _gitApi.readHeadBranch(worktreePath: worktreePath);
  }

  /// The commit the worktree at [worktreePath] has checked out, or null.
  Future<String?> headCommit({required String worktreePath}) =>
      _gitApi.resolveCommit(projectPath: worktreePath, ref: "HEAD");

  /// The HEAD commit [keepWorktreeHead] holds for [worktreePath], or null.
  Future<String?> keptWorktreeHead({required String projectPath, required String worktreePath}) =>
      _gitApi.resolveCommit(
        projectPath: projectPath,
        ref: _headRef(worktreePath: worktreePath),
      );

  /// Drops what [keepWorktreeHead] kept, once no session names the worktree.
  Future<void> releaseWorktreeHead({required String projectPath, required String worktreePath}) {
    return _gitApi.deleteRef(
      projectPath: projectPath,
      ref: _headRef(worktreePath: worktreePath),
    );
  }

  /// Clears git's registrations of worktrees whose folders are gone, which
  /// it would otherwise refuse to add again at that path or on that branch.
  Future<void> pruneWorktrees({required String projectPath}) => _gitApi.pruneWorktrees(projectPath: projectPath);

  Future<bool> branchExists({required String projectPath, required String branchName}) =>
      _gitApi.branchExists(projectPath: projectPath, branchName: branchName);

  /// Whether the last fetch saw [branchName] on origin.
  Future<bool> originHasBranch({required String projectPath, required String branchName}) async =>
      await _gitApi.resolveCommit(projectPath: projectPath, ref: "refs/remotes/origin/$branchName") != null;

  Future<bool> addWorktreeOnBranch({
    required String projectPath,
    required String worktreePath,
    required String branchName,
  }) => _gitApi.addWorktreeOnBranch(projectPath: projectPath, worktreePath: worktreePath, branchName: branchName);

  Future<bool> addWorktreeOnNewBranch({
    required String projectPath,
    required String worktreePath,
    required String branchName,
    required String startPoint,
  }) => _gitApi.addWorktreeOnNewBranch(
    projectPath: projectPath,
    worktreePath: worktreePath,
    branchName: branchName,
    startPoint: startPoint,
  );

  /// The bridge-owned ref that pins a removed worktree's HEAD. Keyed by path,
  /// so every session that shares the worktree finds it.
  static String _headRef({required String worktreePath}) =>
      "refs/sesori/worktrees/${sha256.convert(utf8.encode(worktreePath)).toString().substring(0, 16)}";

  /// The live directory for [projectId] — where git operations for the
  /// project must run. Unknown ids are rejected: an id is not a directory.
  Future<String> resolveProjectPath({required String projectId}) async {
    final path = await _projectsDao.getResolvedPath(projectId: projectId);
    if (path == null) {
      throw ProjectNotFoundException(projectId: projectId);
    }
    return path;
  }

  /// Resolves the branch and commit that new worktrees should be based on.
  ///
  /// [projectId] keys the stored base-branch override; [projectPath] is the
  /// live directory the git queries run in. They differ once a project's
  /// folder has moved since it was first opened.
  Future<({String baseBranch, String baseCommit, String startPoint})?> resolveBaseBranchAndCommit({
    required String projectId,
    required String projectPath,
    required bool refreshOrigin,
  }) async {
    try {
      final storedBranch = await _projectsDao.getBaseBranch(projectId: projectId);
      final baseBranch = await _resolveBaseBranch(
        projectPath: projectPath,
        storedBranch: storedBranch,
      );

      if (refreshOrigin) {
        try {
          await _gitApi.fetchOriginBranch(
            projectPath: projectPath,
            branchName: baseBranch,
          );
        } on ProcessException catch (error, stackTrace) {
          Log.w(
            "[WorktreeRepository] failed to refresh origin/$baseBranch; using existing refs",
            error,
            stackTrace,
          );
        } on TimeoutException catch (error, stackTrace) {
          Log.w(
            "[WorktreeRepository] failed to refresh origin/$baseBranch; using existing refs",
            error,
            stackTrace,
          );
        }
      }

      final localCommit = await _gitApi.resolveCommit(
        projectPath: projectPath,
        ref: baseBranch,
      );
      if (localCommit == null) {
        return null;
      }

      final startPointResult = await _gitApi.resolveStartPointForBranch(
        projectPath: projectPath,
        baseBranch: baseBranch,
        localCommit: localCommit,
      );

      return (
        baseBranch: startPointResult.ref,
        baseCommit: startPointResult.commit,
        startPoint: startPointResult.ref,
      );
    } on Object catch (error) {
      Log.w("[WorktreeRepository] failed to resolve base branch/commit for $projectPath", error);
      return null;
    }
  }

  Future<WorktreeSafetyResult> checkWorktreeSafety({
    required String worktreePath,
    required String? baseCommit,
  }) async {
    final snapshot = await _gitApi.inspectWorktreeSafety(
      worktreePath: worktreePath,
      baseCommit: baseCommit,
    );

    if (!snapshot.worktreeExists) {
      return WorktreeSafe();
    }

    final issues = <SafetyIssue>[];
    if (snapshot.hasUnstagedChanges) {
      issues.add(UnstagedChanges());
    }
    if (snapshot.hasCommitsOnNoBranch) {
      issues.add(CommitsOnNoBranch());
    }
    if (issues.isEmpty) {
      return WorktreeSafe();
    }
    return WorktreeUnsafe(issues: issues);
  }

  /// Whether the worktree at [worktreePath] holds an ignored `.env`-like file
  /// that its main checkout lacks or has with other content. Git lets such a
  /// worktree go without a word, and nothing can build or download the file
  /// again. Contents are only compared, never logged.
  Future<bool> hasOwnEnvFiles({required String worktreePath}) async {
    if (!_filesystemApi.directoryExists(path: worktreePath)) return false;
    final envFiles = [
      for (final path in await _gitApi.listIgnoredPaths(worktreePath: worktreePath))
        if (p.posix.basename(path) case final name
            when !path.endsWith("/") && (name.startsWith(".env") || name.endsWith(".env")))
          path,
    ];
    if (envFiles.isEmpty) return false;
    final commonDir = await _gitApi.readGitCommonDir(path: worktreePath);
    if (commonDir == null) return true;
    for (final path in envFiles) {
      try {
        final isCopy = await _filesystemApi.haveSameContent(
          path: p.join(worktreePath, path),
          otherPath: p.join(p.dirname(commonDir), path),
        );
        if (!isCopy) return true;
      } on FileSystemException catch (error, stackTrace) {
        Log.w("[WorktreeRepository] could not compare an env file of $worktreePath; keeping it", error, stackTrace);
        return true;
      }
    }
    return false;
  }

  Future<bool> removeWorktree({
    required String pluginId,
    required String projectPath,
    required String worktreePath,
    required bool force,
  }) async {
    await _gitApi.pruneWorktrees(
      projectPath: projectPath,
    );
    final removed = await _gitApi.removeWorktree(
      projectPath: projectPath,
      worktreePath: worktreePath,
      force: force,
    );

    if (removed) {
      // The backend resolves the workspace by directory, so it gets the live
      // project path — the same root the worktree was just removed under.
      _runtime
          .useIfActive(
            pluginId: pluginId,
            operation: _WorktreeOperation.deleteWorkspace,
            body: (plugin, _) => plugin.deleteWorkspace(
              projectId: projectPath,
              worktreePath: worktreePath,
            ),
          )
          .catchError((Object error, StackTrace stackTrace) {
            Log.w("[Plugin] deleteWorkspace failed", error, stackTrace);
          })
          .ignore();
    }

    return removed;
  }

  /// Deletes what a stopped turn wrote back to [worktreePath] after git removed
  /// the worktree there.
  Future<void> deleteLeftoverFolder({required String worktreePath}) =>
      _filesystemApi.deleteDirectoryRecursivelyAsync(path: worktreePath);

  /// Removes the agent worktree at [worktreePath] without force, so git
  /// refuses a dirty one. A worktree whose folder is gone loses only its own
  /// registration: unlike [removeWorktree], this never runs a repo-wide
  /// `git worktree prune`, which would also drop unrelated worktrees, such as
  /// one on an unmounted drive.
  Future<bool> removeAgentWorktree({required String projectPath, required String worktreePath}) =>
      _gitApi.removeWorktree(projectPath: projectPath, worktreePath: worktreePath, force: false);

  /// Where the worktree named [slug] for [projectPath] lives:
  /// `<worktrees root>/<project folder>-<path hash>/<slug>`. The folder name
  /// keeps paths readable; the hash keeps same-named projects apart.
  String worktreePathFor({required String projectPath, required String slug}) {
    final pathHash = sha256.convert(utf8.encode(projectPath)).toString().substring(0, 8);
    return p.join(_worktreesDirectory, "${p.basename(projectPath)}-$pathHash", slug);
  }

  /// Whether [path] is under the bridge's worktrees root.
  bool isUnderWorktreesRoot({required String path}) => p.isWithin(_worktreesDirectory, path);

  /// Whether [worktreePath] is a bridge-owned location the bridge may delete.
  /// Any folder under the root qualifies, so a worktree created before its
  /// project moved stays removable.
  bool isValidWorktreePath({required String projectPath, required String worktreePath}) {
    if (isUnderWorktreesRoot(path: worktreePath)) return true;
    // COMPATIBILITY 2026-10-17 (v1.9.2): released bridges created worktrees
    // inside the project under `.worktrees/`. Remove this branch once no
    // supported bridge can still hold a session in such a worktree.
    return p.isWithin(p.join(projectPath, ".worktrees"), worktreePath);
  }

  Future<String> _resolveBaseBranch({
    required String projectPath,
    required String? storedBranch,
  }) async {
    if (storedBranch != null && await _gitApi.branchExists(projectPath: projectPath, branchName: storedBranch)) {
      return storedBranch;
    }
    return await _gitApi.resolveDefaultBranch(projectPath: projectPath);
  }
}

enum _WorktreeOperation() {
  deleteWorkspace,
}
