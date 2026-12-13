import "dart:async" show TimeoutException;
import "dart:io" show FileSystemException, Platform;
import "dart:math" show max;

import "package:collection/collection.dart" show IterableExtension;
import "package:path/path.dart" as p;
import "package:sesori_bridge_foundation/sesori_bridge_foundation.dart" show ParallelLock, normalizeProjectDirectory;
import "package:sesori_plugin_interface/sesori_plugin_interface.dart" show Log;
import "package:sesori_shared/sesori_shared.dart" show Project, ProjectKind, ProjectSummary, ProjectTime;

import "../api/database/daos/projects_dao.dart";
import "../api/database/daos/session_dao.dart" show SessionDao, SessionUnseenRow;
import "../api/database/tables/projects_table.dart" show ProjectDto;
import "../api/filesystem_api.dart";
import "../api/git_cli_api.dart";
import "mappers/git_remote_identity_parser.dart";
import "mappers/project_catalog_mapper.dart";
import "models/project_activity.dart";
import "models/project_not_found_exception.dart";
import "project_catalog_identity_calculator.dart";
import "session_unseen_calculator.dart";

/// Owns the bridge's aggregate project catalog and local project operations.
class ProjectRepository({
  required final ProjectsDao _projectsDao,
  required final SessionDao _sessionDao,
  required final SessionUnseenCalculator _unseenCalculator,
  required final FilesystemApi _filesystemApi,
  required final GitCliApi _gitCliApi,
  required final ProjectCatalogIdentityCalculator _projectCatalogIdentityCalculator,
}) {
  static const GitRemoteIdentityParser _remoteIdentityParser = GitRemoteIdentityParser();
  static const ProjectCatalogMapper _projectCatalogMapper = ProjectCatalogMapper();
  static const int _maxConcurrentWorktreeInspections = 8;
  static const Duration _directoryProbeTimeout = Duration(seconds: 2);

  /// `ENOENT` on macOS and Linux, the only hosts that resolve links here.
  static const int _noSuchFileOrDirectory = 2;
  final ParallelLock _worktreeInspectionLock = ParallelLock(
    maxParallelOperations: _maxConcurrentWorktreeInspections,
  );

  Future<List<ProjectSummary>> getProjects() async {
    final rows = await _projectsDao.getCatalogProjects();
    final activeRootsById = await _sessionDao.getActiveRootUnseenRowsForProjects(
      projectIds: [for (final row in rows) row.projectId],
    );
    final directoryMissing = await Future.wait([for (final row in rows) _directoryMissing(row.path)]);
    return [
      for (final (index, row) in rows.indexed)
        _projectCatalogMapper.mapSummary(
          row: row,
          hasUnseenChanges: _anyUnseen(activeRootsById[row.projectId] ?? const []),
          directoryMissing: directoryMissing[index],
          // Keyed on the row's stable id rather than its path.
          kind: _projectCatalogIdentityCalculator.isScratchRoot(path: row.projectId)
              ? ProjectKind.scratch
              : ProjectKind.folder,
          sessionCount: activeRootsById[row.projectId]?.length ?? 0,
        ),
    ];
  }

  /// Every stored project, hidden ones included, with its display name. For
  /// redaction, which must know projects the UI no longer lists.
  Future<List<({String id, String path, String name})>> getAllStoredProjects() async {
    final rows = await _projectsDao.getAllProjects();
    return [
      for (final row in rows) (id: row.projectId, path: row.path, name: _projectCatalogMapper.name(row: row)),
    ];
  }

  /// Whether [projectId] has at least one non-archived session with unseen
  /// changes. Child activity remains owned by its root and does not contribute
  /// independently to the project aggregate.
  Future<bool> projectHasUnseenChanges({required String projectId}) async {
    final rowsByProject = await _sessionDao.getActiveRootUnseenRowsForProjects(projectIds: [projectId]);
    return _anyUnseen(rowsByProject[projectId] ?? const []);
  }

  bool _anyUnseen(List<SessionUnseenRow> rows) {
    for (final row in rows) {
      if (_unseenCalculator.isUnseen(
        activity: row.activityAt,
        userMessage: row.userMessageAt,
        seen: row.seenAt,
      )) {
        return true;
      }
    }
    return false;
  }

  Future<Project> getProject({required String projectId}) async {
    final row = await _projectsDao.getProject(projectId: projectId);
    if (row == null) {
      throw ProjectNotFoundException(projectId: projectId);
    }
    return _projectCatalogMapper.mapProject(
      row: row,
      hasUnseenChanges: await projectHasUnseenChanges(projectId: projectId),
      directoryMissing: false,
      supportsDedicatedWorktrees: await _inspectDedicatedWorktreeSupport(path: row.path),
    );
  }

  /// The name the app shows for [projectId], or null when it is not stored.
  Future<String?> getProjectName({required String projectId}) async {
    final row = await _projectsDao.getProject(projectId: projectId);
    return row == null ? null : _projectCatalogMapper.name(row: row);
  }

  /// Whether [projectId] is gone: no project is stored under it, or its folder
  /// no longer exists on disk.
  Future<bool> isProjectGone({required String projectId}) async {
    final row = await _projectsDao.getProject(projectId: projectId);
    return row == null || await _directoryMissing(row.path);
  }

  /// The folder of [projectId], or null when no project is stored under it.
  Future<String?> projectPath({required String projectId}) async =>
      (await _projectsDao.getProject(projectId: projectId))?.path;

  /// Resolves [path] locally, retaining any durable identity already recorded
  /// for the same canonical directory.
  ///
  /// A row stored under a spelling through a link, as imports did before they
  /// resolved links, is the same project: one under the spelling [path] gives,
  /// or one with the same folder name whose links resolve to the same folder.
  /// A row under the resolved spelling wins when both exist.
  Future<Project> resolveProjectOpenTarget({required String path}) async {
    final canonical = _canonicalProjectDirectory(path: path);
    final storedProjects = await _projectsDao.getAllProjects();
    final projectsByNormalizedPath = _projectCatalogIdentityCalculator.buildProjectsByNormalizedPath(
      projects: storedProjects,
    );
    final stored =
        _projectCatalogIdentityCalculator.calculate(
          projectsById: {for (final project in storedProjects) project.projectId: project},
          projectsByNormalizedPath: projectsByNormalizedPath,
          preferredProjectId: canonical,
          observedPath: canonical,
        ) ??
        projectsByNormalizedPath[normalizeProjectDirectory(directory: path)] ??
        await _storedUnderLinkSpelling(canonical: canonical, projectsByNormalizedPath: projectsByNormalizedPath);
    final base = p.basename(canonical);
    return Project(
      id: stored?.projectId ?? canonical,
      name: stored?.displayName ?? (base.isEmpty ? canonical : base),
      path: canonical,
      time: null,
      supportsDedicatedWorktrees: await _supportsDedicatedWorktrees(path: canonical),
      voiceGlossaryKey: null,
    );
  }

  /// Rechecks the opened project's canonical identity, merges [observedAt]
  /// monotonically with that row's activity, persists it, and unhides it in one
  /// transaction. A concurrent catalog import may have claimed
  /// the resolved project's path after [resolveProjectOpenTarget] took its snapshot.
  Future<
    ({
      ProjectTime committedActivity,
      Project committedProject,
      bool updatedAtAdvanced,
    })
  >
  persistOpenedProject({
    required Project target,
    required int observedAt,
  }) {
    return _projectsDao.transaction(() async {
      final storedProjects = await _projectsDao.getAllProjects();
      final existing = _projectCatalogIdentityCalculator.calculate(
        projectsById: {
          for (final project in storedProjects) project.projectId: project,
        },
        projectsByNormalizedPath: _projectCatalogIdentityCalculator.buildProjectsByNormalizedPath(
          projects: storedProjects,
        ),
        preferredProjectId: target.id,
        observedPath: target.path,
      );
      final committedProject = existing == null ? target : target.copyWith(id: existing.projectId);
      final currentActivity = _mapActivity(existing);
      final committedActivity = ProjectTime(
        created: currentActivity?.created ?? observedAt,
        updated: max(currentActivity?.updated ?? observedAt, observedAt),
      );
      await _projectsDao.recordOpenedProject(
        projectId: committedProject.id,
        path: committedProject.path,
        displayName: null,
        createdAt: committedActivity.created,
        updatedAt: committedActivity.updated,
      );
      return (
        committedActivity: committedActivity,
        committedProject: committedProject,
        updatedAtAdvanced: currentActivity == null || committedActivity.updated > currentActivity.updated,
      );
    });
  }

  Future<Project> mapOpenedProject({
    required Project project,
    required ProjectTime committedActivity,
  }) async {
    return project.copyWith(
      time: committedActivity,
      hasUnseenChanges: await projectHasUnseenChanges(projectId: project.id),
      directoryMissing: await _directoryMissing(project.path),
    );
  }

  Future<Project> renameProject({required String projectId, required String name}) async {
    final existing = await _projectsDao.getProject(projectId: projectId);
    if (existing == null) {
      throw ProjectNotFoundException(projectId: projectId);
    }
    final supportsDedicatedWorktrees = await _supportsDedicatedWorktrees(path: existing.path);
    await _projectsDao.setDisplayName(
      projectId: projectId,
      displayName: name,
      updatedAt: DateTime.now().millisecondsSinceEpoch,
    );
    final row = await _projectsDao.getProject(projectId: projectId);
    if (row == null) {
      throw ProjectNotFoundException(projectId: projectId);
    }
    return _projectCatalogMapper.mapProject(
      row: row,
      hasUnseenChanges: await projectHasUnseenChanges(projectId: projectId),
      directoryMissing: await _directoryMissing(row.path),
      supportsDedicatedWorktrees: supportsDedicatedWorktrees,
    );
  }

  Future<void> hideProject({required String projectId}) {
    return _projectsDao.hideProject(projectId: projectId);
  }

  Future<String?> getBaseBranch({required String projectId}) {
    return _projectsDao.getBaseBranch(projectId: projectId);
  }

  Future<void> setBaseBranch({required String projectId, required String? baseBranch}) {
    return _projectsDao.setBaseBranch(
      projectId: projectId,
      baseBranch: baseBranch,
    );
  }

  /// Forge identity — host plus `org/repo` slug — parsed from the project's
  /// git remote. Null when the project directory is unknown, is not a git
  /// repository, has no remotes, or its remote has no forge-style identity
  /// (e.g. a local filesystem remote) — absence is a legitimate state the
  /// client renders by omitting repository identity.
  Future<GitRemoteIdentity?> getRemoteIdentity({required String projectId}) async {
    final path = await _projectsDao.getResolvedPath(projectId: projectId);
    if (path == null) {
      return null;
    }
    final remoteUrl = await _gitCliApi.getRemoteUrl(projectPath: path);
    if (remoteUrl == null) {
      return null;
    }
    return _remoteIdentityParser.parse(remoteUrl: remoteUrl);
  }

  Future<StoredProjectActivity?> getStoredSessionActivity({required String sessionId}) async {
    final session = await _sessionDao.getSession(sessionId: sessionId);
    if (session == null) return null;
    final project = await _projectsDao.getProject(projectId: session.projectId);
    final activity = _mapActivity(project);
    if (activity == null) return null;
    return StoredProjectActivity(projectId: session.projectId, activity: activity);
  }

  Future<Map<String, ProjectTime>> getActivities({required Set<String> projectIds}) async {
    final timestamps = await _projectsDao.getActivityTimestamps(projectIds: projectIds);
    return {
      for (final entry in timestamps.entries)
        entry.key: ProjectTime(created: entry.value.createdAt, updated: entry.value.updatedAt),
    };
  }

  Future<void> writeActivity({required String projectId, required ProjectTime activity}) =>
      _projectsDao.setActivity(projectId: projectId, createdAt: activity.created, updatedAt: activity.updated);

  /// Probes asynchronously, bounded by [_directoryProbeTimeout], so a folder on
  /// a stalled network or removable drive cannot block the isolate or hold up
  /// the project list; an unanswered probe reads as present.
  Future<bool> _directoryMissing(String path) async {
    try {
      final exists = await _filesystemApi
          .directoryExistsAsync(path: path)
          .timeout(
            _directoryProbeTimeout,
            onTimeout: () {
              Log.w("ProjectRepository: probing whether $path exists timed out; treating as present");
              return true;
            },
          );
      return !exists;
    } on FileSystemException catch (error, stackTrace) {
      Log.w("ProjectRepository: could not determine whether $path exists; treating as present", error, stackTrace);
      return false;
    }
  }

  /// The stored row, lowest project id first, whose path has the same folder
  /// name as [canonical] and resolves to it through links. Only rows with that
  /// name are probed, so opening costs a probe or two rather than one per
  /// stored project; a probe that fails or stalls rules its row out. Probes
  /// run in id-ordered batches of [_maxConcurrentWorktreeInspections], and the
  /// first batch with a match ends the search.
  Future<ProjectDto?> _storedUnderLinkSpelling({
    required String canonical,
    required Map<String, ProjectDto> projectsByNormalizedPath,
  }) async {
    final name = p.basename(canonical);
    if (Platform.isWindows || name.isEmpty) return null;
    final candidates = [
      for (final MapEntry(key: storedPath, value: project) in projectsByNormalizedPath.entries)
        if (storedPath != canonical && p.basename(storedPath) == name) (path: storedPath, project: project),
    ]..sort((a, b) => a.project.projectId.compareTo(b.project.projectId));
    for (final batch in candidates.slices(_maxConcurrentWorktreeInspections)) {
      final resolved = await Future.wait([
        for (final candidate in batch) _resolvedOrNull(path: candidate.path),
      ]);
      for (final (index, candidate) in batch.indexed) {
        if (resolved[index] == canonical) return candidate.project;
      }
    }
    return null;
  }

  Future<String?> _resolvedOrNull({required String path}) async {
    try {
      final resolved = await _filesystemApi.resolveDirectoryPathAsync(path: path).timeout(_directoryProbeTimeout);
      return normalizeProjectDirectory(directory: resolved);
    } on FileSystemException catch (error, stackTrace) {
      // A stored folder that no longer resolves cannot be the one being
      // opened. One deleted since is expected; any other failure is worth a
      // warning.
      if (error.osError?.errorCode == _noSuchFileOrDirectory) {
        Log.d("ProjectRepository: stored folder $path no longer exists; not matching it to the opened folder");
      } else {
        Log.w("ProjectRepository: could not resolve links in stored folder $path", error, stackTrace);
      }
      return null;
    } on TimeoutException {
      Log.w("ProjectRepository: resolving links in $path timed out; not matching it to the opened folder");
      return null;
    }
  }

  /// [path] normalized and, on macOS and Linux, with its symbolic links
  /// resolved. Harnesses read their working directory back through `getcwd`,
  /// which resolves links there, so a folder opened through a link (`/tmp` is
  /// `/private/tmp` on macOS) must be stored the same way to match the
  /// sessions they report. Windows keeps a working directory as spelled, so
  /// the path stays as given there, as does a path whose links cannot be
  /// resolved.
  String _canonicalProjectDirectory({required String path}) {
    final normalized = normalizeProjectDirectory(directory: path);
    if (Platform.isWindows) return normalized;
    try {
      return normalizeProjectDirectory(directory: _filesystemApi.resolveDirectoryPath(path: normalized));
    } on FileSystemException catch (error, stackTrace) {
      Log.w("ProjectRepository: could not resolve links in $normalized; storing it as given", error, stackTrace);
      return normalized;
    }
  }

  Future<bool> _supportsDedicatedWorktrees({required String path}) async {
    try {
      return await _inspectDedicatedWorktreeSupport(path: path);
    } on Object catch (error, stackTrace) {
      Log.w("ProjectRepository: failed to inspect Git worktree support for $path", error, stackTrace);
      return false;
    }
  }

  Future<bool> _inspectDedicatedWorktreeSupport({required String path}) => _worktreeInspectionLock.use(
    operation: () async {
      if (!await _gitCliApi.isGitInitialized(projectPath: path)) return false;
      return await _gitCliApi.hasAtLeastOneCommit(projectPath: path);
    },
  );

  static ProjectTime? _mapActivity(ProjectDto? project) {
    if (project == null) return null;
    return ProjectTime(created: project.createdAt, updated: project.updatedAt);
  }
}
