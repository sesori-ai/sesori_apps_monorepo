import "dart:async";
import "dart:collection";
import "dart:io" show Directory, FileSystemException, Platform;
import "dart:math";

import "package:clock/clock.dart";
import "package:path/path.dart" as p;
import "package:sesori_bridge_foundation/sesori_bridge_foundation.dart"
    show normalizeProjectDirectory, resolveUserHomeDirectory;
import "package:sesori_plugin_interface/sesori_plugin_interface.dart";
import "package:sesori_shared/sesori_shared.dart";

import "../api/database/daos/catalog_hydrations_dao.dart";
import "../api/database/daos/projects_dao.dart";
import "../api/database/daos/scheduled_task_dao.dart";
import "../api/database/daos/session_dao.dart";
import "../api/database/daos/session_options_cache_dao.dart";
import "../api/database/database.dart";
import "../api/database/tables/catalog_hydrations_table.dart";
import "../api/database/tables/projects_table.dart";
import "../api/database/tables/session_table.dart";
import "../api/filesystem_api.dart";
import "../runtime/plugin_runtime.dart";
import "home_folder_access_repository.dart";
import "models/catalog_import_control.dart";
import "project_catalog_identity_calculator.dart";
import "random_hex_id.dart";

/// Backend-owned activity for one session, as reported by the backend itself.
///
/// Deliberately separate from the catalog `updatedAt`, which bridge-local
/// writes such as a rename also move — comparing against that would mark the
/// history store stale after an ordinary rename and cold-start the backend.
typedef SessionBackendActivity = ({String sessionId, int activityAt});

