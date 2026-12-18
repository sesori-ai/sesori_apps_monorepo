import "package:path/path.dart" as path;
import "package:sesori_bridge_foundation/sesori_bridge_foundation.dart";
import "package:sesori_plugin_interface/sesori_plugin_interface.dart";

import "../api/open_code_catalog_database_api.dart";
import "../plugin_model_mapper.dart";
import "open_code_transcript_summary_repository.dart";

const String _globalProjectId = "global";
const int _mappingBatchSize = 512;

enum _OpenCodeProjectDirectoryType() {
  main,
  root,
  gitWorktree;

  static _OpenCodeProjectDirectoryType parse({required String value}) => switch (value) {
    "main" => main,
    "root" => root,
    "git_worktree" => gitWorktree,
    _ => throw const OpenCodeCatalogDatabaseException(
      message: "Unknown OpenCode project_directory.type",
      cause: null,
    ),
  };
}

/// Groups OpenCode v1 catalog rows into project families. The rows come from
/// the read-only database while OpenCode is dormant, or from one bulk listing
/// of a running v1 server.
class const OpenCodeCatalogSnapshotMapper({
  required final PluginModelMapper modelMapper,
  required final PlatformOs operatingSystem,
}) {
  Future<PluginCatalogSnapshot> map({
    required OpenCodeCatalogDatabaseSnapshot raw,
    required PluginCatalogCancellationSignal cancellation,
  }) async {
    final projectsById = <String, OpenCodeCatalogProjectRow>{};
    for (final project in raw.projects) {
      if (projectsById.containsKey(project.id)) {
        throw const OpenCodeCatalogDatabaseException(message: "Duplicate OpenCode project id", cause: null);
      }
      projectsById[project.id] = OpenCodeCatalogProjectRow(
        id: project.id,
        worktree: _canonicalAbsolutePath(value: project.worktree, field: "project.worktree"),
        name: project.name,
        createdAt: project.createdAt,
        updatedAt: project.updatedAt,
        sandboxes: [
          for (final sandbox in project.sandboxes) _canonicalAbsolutePath(value: sandbox, field: "project.sandboxes[]"),
        ],
      );
    }
    final aliasesByProjectId = <String, Set<String>>{
      for (final project in projectsById.values)
        if (project.id != _globalProjectId) project.id: {project.worktree, ...project.sandboxes},
    };
    for (final directory in raw.projectDirectories) {
      if (!projectsById.containsKey(directory.projectId)) {
        throw const OpenCodeCatalogDatabaseException(
          message: "OpenCode project_directory references an unknown project",
          cause: null,
        );
      }
      final type = directory.type;
      if (type != null) _OpenCodeProjectDirectoryType.parse(value: type);
      final canonicalDirectory = _canonicalAbsolutePath(
        value: directory.directory,
        field: "project_directory.directory",
      );
      // The global project has no alias set, so its directories are skipped.
      aliasesByProjectId[directory.projectId]?.add(canonicalDirectory);
    }

    final sessionsById = <String, OpenCodeCatalogSessionRow>{};
    final childrenByParent = <String, List<OpenCodeCatalogSessionRow>>{};
    for (var index = 0; index < raw.sessions.length; index++) {
      final session = raw.sessions[index];
      if (!projectsById.containsKey(session.projectId)) {
        throw const OpenCodeCatalogDatabaseException(
          message: "OpenCode session references an unknown project",
          cause: null,
        );
      }
      if (sessionsById.containsKey(session.id)) {
        throw const OpenCodeCatalogDatabaseException(message: "Duplicate OpenCode session id", cause: null);
      }
      final canonicalSession = OpenCodeCatalogSessionRow(
        id: session.id,
        projectId: session.projectId,
        parentId: session.parentId,
        directory: _canonicalAbsolutePath(value: session.directory, field: "session.directory"),
        title: session.title,
        createdAt: session.createdAt,
        updatedAt: session.updatedAt,
        archivedAt: session.archivedAt,
      );
      sessionsById[session.id] = canonicalSession;
      final parentId = canonicalSession.parentId;
      if (parentId != null) childrenByParent.putIfAbsent(parentId, () => []).add(canonicalSession);
      if (index % _mappingBatchSize == 0) {
        if (cancellation.isCancelled) throw const PluginStartAbortedException();
        await Future<void>.delayed(Duration.zero);
      }
    }
    _validateAncestry(sessionsById: sessionsById);

    final families = <String, _CatalogFamily>{};
    for (final project in projectsById.values) {
      if (project.id == _globalProjectId) continue;
      // The folder transcript summaries run in is no project of the user's.
      if (OpenCodeTranscriptSummaryRepository.isSummaryDirectory(path: project.worktree)) continue;
      families[project.id] = _CatalogFamily(project: project, roots: [], sessions: []);
    }

    final comparisonAliases = [
      for (final entry in aliasesByProjectId.entries)
        for (final alias in entry.value) (projectId: entry.key, alias: alias, path: _comparisonPath(value: alias)),
    ];
    for (final root in sessionsById.values.where((session) => session.parentId == null)) {
      // A validated project id retains roots whose directory is no longer
      // recorded. Only the global project has no real family and falls through.
      final familyId =
          _bestFamilyFor(directory: root.directory, comparisonAliases: comparisonAliases) ?? root.projectId;
      final family = families[familyId];
      if (family != null) {
        family.roots.add(root);
      } else {
        final virtualId = "virtual:${_normalizedPath(root.directory)}";
        final virtualFamily = families.putIfAbsent(
          virtualId,
          () => _CatalogFamily(
            project: OpenCodeCatalogProjectRow(
              id: virtualId,
              worktree: root.directory,
              name: null,
              createdAt: root.createdAt,
              updatedAt: root.updatedAt,
              sandboxes: const [],
            ),
            roots: [],
            sessions: [],
          ),
        );
        virtualFamily.roots.add(root);
      }
    }

    for (final family in families.values) {
      final pending = [...family.roots];
      final included = <String>{};
      while (pending.isNotEmpty) {
        final session = pending.removeLast();
        if (!included.add(session.id)) continue;
        family.sessions.add(session);
        pending.addAll(childrenByParent[session.id] ?? const []);
      }
    }

    final result = <PluginProjectCatalogSnapshot>[];
    var mapped = 0;
    for (final family in families.values) {
      final worktree = family.project.worktree;
      final activity = _activity(roots: family.roots);
      final project = modelMapper.mapProject(
        worktree: worktree,
        directory: worktree,
        name: family.project.name,
        activity: activity,
      );
      final sessions = <PluginSession>[];
      for (final rawSession in family.sessions) {
        sessions.add(
          modelMapper.mapCatalogSession(
            id: rawSession.id,
            projectID: worktree,
            directory: rawSession.directory,
            parentID: rawSession.parentId,
            title: rawSession.title,
            createdAt: rawSession.createdAt,
            updatedAt: rawSession.updatedAt,
            archivedAt: rawSession.archivedAt,
          ),
        );
        mapped++;
        if (mapped % _mappingBatchSize == 0) {
          if (cancellation.isCancelled) throw const PluginStartAbortedException();
          await Future<void>.delayed(Duration.zero);
        }
      }
      // OpenCode v1 is being retired, so its database catalog carries no selections.
      result.add(
        PluginProjectCatalogSnapshot(project: project, sessions: List.unmodifiable(sessions), selections: const {}),
      );
    }
    if (cancellation.isCancelled) throw const PluginStartAbortedException();
    return PluginCatalogSnapshot(projects: List.unmodifiable(result));
  }

  void _validateAncestry({required Map<String, OpenCodeCatalogSessionRow> sessionsById}) {
    final complete = <String>{};
    for (final id in sessionsById.keys) {
      final visiting = <String>{};
      var current = id;
      while (!complete.contains(current)) {
        if (!visiting.add(current)) {
          throw const OpenCodeCatalogDatabaseException(message: "Cyclic OpenCode session ancestry", cause: null);
        }
        final parent = sessionsById[current]?.parentId;
        if (parent == null) break;
        if (!sessionsById.containsKey(parent)) {
          throw const OpenCodeCatalogDatabaseException(message: "Missing OpenCode session parent", cause: null);
        }
        current = parent;
      }
      complete.addAll(visiting);
    }
  }

  String? _bestFamilyFor({
    required String directory,
    required List<({String projectId, String alias, String path})> comparisonAliases,
  }) {
    final normalizedDirectory = _comparisonPath(value: directory);
    String? result;
    var longest = -1;
    for (final candidate in comparisonAliases) {
      if (_isUnder(normalizedDirectory: normalizedDirectory, normalizedRoot: candidate.path) &&
          candidate.alias.length > longest) {
        result = candidate.projectId;
        longest = candidate.alias.length;
      }
    }
    return result;
  }

  PluginProjectActivity? _activity({required List<OpenCodeCatalogSessionRow> roots}) {
    if (roots.isEmpty) return null;
    return PluginProjectActivity(
      createdAt: roots.map((session) => session.createdAt).reduce((left, right) => left < right ? left : right),
      updatedAt: roots.map((session) => session.updatedAt).reduce((left, right) => left > right ? left : right),
    );
  }

  String _canonicalAbsolutePath({required String value, required String field}) {
    final context = path.Context(
      style: operatingSystem == PlatformOs.windows ? path.Style.windows : path.Style.posix,
    );
    if (value.isEmpty || !context.isAbsolute(value)) {
      throw OpenCodeCatalogDatabaseException(message: "Invalid $field", cause: null);
    }
    return context.normalize(value);
  }

  bool _isUnder({required String normalizedDirectory, required String normalizedRoot}) {
    if (normalizedRoot == "/") return true;
    return normalizedDirectory == normalizedRoot || normalizedDirectory.startsWith("$normalizedRoot/");
  }

  String _comparisonPath({required String value}) {
    final normalized = _normalizedPath(value);
    return operatingSystem == PlatformOs.windows ? normalized.toLowerCase() : normalized;
  }

  String _normalizedPath(String value) {
    final normalized = value.replaceAll(r"\", "/");
    return normalized.length > 1 && normalized.endsWith("/")
        ? normalized.substring(0, normalized.length - 1)
        : normalized;
  }
}

class _CatalogFamily({
  required final OpenCodeCatalogProjectRow project,
  required final List<OpenCodeCatalogSessionRow> roots,
  required final List<OpenCodeCatalogSessionRow> sessions,
});