class CatalogImportRepository({
  required final PluginRuntime _runtime,
  required final ProjectsDao _projectsDao,
  required final SessionDao _sessionDao,
  required final CatalogHydrationsDao _catalogHydrationsDao,
  required final SessionOptionsCacheDao _sessionOptionsCacheDao,
  required final ScheduledTaskDao _scheduledTaskDao,
  required final ProjectCatalogIdentityCalculator _projectCatalogIdentityCalculator,
  required final FilesystemApi _filesystemApi,
  required final HomeFolderAccessRepository _homeAccess,
}) {
  /// Invalidates every durable hydration marker written by an earlier version.
  ///
  /// The marker at a given version means "this plugin's catalog was fully
  /// hydrated once", and an automatic import short-circuits whenever one
  /// exists. Bumped to 2 for issue #961: markers written before v1.8.0 can
  /// describe a catalog produced by superseded discovery, and the marker was
  /// the only thing preventing a corrected import from ever running. Bumping
  /// re-hydrates each plugin exactly once; the merge is non-destructive and
  /// tombstoned sessions stay deleted.
  ///
  /// Bumped to 3 so that every plugin's next start imports once more, and
  /// imports until a marker at this version is recorded also merge projects
  /// that imports before link resolution stored once per spelling of one
  /// folder (see [_mergeSplitProjects]).
  static const int projectionVersion = 3;
  static const int _responsivenessBatchSize = 512;
  static const Duration _walkProgressInterval = Duration(milliseconds: 250);
  static const Duration _pathResolutionTimeout = Duration(seconds: 2);

  /// `ENOENT` on macOS and Linux, the only hosts that resolve links here.
  static const int _noSuchFileOrDirectory = 2;
  static final Random _secureRandom = Random.secure();

  final String? _normalizedUserHomeDirectory = _resolveNormalizedUserHomeDirectory();

  /// Temporary folders under every spelling a harness may report: macOS
  /// links `/tmp` to `/private/tmp` and the system temporary folder below
  /// `/var` to `/private/var`.
  late final List<String> _temporaryDirectories = _resolveTemporaryDirectories();
  final StreamController<List<SessionBackendActivity>> _backendActivityController =
      StreamController<List<SessionBackendActivity>>.broadcast(sync: true);

  /// Backend activity observed by an import, published after the catalog is
  /// committed. Consumers use it to notice sessions advanced outside Sesori.
  Stream<List<SessionBackendActivity>> get backendActivity => _backendActivityController.stream;

  Set<String> get eligiblePluginIds => _runtime.eligiblePluginIds;
  Set<String> get importEligiblePluginIds => _runtime.startAllowedPluginIds;

  void _publishBackendActivity({required List<SessionBackendActivity> activity}) {
    if (activity.isEmpty || _backendActivityController.isClosed) return;
    _backendActivityController.add(List<SessionBackendActivity>.unmodifiable(activity));
  }

  Future<void> dispose() => _backendActivityController.close();

  Future<CatalogHydrationDto?> getHydrationCompletion({required String pluginId}) {
    return _catalogHydrationsDao.getCompletion(
      pluginId: pluginId,
      projectionVersion: projectionVersion,
    );
  }

  /// [keepsStoredModel] names the sessions whose stored agent and model the
  /// backend's own selection must not replace: the orchestrator's and agents'.
  Stream<CatalogImportProgress> importCatalog({
    required String pluginId,
    required CatalogImportControl control,
    required bool Function({required String sessionId}) keepsStoredModel,
  }) async* {
    final publicationFinished = Completer<void>();
    ({int projectsImported, int sessionsImported, CatalogImportNewItems newItems, int completedAt})? result;
    var cancelledEmitted = false;
    yield CatalogImportProgress.enumerating(
      pluginId: pluginId,
      projectsSeen: 0,
      sessionsSeen: 0,
    );
    if (control.isCancelled) {
      yield CatalogImportProgress.cancelled(pluginId: pluginId);
      return;
    }
    try {
      await for (final event in _runtime.useCatalogImportStream<Object>(
        pluginId: pluginId,
        operation: _CatalogOperation.importCatalog,
        cancellation: control,
        body: (source) => _enumerateCatalog(
          pluginId: pluginId,
          source: source,
          publicationFinished: publicationFinished.future,
        ),
      )) {
        switch (event) {
          case final CatalogImportProgress progress:
            if (progress is CatalogImportCancelled) cancelledEmitted = true;
            yield progress;
          case final _CatalogImportObservation ready:
            try {
              yield CatalogImportProgress.committing(
                pluginId: pluginId,
                projectsSeen: ready.observedProjects.length,
                sessionsSeen: ready.sessionsSeen,
              );
              if (ready.cancellation.isCancelled) {
                cancelledEmitted = true;
                yield CatalogImportProgress.cancelled(pluginId: pluginId);
              } else {
                result = await _publishCatalog(
                  observation: ready,
                  control: control,
                  keepsStoredModel: keepsStoredModel,
                );
              }
            } finally {
              if (!publicationFinished.isCompleted) publicationFinished.complete();
            }
        }
      }
    } finally {
      if (!publicationFinished.isCompleted) publicationFinished.complete();
    }
    final completed = result;
    if (completed == null) {
      if (!cancelledEmitted) yield CatalogImportProgress.cancelled(pluginId: pluginId);
      return;
    }
    yield CatalogImportProgress.completed(
      pluginId: pluginId,
      projectsImported: completed.projectsImported,
      sessionsImported: completed.sessionsImported,
      newItems: completed.newItems,
      completedAt: completed.completedAt,
    );
  }

  Stream<Object> _enumerateCatalog({
    required String pluginId,
    required PluginCatalogImportSource source,
    required Future<void> publicationFinished,
  }) async* {
    final importStartedAt = DateTime.now().millisecondsSinceEpoch;
    final observedProjects = <String, _ObservedProject>{};
    final observedSessions = <String, _ObservedSession>{};
    // Each reported project folder's spelling with links resolved, for this
    // import only, so a link retargeted later is followed next time.
    final resolvedPaths = <String, String>{};
    final cancellation = source.cancellation;
    var derivedProjectPathsByBackendId = const <String, String>{};
    String? derivedLaunchDirectory;

    if (cancellation.isCancelled) {
      yield CatalogImportProgress.cancelled(pluginId: pluginId);
      return;
    }

    final BridgePluginApi? plugin;
    switch (source) {
      case PluginCatalogImportSnapshotSource(:final snapshot):
        plugin = null;
        final observed = await _observeSnapshot(
          snapshot: snapshot,
          cancellation: cancellation,
          observedProjects: observedProjects,
          observedSessions: observedSessions,
          resolvedPaths: resolvedPaths,
        );
        if (!observed) {
          yield CatalogImportProgress.cancelled(pluginId: pluginId);
          return;
        }
        yield CatalogImportProgress.enumerating(
          pluginId: pluginId,
          projectsSeen: observedProjects.length,
          sessionsSeen: observedSessions.length,
        );
      case PluginCatalogImportLiveSource(:final api):
        plugin = api;
        switch (api) {
          case NativeProjectsPluginApi():
            final plugin = api;
            final liveSnapshot = await _readLiveCatalogSnapshot(
              pluginId: pluginId,
              plugin: plugin,
              cancellation: cancellation,
            );
            if (cancellation.isCancelled) {
              yield CatalogImportProgress.cancelled(pluginId: pluginId);
              return;
            }
            if (liveSnapshot case PluginCatalogSnapshotAvailable(:final snapshot)) {
              final observed = await _observeSnapshot(
                snapshot: snapshot,
                cancellation: cancellation,
                observedProjects: observedProjects,
                observedSessions: observedSessions,
                resolvedPaths: resolvedPaths,
              );
              if (!observed) {
                yield CatalogImportProgress.cancelled(pluginId: pluginId);
                return;
              }
              yield CatalogImportProgress.enumerating(
                pluginId: pluginId,
                projectsSeen: observedProjects.length,
                sessionsSeen: observedSessions.length,
              );
              break;
            }

            // No bulk listing: walk the projects and each parent's children.
            final projects = await plugin.getProjects();
            if (cancellation.isCancelled) {
              yield CatalogImportProgress.cancelled(pluginId: pluginId);
              return;
            }
            await _resolveProjectPaths(
              resolvedPaths: resolvedPaths,
              directories: [for (final project in projects) project.directory],
            );
            if (cancellation.isCancelled) {
              yield CatalogImportProgress.cancelled(pluginId: pluginId);
              return;
            }
            for (final project in projects) {
              final path = _reportedProjectPath(resolvedPaths: resolvedPaths, directory: project.directory);
              _mergeObservedProject(
                observations: observedProjects,
                observed: _ObservedProject(
                  preferredId: project.id,
                  path: path.resolved,
                  reportedPaths: {path.reported},
                  displayName: _usefulText(project.name),
                  createdAt: project.activity?.createdAt,
                  updatedAt: project.activity?.updatedAt,
                ),
              );
            }
            yield CatalogImportProgress.enumerating(
              pluginId: pluginId,
              projectsSeen: observedProjects.length,
              sessionsSeen: observedSessions.length,
            );

            // The walk calls the backend once per parent, so unthrottled it
            // would send about one progress event per session. The project
            // count is fixed by now; only the session count can change.
            final sinceProgress = clock.stopwatch()..start();
            var progressedSessions = observedSessions.length;
            bool progressDue() {
              if (observedSessions.length == progressedSessions || sinceProgress.elapsed < _walkProgressInterval) {
                return false;
              }
              progressedSessions = observedSessions.length;
              sinceProgress.reset();
              return true;
            }

            for (final project in projects) {
              if (cancellation.isCancelled) {
                yield CatalogImportProgress.cancelled(pluginId: pluginId);
                return;
              }
              final projectPath = _reportedProjectPath(resolvedPaths: resolvedPaths, directory: project.directory);
              // The backend knows the project by the spelling it reported.
              final roots = await plugin.getSessions(projectId: projectPath.reported);
              if (cancellation.isCancelled) {
                yield CatalogImportProgress.cancelled(pluginId: pluginId);
                return;
              }
              final pendingChildren = Queue<PluginSession>();
              for (final session in roots) {
                _recordObservedSession(
                  observations: observedSessions,
                  observation: _ObservedSession(
                    session: session,
                    rootProjectPath: projectPath.resolved,
                    selection: null,
                  ),
                );
                pendingChildren.add(session);
                if (observedSessions.length % _responsivenessBatchSize == 0) {
                  await Future<void>.delayed(Duration.zero);
                }
              }
              if (progressDue()) {
                yield CatalogImportProgress.enumerating(
                  pluginId: pluginId,
                  projectsSeen: observedProjects.length,
                  sessionsSeen: observedSessions.length,
                );
              }

              final expanded = <String>{};
              while (pendingChildren.isNotEmpty) {
                final parent = pendingChildren.removeFirst();
                if (!expanded.add(parent.id)) continue;
                if (cancellation.isCancelled) {
                  yield CatalogImportProgress.cancelled(pluginId: pluginId);
                  return;
                }
                final children = await plugin.getChildSessions(parent.id);
                if (cancellation.isCancelled) {
                  yield CatalogImportProgress.cancelled(pluginId: pluginId);
                  return;
                }
                for (final child in children) {
                  final observedChild = child.copyWith(parentID: parent.id);
                  _recordObservedSession(
                    observations: observedSessions,
                    observation: _ObservedSession(session: observedChild, rootProjectPath: null, selection: null),
                  );
                  pendingChildren.add(observedChild);
                }
                if (progressDue()) {
                  yield CatalogImportProgress.enumerating(
                    pluginId: pluginId,
                    projectsSeen: observedProjects.length,
                    sessionsSeen: observedSessions.length,
                  );
                }
              }
            }
          case BridgeDerivedProjectsPluginApi():
            final plugin = api;
            final storedProjects = await _projectsDao.getAllProjects();
            if (cancellation.isCancelled) {
              yield CatalogImportProgress.cancelled(pluginId: pluginId);
              return;
            }
            final storedSessionPaths = await _sessionDao.getSessionProjectPaths(pluginId: pluginId);
            if (cancellation.isCancelled) {
              yield CatalogImportProgress.cancelled(pluginId: pluginId);
              return;
            }
            final launchDirectory = _normalizeRequiredPath(plugin.launchDirectory);
            derivedProjectPathsByBackendId = {
              for (final row in storedSessionPaths) row.backendSessionId: _normalizeRequiredPath(row.projectPath),
            };
            final knownDirectories = <String>{
              launchDirectory,
              for (final project in storedProjects) _normalizeRequiredPath(project.path),
              for (final row in storedSessionPaths) _normalizeRequiredPath(row.projectPath),
              for (final row in storedSessionPaths)
                if (_usefulText(row.worktreePath) case final worktreePath?) _normalizeRequiredPath(worktreePath),
              for (final row in storedSessionPaths)
                if (_projectCatalogIdentityCalculator.isWithinScratch(path: row.directory))
                  _normalizeRequiredPath(row.directory),
            };
            final sessions = await plugin.listAllSessions(knownDirectories: knownDirectories);
            if (cancellation.isCancelled) {
              yield CatalogImportProgress.cancelled(pluginId: pluginId);
              return;
            }
            await _resolveProjectPaths(
              resolvedPaths: resolvedPaths,
              directories: [
                launchDirectory,
                for (final session in sessions)
                  if (session.parentID == null) session.directory,
              ],
            );
            if (cancellation.isCancelled) {
              yield CatalogImportProgress.cancelled(pluginId: pluginId);
              return;
            }
            final launchPath = _reportedProjectPath(resolvedPaths: resolvedPaths, directory: launchDirectory);
            derivedLaunchDirectory = launchPath.resolved;
            _mergeObservedProject(
              observations: observedProjects,
              observed: _ObservedProject(
                preferredId: launchPath.resolved,
                path: launchPath.resolved,
                reportedPaths: {launchPath.reported},
                displayName: null,
                createdAt: null,
                updatedAt: null,
              ),
            );
            for (final session in sessions) {
              _recordObservedSession(
                observations: observedSessions,
                observation: _ObservedSession(
                  session: session,
                  rootProjectPath: session.parentID == null
                      ? _reportedProjectPath(resolvedPaths: resolvedPaths, directory: session.directory).resolved
                      : null,
                  selection: null,
                ),
              );
              if (observedSessions.length % _responsivenessBatchSize == 0) {
                await Future<void>.delayed(Duration.zero);
              }
            }
            yield CatalogImportProgress.enumerating(
              pluginId: pluginId,
              projectsSeen: observedProjects.length,
              sessionsSeen: observedSessions.length,
            );
        }
    }

    // Reject malformed ancestry before publication work starts. Tombstones are
    // re-read and applied with the same validation inside the transaction.
    final ancestryValidated = _validOrderedSessions(
      observedSessions: observedSessions,
      omittedBackendIds: const {},
    );
    if (plugin is BridgeDerivedProjectsPluginApi) {
      for (final observation in ancestryValidated) {
        if (observation.session.parentID != null) continue;
        final projectPath = switch (derivedProjectPathsByBackendId[observation.session.id]) {
          final storedPath? => _storedProjectPath(storedPath),
          null => _reportedProjectPath(resolvedPaths: resolvedPaths, directory: observation.session.directory),
        };
        final time = observation.session.time;
        observation.rootProjectPath = projectPath.resolved;
        _mergeObservedProject(
          observations: observedProjects,
          observed: _ObservedProject(
            preferredId: projectPath.resolved,
            path: projectPath.resolved,
            reportedPaths: {projectPath.reported},
            displayName: null,
            createdAt: time?.created,
            updatedAt: time?.updated,
          ),
        );
      }
    }
    yield CatalogImportProgress.enumerating(
      pluginId: pluginId,
      projectsSeen: observedProjects.length,
      sessionsSeen: ancestryValidated.length,
    );

    yield _CatalogImportObservation(
      pluginId: pluginId,
      authority: source.authority,
      cancellation: cancellation,
      projectOwnership: switch (plugin) {
        NativeProjectsPluginApi() => PluginProjectOwnership.native,
        BridgeDerivedProjectsPluginApi() => PluginProjectOwnership.bridgeDerived,
        null => PluginProjectOwnership.native,
      },
      importStartedAt: importStartedAt,
      observedProjects: observedProjects,
      observedSessions: observedSessions,
      derivedLaunchDirectory: derivedLaunchDirectory,
      resolvedPaths: resolvedPaths,
      sessionsSeen: ancestryValidated.length,
    );
    await publicationFinished;
  }

  /// The plugin's bulk listing, or Unavailable when it has none or it fails.
  Future<PluginCatalogSnapshotResult> _readLiveCatalogSnapshot({
    required String pluginId,
    required NativeProjectsPluginApi plugin,
    required PluginCatalogCancellationSignal cancellation,
  }) async {
    try {
      return await plugin.readCatalogSnapshot(cancellation: cancellation);
    } on Object catch (error, stackTrace) {
      if (!cancellation.isCancelled) {
        Log.w('Plugin "$pluginId" catalog snapshot failed; walking its projects instead', error, stackTrace);
      }
      return const PluginCatalogSnapshotUnavailable();
    }
  }

  /// Records every project family of [snapshot]. Returns false when cancelled.
  Future<bool> _observeSnapshot({
    required PluginCatalogSnapshot snapshot,
    required PluginCatalogCancellationSignal cancellation,
    required Map<String, _ObservedProject> observedProjects,
    required Map<String, _ObservedSession> observedSessions,
    required Map<String, String> resolvedPaths,
  }) async {
    await _resolveProjectPaths(
      resolvedPaths: resolvedPaths,
      directories: [for (final family in snapshot.projects) family.project.directory],
    );
    if (cancellation.isCancelled) return false;
    for (final family in snapshot.projects) {
      final project = family.project;
      final path = _reportedProjectPath(resolvedPaths: resolvedPaths, directory: project.directory);
      final projectPath = path.resolved;
      _mergeObservedProject(
        observations: observedProjects,
        observed: _ObservedProject(
          preferredId: project.id,
          path: projectPath,
          reportedPaths: {path.reported},
          displayName: _usefulText(project.name),
          createdAt: project.activity?.createdAt,
          updatedAt: project.activity?.updatedAt,
        ),
      );
      for (final session in family.sessions) {
        _recordObservedSession(
          observations: observedSessions,
          observation: _ObservedSession(
            session: session,
            rootProjectPath: session.parentID == null ? projectPath : null,
            selection: family.selections[session.id],
          ),
        );
        if (observedSessions.length % _responsivenessBatchSize == 0) {
          if (cancellation.isCancelled) return false;
          await Future<void>.delayed(Duration.zero);
        }
      }
    }
    return true;
  }

  Future<({int projectsImported, int sessionsImported, CatalogImportNewItems newItems, int completedAt})>
  _publishCatalog({
    required _CatalogImportObservation observation,
    required CatalogImportControl control,
    required bool Function({required String sessionId}) keepsStoredModel,
  }) async {
    final pluginId = observation.pluginId;
    final observedProjects = observation.observedProjects;
    final observedSessions = observation.observedSessions;
    final derivedLaunchDirectory = observation.derivedLaunchDirectory;
    final resolvedPaths = observation.resolvedPaths;
    final importStartedAt = observation.importStartedAt;
    void requireCurrentGeneration() {
      _runtime.requireCatalogImportAuthority(
        authority: observation.authority,
        operation: _CatalogOperation.importCatalog,
      );
      if (observation.cancellation.isCancelled) {
        throw PluginOperationException(
          operation: _CatalogOperation.importCatalog.name,
          statusCode: 503,
          message: "catalog import was cancelled during durable commit",
        );
      }
    }

    final splitResolutions = await _resolveStoredProjectPathsForMerge(resolvedPaths: resolvedPaths);
    return await _runtime.commitCatalogImport(
      authority: observation.authority,
      operation: _CatalogOperation.importCatalog,
      commit: () => _sessionDao.attachedDatabase.transaction(() async {
        // First, so the import below matches against the merged catalog, and
        // in the same transaction, so a failed import leaves the split as it was.
        final merged = switch (splitResolutions) {
          final resolutions? => await _mergeSplitProjects(
            resolvedPaths: resolutions,
            requireCurrentGeneration: requireCurrentGeneration,
          ),
          null => (projects: 0, sessions: 0, survivorIdsByPath: const <String, String>{}),
        };
        final currentProjects = await _projectsDao.getAllProjects();
        final tombstones = await _sessionDao.getTombstonedSessionIds(pluginId: pluginId);
        final orderedSessions = _validOrderedSessions(
          observedSessions: observedSessions,
          omittedBackendIds: tombstones,
        );
        final currentBindings = await _sessionDao.getSessionsForPlugin(pluginId: pluginId);

        final projectsById = <String, ProjectDto>{
          for (final project in currentProjects) project.projectId: project,
        };
        final projectsByNormalizedPath = _projectCatalogIdentityCalculator.buildProjectsByNormalizedPath(
          projects: currentProjects,
        );
        // A spelling the merge just removed, and the folder itself, still name
        // its survivor, so this import's observations through them join it
        // rather than recreating the split.
        for (final MapEntry(key: path, value: survivorId) in merged.survivorIdsByPath.entries) {
          if (projectsById[survivorId] case final survivor?) projectsByNormalizedPath.putIfAbsent(path, () => survivor);
        }
        final publicationProjects = <String, _ObservedProject>{};
        if (observation.projectOwnership == PluginProjectOwnership.bridgeDerived) {
          // Bridge-derived enumeration always records its launch directory and observes its project.
          final launchProject = switch (derivedLaunchDirectory) {
            final launchDirectory? => observedProjects[_publishedProjectPath(path: launchDirectory)],
            null => null,
          };
          if (launchProject == null) {
            throw StateError("bridge-derived catalog import for $pluginId observed no launch directory project");
          }
          _mergeObservedProject(observations: publicationProjects, observed: launchProject);
          for (final observation in orderedSessions) {
            if (observation.session.parentID != null) continue;
            final existing = currentBindings[observation.session.id];
            final existingProject = existing == null ? null : projectsById[existing.projectId];
            final projectPath = switch (existingProject?.path) {
              final storedPath? => _storedProjectPath(storedPath),
              null => _reportedProjectPath(resolvedPaths: resolvedPaths, directory: observation.session.directory),
            };
            final time = observation.session.time;
            _mergeObservedProject(
              observations: publicationProjects,
              observed: _ObservedProject(
                preferredId: existingProject?.projectId ?? projectPath.resolved,
                path: projectPath.resolved,
                reportedPaths: {projectPath.reported},
                displayName: null,
                createdAt: time?.created,
                updatedAt: time?.updated,
              ),
            );
            observation.rootProjectPath = projectPath.resolved;
          }
        } else {
          publicationProjects.addAll(observedProjects);
        }
        final scratchRoot = _projectCatalogIdentityCalculator.scratchRoot;
        // Without the "No project" row, scratch sessions are left out rather
        // than given a project of their own.
        if (!projectsById.containsKey(scratchRoot)) publicationProjects.remove(scratchRoot);

        final projectRows = <ProjectDto>[];
        final importedProjectIdByPath = <String, String>{};
        // Rows this import introduced, as opposed to rows the catalog already
        // held. Both counters read a fact the loops already compute, so no
        // extra enumeration or query is needed.
        var projectsAdded = 0;
        var sessionsAdded = 0;
        for (final observation in publicationProjects.values) {
          // A row stored under a spelling the harness reported, before links
          // were resolved, is the same project.
          final existing =
              _projectCatalogIdentityCalculator.calculate(
                projectsById: projectsById,
                projectsByNormalizedPath: projectsByNormalizedPath,
                preferredProjectId: observation.preferredId,
                observedPath: observation.path,
              ) ??
              observation.reportedPaths.map((path) => projectsByNormalizedPath[path]).nonNulls.firstOrNull;
          if (existing == null) projectsAdded++;
          final row = _mergeProjectRow(
            observation: observation,
            existing: existing,
            hiddenWhenNew: [
              observation.path,
              ...observation.reportedPaths,
            ].any((path) => _shouldHideDiscoveredProject(projectPath: path)),
            importStartedAt: importStartedAt,
          );
          // The stamp alone differs on every import, so it does not make a row
          // worth writing.
          if (existing == null || row.copyWith(projectionUpdatedAt: existing.projectionUpdatedAt) != existing) {
            projectRows.add(row);
          }
          final previousPath = existing == null ? null : _normalizeRequiredPath(existing.path);
          final nextPath = _normalizeRequiredPath(row.path);
          if (previousPath != null &&
              previousPath != nextPath &&
              projectsByNormalizedPath[previousPath]?.projectId == existing?.projectId) {
            projectsByNormalizedPath.remove(previousPath);
          }
          projectsById[row.projectId] = row;
          projectsByNormalizedPath[nextPath] = row;
          importedProjectIdByPath[observation.path] = row.projectId;
        }

        requireCurrentGeneration();
        await _projectsDao.upsertProjectRows(rows: projectRows);
        final reservedIds = await _sessionDao.getAllSessionIds();

        var sessionRows = <SessionDto>[];
        // The backend's own view of when each session last changed, used by
        // the history store to notice sessions advanced outside Sesori.
        final observedActivity = <SessionBackendActivity>[];
        final finalBindingsByBackendId = <String, ({String sessionId, String projectId})>{};
        var sessionsImported = 0;
        for (final (index, observation) in orderedSessions.indexed) {
          final session = observation.session;
          final existing = currentBindings[session.id];
          final parent = session.parentID == null ? null : finalBindingsByBackendId[session.parentID];
          final rootProjectPath = observation.rootProjectPath;
          final publishedPath = rootProjectPath == null ? null : _publishedProjectPath(path: rootProjectPath);
          final projectId =
              parent?.projectId ?? (publishedPath == null ? null : importedProjectIdByPath[publishedPath]);
          if (projectId == null) {
            if (publishedPath == scratchRoot) continue;
            throw StateError("plugin $pluginId returned session ${session.id} without a publishable project");
          }
          final row = _mergeSessionRow(
            pluginId: pluginId,
            observation: observation,
            existing: existing,
            sessionId: existing?.sessionId ?? _allocateSessionId(reservedIds: reservedIds),
            parentSessionId: parent?.sessionId,
            projectId: projectId,
            importStartedAt: importStartedAt,
            keepsStoredModel: keepsStoredModel,
          );
          // Skipped rows still bind their children and report backend activity
          // below; only the write is saved.
          if (existing == null || row.copyWith(projectionUpdatedAt: existing.projectionUpdatedAt) != existing) {
            sessionRows.add(row);
            sessionsImported++;
          }
          // Only the backend's own reported time counts as backend activity.
          //
          // There is deliberately no fallback for a plugin that omits it. The
          // merged `row.updatedAt` is contaminated by bridge-local writes (a
          // rename moves it), and the import's own clock would mark every such
          // session stale on every import — waking its harness on the next
          // open, which is the cost this feature exists to remove. A backend
          // that reports no update time simply cannot support import-based
          // staleness detection; live capture still keeps those sessions
          // current while the bridge is running. See PLAN.md § Known Limits.
          if (session.time?.updated case final updatedAt?) {
            observedActivity.add((sessionId: row.sessionId, activityAt: updatedAt));
          }
          finalBindingsByBackendId[session.id] = (
            sessionId: row.sessionId,
            projectId: row.projectId,
          );
          if (existing == null) sessionsAdded++;
          if (sessionRows.length == _responsivenessBatchSize) {
            requireCurrentGeneration();
            await _sessionDao.upsertSessionRows(rows: sessionRows);
            sessionRows = <SessionDto>[];
            await Future<void>.delayed(Duration.zero);
          } else if ((index + 1) % _responsivenessBatchSize == 0) {
            // Skipped rows write nothing, so yield on rows processed as well.
            requireCurrentGeneration();
            await Future<void>.delayed(Duration.zero);
          }
        }

        requireCurrentGeneration();
        await _sessionDao.upsertSessionRows(rows: sessionRows);
        final completedAt = DateTime.now().millisecondsSinceEpoch;
        if (control.hydrationMarkerRequested) {
          requireCurrentGeneration();
          await _catalogHydrationsDao.recordCompletion(
            completion: CatalogHydrationDto(
              pluginId: pluginId,
              projectionVersion: projectionVersion,
              completedAt: completedAt,
            ),
          );
        }
        requireCurrentGeneration();
        _publishBackendActivity(activity: observedActivity);
        return (
          // A merge's writes count too, so the app reloads lists that may
          // still show a removed project.
          projectsImported: projectRows.length + merged.projects,
          sessionsImported: sessionsImported + merged.sessions,
          newItems: CatalogImportNewItems(projects: projectsAdded, sessions: sessionsAdded),
          completedAt: completedAt,
        );
      }),
    );
  }

  ProjectDto _mergeProjectRow({
    required _ObservedProject observation,
    required ProjectDto? existing,
    required bool hiddenWhenNew,
    required int importStartedAt,
  }) {
    if (existing != null && existing.projectionUpdatedAt > importStartedAt) return existing;
    // Resolving links alone never moves a row: one stored under a spelling the
    // harness reported keeps it.
    final storedPath = existing == null ? null : _normalizeRequiredPath(existing.path);
    return ProjectDto(
      projectId: existing?.projectId ?? observation.preferredId,
      path: storedPath != null && observation.reportedPaths.contains(storedPath) ? storedPath : observation.path,
      hidden: existing?.hidden ?? hiddenWhenNew,
      baseBranch: existing?.baseBranch,
      displayName: existing?.displayName ?? observation.displayName,
      createdAt: existing?.createdAt ?? observation.createdAt ?? importStartedAt,
      updatedAt: switch ((observation.updatedAt, existing?.updatedAt)) {
        (final observed?, final persisted?) => max(observed, persisted),
        (final observed?, null) => observed,
        (null, final persisted?) => persisted,
        (null, null) => importStartedAt,
      },
      projectionUpdatedAt: importStartedAt,
    );
  }

  /// [resolvedPaths] extended with the resolved spelling of every stored
  /// project folder, for [_mergeSplitProjects]. Once an import has recorded a
  /// hydration marker at [projectionVersion], that import merged in the same
  /// transaction, so only rows behind a privacy gate are probed, and only
  /// while nothing is gated: an import without Full Disk Access keeps those
  /// as reported, and they merge once access is granted. Null when there is
  /// nothing to probe. Probes run before the transaction, so none holds it
  /// open, and a folder this import already resolved is not probed again.
  Future<Map<String, String>?> _resolveStoredProjectPathsForMerge({
    required Map<String, String> resolvedPaths,
  }) async {
    final stored = [for (final project in await _projectsDao.getAllProjects()) project.path];
    final List<String> probed;
    if (!await _catalogHydrationsDao.hasAnyCompletion(projectionVersion: projectionVersion)) {
      probed = stored;
    } else if (await _homeAccess.isOpen()) {
      probed = [
        for (final path in stored)
          if (_homeAccess.isBehindGate(path: path)) path,
      ];
      if (probed.isEmpty) return null;
    } else {
      return null;
    }
    await _resolveProjectPaths(resolvedPaths: resolvedPaths, directories: probed);
    return resolvedPaths;
  }

  /// Merges projects stored once per spelling of one folder, which imports
  /// made before they resolved links (`/tmp/x/app` beside
  /// `/private/tmp/x/app`). Each row stored through a link moves its sessions
  /// to the row imports and opens already choose for the folder: the lowest id
  /// stored under the resolved spelling, or else the lowest id among the link
  /// spellings, which takes the resolved spelling, as does a lone link-spelled
  /// row, so later imports find it under the folder. The rows it merged are
  /// then removed.
  ///
  /// [resolvedPaths] maps a normalized stored path to its resolved spelling. A
  /// row missing from it was stored after the probe, by an open or import that
  /// already resolves links. A folder whose links no longer resolve maps to
  /// itself, so its row stays as it is.
  ///
  /// Returns, besides its counts, the survivor's id for each removed spelling
  /// and merged folder.
  Future<({int projects, int sessions, Map<String, String> survivorIdsByPath})> _mergeSplitProjects({
    required Map<String, String> resolvedPaths,
    required void Function() requireCurrentGeneration,
  }) async {
    final rowsByFolder = <String, List<({ProjectDto row, bool resolved})>>{};
    for (final row in await _projectsDao.getAllProjects()) {
      final storedPath = _normalizeRequiredPath(row.path);
      final folder = resolvedPaths[storedPath] ?? storedPath;
      (rowsByFolder[folder] ??= []).add((row: row, resolved: storedPath == folder));
    }
    var projectsMerged = 0;
    var sessionsMoved = 0;
    final survivorIdsByPath = <String, String>{};
    for (final MapEntry(key: folder, value: rows) in rowsByFolder.entries) {
      if (rows.every((entry) => entry.resolved)) continue;
      rows.sort((a, b) => a.row.projectId.compareTo(b.row.projectId));
      final (row: survivor, resolved: survivorResolved) =
          rows.where((entry) => entry.resolved).firstOrNull ?? rows.first;
      final merged = [
        for (final entry in rows)
          if (!entry.resolved && entry.row.projectId != survivor.projectId) entry.row,
      ];
      final mergedIds = {for (final row in merged) row.projectId};
      final kept = _mergeSplitProjectRow(
        survivor: survivor,
        merged: merged,
      ).copyWith(path: survivorResolved ? survivor.path : folder);
      requireCurrentGeneration();
      await _projectsDao.upsertProjectRows(rows: [kept]);
      final moved = await _sessionDao.moveSessionsToProject(fromProjectIds: mergedIds, toProjectId: survivor.projectId);
      await _scheduledTaskDao.moveTasksToProject(fromProjectIds: mergedIds, toProjectId: survivor.projectId);
      if (!survivorResolved) {
        // Options captured under the old spelling stay valid under the new one.
        await _sessionOptionsCacheDao.updateCapturedProjectPath(
          projectId: survivor.projectId,
          fromPath: survivor.path,
          toPath: kept.path,
        );
      }
      await _carrySessionOptionsOver(survivor: kept, mergedIds: mergedIds);
      // After the move and copy, so removing a row cascades only to its own
      // cached session options.
      await _projectsDao.deleteProjects(projectIds: mergedIds);
      Log.i(
        "CatalogImportRepository: merged [${mergedIds.join(", ")}] into ${survivor.projectId}, "
        "one folder ($folder) stored once per spelling; moved $moved sessions",
      );
      projectsMerged += merged.length + (survivorResolved ? 0 : 1);
      sessionsMoved += moved;
      for (final path in [folder, for (final row in merged) _normalizeRequiredPath(row.path)]) {
        survivorIdsByPath[path] = survivor.projectId;
      }
    }
    return (projects: projectsMerged, sessions: sessionsMoved, survivorIdsByPath: survivorIdsByPath);
  }

  /// Gives [survivor], for each plugin it has no cached session options for, a
  /// copy of the most recently captured snapshot among the projects
  /// [mergedIds], under its own id and path.
  Future<void> _carrySessionOptionsOver({required ProjectDto survivor, required Set<String> mergedIds}) async {
    final rows = await _sessionOptionsCacheDao.getProjectRows(projectIds: {...mergedIds, survivor.projectId});
    final pluginsWithOwn = {
      for (final row in rows)
        if (row.projectId == survivor.projectId) row.pluginId,
    };
    final newestByPlugin = <String, SessionOptionsCacheTableData>{};
    for (final row in rows) {
      if (pluginsWithOwn.contains(row.pluginId)) continue;
      final newest = newestByPlugin[row.pluginId];
      if (newest == null || row.capturedAt > newest.capturedAt) newestByPlugin[row.pluginId] = row;
    }
    for (final row in newestByPlugin.values) {
      await _sessionOptionsCacheDao.insertRow(
        row: SessionOptionsCacheTableData(
          pluginId: row.pluginId,
          scope: row.scope,
          ownerId: survivor.projectId,
          projectId: survivor.projectId,
          capturedProjectPath: survivor.path,
          revision: row.revision,
          capturedAt: row.capturedAt,
          agentsJson: row.agentsJson,
          providersJson: row.providersJson,
          commandsJson: row.commandsJson,
        ),
      );
    }
  }

  /// [survivor] keeps its own name and base branch and fills them from
  /// [merged] when it has none, as it does each plugin's cached session
  /// options (the most recently captured) in [_carrySessionOptionsOver]. It
  /// is visible when any of the rows was, so no session the user could see
  /// moves into a hidden project, and its activity spans all of them.
  ProjectDto _mergeSplitProjectRow({required ProjectDto survivor, required List<ProjectDto> merged}) {
    final rows = [survivor, ...merged];
    return survivor.copyWith(
      hidden: rows.every((row) => row.hidden),
      baseBranch: rows.map((row) => row.baseBranch).nonNulls.firstOrNull,
      displayName: rows.map((row) => row.displayName).nonNulls.firstOrNull,
      createdAt: rows.map((row) => row.createdAt).reduce(min),
      updatedAt: rows.map((row) => row.updatedAt).reduce(max),
    );
  }

  SessionDto _mergeSessionRow({
    required String pluginId,
    required _ObservedSession observation,
    required SessionDto? existing,
    required String sessionId,
    required String? parentSessionId,
    required String projectId,
    required int importStartedAt,
    required bool Function({required String sessionId}) keepsStoredModel,
  }) {
    if (existing != null && existing.projectionUpdatedAt > importStartedAt) return existing;
    final session = observation.session;
    // The orchestrator's and agents' stored model wins over the backend's;
    // with none stored yet, they take the backend's as any session does.
    final selection = existing?.lastAgentModel != null && keepsStoredModel(sessionId: sessionId)
        ? null
        : observation.selection;
    final time = session.time;
    final createdAt = existing?.createdAt ?? time?.created ?? importStartedAt;
    return SessionDto(
      sessionId: sessionId,
      backendSessionId: session.id,
      projectId: projectId,
      parentSessionId: parentSessionId,
      directory: existing?.directory ?? _normalizeRequiredPath(session.directory),
      worktreePath: existing?.worktreePath,
      branchName: existing?.branchName,
      isDedicated: existing?.isDedicated ?? false,
      archivedAt: existing == null ? time?.archived : existing.archivedAt,
      baseBranch: existing?.baseBranch,
      baseCommit: existing?.baseCommit,
      // On any other session the backend's own selection wins: every prompt
      // the bridge sends sets it too, and a change made in the harness's own
      // UI reaches the bridge no other way while it is stopped. A backend that
      // reports no model keeps the stored defaults whole, agent included.
      lastAgent: switch (selection) {
        PluginSessionSelection(model: PluginAgentModel(), :final agent?) => agent,
        _ => existing?.lastAgent,
      },
      lastAgentModel: switch (selection?.model) {
        PluginAgentModel(:final providerID, :final modelID, :final variant) => AgentModel(
          providerID: providerID,
          modelID: modelID,
          variant: variant,
        ),
        null => existing?.lastAgentModel,
      },
      fastMode: existing?.fastMode ?? false,
      createdAt: createdAt,
      updatedAt: max(time?.updated ?? createdAt, existing?.updatedAt ?? createdAt),
      projectionUpdatedAt: importStartedAt,
      lastActivityAt: existing?.lastActivityAt,
      lastSeenAt: existing?.lastSeenAt,
      lastUserMessageAt: existing?.lastUserMessageAt,
      pluginId: pluginId,
      title: existing?.title,
      catalogTitle: _usefulText(session.title) ?? existing?.catalogTitle,
      approvalOverride: existing?.approvalOverride,
      // Only a root can be pinned, so a session imported under a parent loses its pin.
      pinOrder: parentSessionId == null ? existing?.pinOrder : null,
      forkedFromSessionId: existing?.forkedFromSessionId,
      forkedFromTitle: existing?.forkedFromTitle,
      scheduledTaskId: existing?.scheduledTaskId,
      accountId: existing?.accountId,
    );
  }

  String _allocateSessionId({required Set<String> reservedIds}) {
    while (true) {
      final candidate = generateRandomHexId(
        secureRandom: _secureRandom,
        prefix: "ses_",
        byteLength: 16,
      );
      if (reservedIds.add(candidate)) return candidate;
    }
  }

  List<_ObservedSession> _validOrderedSessions({
    required Map<String, _ObservedSession> observedSessions,
    required Set<String> omittedBackendIds,
  }) {
    if (observedSessions.values.every((observation) => observation.session.parentID == null)) {
      return [
        for (final entry in observedSessions.entries)
          if (!omittedBackendIds.contains(entry.key)) entry.value,
      ];
    }

    final validity = <String, bool>{};
    final depths = <String, int>{};

    bool validate({required String backendId, required Set<String> visiting}) {
      final known = validity[backendId];
      if (known != null) return known;
      final observation = observedSessions[backendId];
      if (observation == null || omittedBackendIds.contains(backendId) || !visiting.add(backendId)) {
        validity[backendId] = false;
        return false;
      }
      final parentId = observation.session.parentID;
      final valid = parentId == null || validate(backendId: parentId, visiting: visiting);
      visiting.remove(backendId);
      validity[backendId] = valid;
      if (valid) depths[backendId] = parentId == null ? 0 : (depths[parentId] ?? 0) + 1;
      return valid;
    }

    for (final backendId in observedSessions.keys) {
      validate(backendId: backendId, visiting: <String>{});
    }
    final result = [
      for (final entry in observedSessions.entries)
        if (validity[entry.key] ?? false) entry.value,
    ];
    result.sort((a, b) => (depths[a.session.id] ?? 0).compareTo(depths[b.session.id] ?? 0));

    final rootPathByBackendId = <String, String>{};
    for (final observation in result) {
      final parentId = observation.session.parentID;
      if (parentId == null) {
        final rootPath = observation.rootProjectPath;
        if (rootPath != null) rootPathByBackendId[observation.session.id] = rootPath;
      } else {
        final rootPath = rootPathByBackendId[parentId];
        if (rootPath != null) {
          observation.rootProjectPath = rootPath;
          rootPathByBackendId[observation.session.id] = rootPath;
        }
      }
    }
    return result;
  }

  void _recordObservedSession({
    required Map<String, _ObservedSession> observations,
    required _ObservedSession observation,
  }) {
    final existing = observations[observation.session.id];
    if (existing == null) {
      observations[observation.session.id] = observation;
      return;
    }
    if (existing.session != observation.session) {
      throw StateError("plugin returned conflicting session ${observation.session.id}");
    }
    existing.rootProjectPath ??= observation.rootProjectPath;
  }

  /// Merges [observed] into [observations] by path. Every scratch folder
  /// merges into the one "No project" row instead of becoming a project.
  void _mergeObservedProject({
    required Map<String, _ObservedProject> observations,
    required _ObservedProject observed,
  }) {
    final publishedPath = _publishedProjectPath(path: observed.path);
    final observation = publishedPath == observed.path
        ? observed
        : _ObservedProject(
            preferredId: publishedPath,
            path: publishedPath,
            reportedPaths: {publishedPath},
            displayName: null,
            createdAt: observed.createdAt,
            updatedAt: observed.updatedAt,
          );
    final existing = observations[observation.path];
    if (existing == null) {
      observations[observation.path] = observation;
      return;
    }
    existing.reportedPaths.addAll(observation.reportedPaths);
    existing.displayName ??= observation.displayName;
    if (observation.createdAt case final createdAt?) {
      existing.createdAt = switch (existing.createdAt) {
        final existingCreatedAt? => min(existingCreatedAt, createdAt),
        null => createdAt,
      };
    }
    if (observation.updatedAt case final updatedAt?) {
      existing.updatedAt = switch (existing.updatedAt) {
        final existingUpdatedAt? => max(existingUpdatedAt, updatedAt),
        null => updatedAt,
      };
    }
  }

  /// The path of the project a root observed at [path] publishes under: the
  /// scratch root for a scratch folder, otherwise [path] itself.
  String _publishedProjectPath({required String path}) {
    final normalizedPath = _normalizeRequiredPath(path);
    return _projectCatalogIdentityCalculator.isWithinScratch(path: normalizedPath)
        ? _projectCatalogIdentityCalculator.scratchRoot
        : normalizedPath;
  }

  bool _shouldHideDiscoveredProject({required String projectPath}) {
    // Scans discover history; only Add/Open Project explicitly reveals these folders.
    for (final temporaryDirectory in _temporaryDirectories) {
      if (p.equals(temporaryDirectory, projectPath) || p.isWithin(temporaryDirectory, projectPath)) return true;
    }
    final userHomeDirectory = _normalizedUserHomeDirectory;
    if (userHomeDirectory == null || !p.isWithin(userHomeDirectory, projectPath)) return false;
    final relativeSegments = p.split(p.relative(projectPath, from: userHomeDirectory));
    return relativeSegments.isNotEmpty && relativeSegments.first.startsWith(".");
  }

  String _normalizeRequiredPath(String path) {
    final trimmed = path.trim();
    if (trimmed.isEmpty) throw StateError("plugin returned an empty catalog path");
    return normalizeProjectDirectory(directory: trimmed);
  }

  /// [directory], a project folder a harness reported, normalized and in the
  /// spelling [_resolveProjectPaths] recorded for it in [resolvedPaths].
  _ReportedProjectPath _reportedProjectPath({
    required Map<String, String> resolvedPaths,
    required String directory,
  }) {
    final reported = _normalizeRequiredPath(directory);
    return (reported: reported, resolved: resolvedPaths[reported] ?? reported);
  }

  /// A path from a stored row, which publishes as spelled.
  _ReportedProjectPath _storedProjectPath(String path) {
    final normalized = _normalizeRequiredPath(path);
    return (reported: normalized, resolved: normalized);
  }

  /// Records in [resolvedPaths] the spelling with symbolic links resolved of
  /// each project folder in [directories] that is not there yet, so one import
  /// probes each distinct folder once however many sessions report it.
  ///
  /// Projects opened in Sesori are stored resolved (see
  /// `ProjectRepository.resolveProjectOpenTarget`), but some harnesses report a
  /// working directory as spelled: `/tmp/x` rather than `/private/tmp/x` on
  /// macOS. Publishing under the resolved spelling keeps both on one project.
  Future<void> _resolveProjectPaths({
    required Map<String, String> resolvedPaths,
    required Iterable<String> directories,
  }) async {
    final pending = <String>{
      for (final directory in directories)
        if (_normalizeRequiredPath(directory) case final reported when !resolvedPaths.containsKey(reported)) reported,
    };
    if (pending.isEmpty) return;
    final resolved = await Future.wait([for (final path in pending) _resolveReadableProjectPath(path: path)]);
    for (final (index, path) in pending.indexed) {
      resolvedPaths[path] = resolved[index];
    }
  }

  /// [path] resolved as [_resolveProjectPath] does, or as reported when
  /// resolving it would read a gated folder ([HomeFolderAccessRepository.mayRead]):
  /// the import is work the user did not start, so it must not raise a privacy
  /// prompt.
  Future<String> _resolveReadableProjectPath({required String path}) async =>
      await _homeAccess.mayRead(path: path) ? await _resolveProjectPath(path: path) : path;

  /// The normalized [path] with its symbolic links resolved. A folder deleted
  /// since, common in old history, resolves through its nearest surviving
  /// parent, so `/tmp/x/gone` still becomes `/private/tmp/x/gone` on macOS.
  /// Falls back to [path] itself on Windows, which keeps a working directory as
  /// spelled; inside the scratch root, whose folders are matched as spelled;
  /// and when resolution fails for any other reason.
  Future<String> _resolveProjectPath({required String path}) async {
    if (Platform.isWindows || _projectCatalogIdentityCalculator.isWithinScratch(path: path)) return path;
    var existing = path;
    final missingSegments = <String>[];
    while (true) {
      try {
        final resolved = await _filesystemApi.resolveDirectoryPathAsync(path: existing).timeout(_pathResolutionTimeout);
        if (missingSegments.isNotEmpty) {
          Log.d("CatalogImportRepository: $path no longer exists; resolved through $existing");
        }
        return normalizeProjectDirectory(directory: p.joinAll([resolved, ...missingSegments.reversed]));
      } on FileSystemException catch (error, stackTrace) {
        final parent = p.dirname(existing);
        if (error.osError?.errorCode == _noSuchFileOrDirectory && parent != existing) {
          missingSegments.add(p.basename(existing));
          existing = parent;
          continue;
        }
        Log.w("CatalogImportRepository: could not resolve links in $path; importing it as reported", error, stackTrace);
        return path;
      } on TimeoutException {
        Log.w("CatalogImportRepository: resolving links in $path timed out; importing it as reported");
        return path;
      }
    }
  }

  List<String> _resolveTemporaryDirectories() {
    final systemTemporary = normalizeProjectDirectory(directory: Directory.systemTemp.path);
    final directories = ["/tmp", "/private/tmp", systemTemporary];
    if (Platform.isWindows) return directories;
    try {
      directories.add(normalizeProjectDirectory(directory: _filesystemApi.resolveDirectoryPath(path: systemTemporary)));
    } on FileSystemException catch (error, stackTrace) {
      Log.w("CatalogImportRepository: could not resolve links in $systemTemporary", error, stackTrace);
    }
    return directories;
  }

  String? _usefulText(String? value) {
    final trimmed = value?.trim();
    return trimmed == null || trimmed.isEmpty ? null : value;
  }

  static String? _resolveNormalizedUserHomeDirectory() {
    final userHomeDirectory = resolveUserHomeDirectory(environment: Platform.environment);
    return userHomeDirectory == null ? null : normalizeProjectDirectory(directory: userHomeDirectory);
  }
}

enum _CatalogOperation() {
  importCatalog,
}

/// A project folder as a harness reported it (normalized) and as it is
/// published: with its symbolic links resolved, where that succeeded.
typedef _ReportedProjectPath = ({String reported, String resolved});

/// [path] is the spelling the project publishes under; [reportedPaths] holds
/// every spelling observed for it, so a row stored under any of them matches.
class _ObservedProject({
  required final String preferredId,
  required final String path,
  required final Set<String> reportedPaths,
  required var String? displayName,
  required var int? createdAt,
  required var int? updatedAt,
});

class _ObservedSession({
  required final PluginSession session,
  required var String? rootProjectPath,

  /// The agent and model the backend has selected, when its catalog says.
  required final PluginSessionSelection? selection,
});

class const _CatalogImportObservation({
  required final String pluginId,
  required final PluginCatalogImportAuthority authority,
  required final PluginCatalogCancellationSignal cancellation,
  required final PluginProjectOwnership projectOwnership,
  required final int importStartedAt,
  required final Map<String, _ObservedProject> observedProjects,
  required final Map<String, _ObservedSession> observedSessions,
  required final String? derivedLaunchDirectory,
  required final Map<String, String> resolvedPaths,
  required final int sessionsSeen,
});
