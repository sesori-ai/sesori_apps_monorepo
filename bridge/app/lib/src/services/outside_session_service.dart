import "package:path/path.dart" as p;
import "package:sesori_shared/sesori_shared.dart";
import "package:sesori_tool_interface/sesori_tool_interface.dart" show SesoriToolCaller;

import "../repositories/filesystem_repository.dart";
import "../repositories/models/sesori_agent.dart";
import "../repositories/models/session_page_cursor.dart";
import "../repositories/models/stored_session.dart";
import "../repositories/project_repository.dart";
import "../repositories/sesori_agent_repository.dart";
import "../repositories/session_repository.dart";
import "catalog_import_service.dart";

/// Why [OutsideSessionService] refused a call.
enum OutsideSessionRefusal() {
  /// The caller is neither an orchestrator nor an agent.
  notSesori,

  /// Only an orchestrator may do this.
  orchestratorOnly,
  folderNotAbsolute,

  /// No harness of the bridge has that id.
  unknownHarness,

  /// The catalog has no session of that id.
  unknownSession,

  /// The session is another session's subagent.
  notRootSession,
  sessionArchived,

  /// The session is already an orchestrator's or an agent's, of this
  /// profile or another.
  sessionIsSesoris,
}

class const OutsideSessionRefusedException({required final OutsideSessionRefusal reason}) implements Exception {
  @override
  String toString() => "OutsideSessionRefusedException: ${reason.name}";
}

/// One session started outside Sesori, as [OutsideSessionService.list] lists
/// it.
final class const OutsideSession({
  required final Session session,

  /// Whether a turn runs in it now, as far as the bridge sees. A session the
  /// user has open in a terminal reads as idle between the bridge's imports.
  required final bool running,
});

final class const OutsideSessionList({
  required final List<OutsideSession> sessions,

  /// A rescan asked for was still importing when the list was read, so
  /// sessions it brings are not in it yet.
  required final bool importStillRunning,
});

/// The sessions on this computer that Sesori did not start: every active root
/// session of the catalog that is not an orchestrator's or an agent's. They
/// come from the user's terminal, IDE or the 1.x app, through catalog imports.
/// The orchestrator lists them and hands one to an agent.
class OutsideSessionService({
  required final SessionRepository _sessions,
  required final ProjectRepository _projects,
  required final SesoriAgentRepository _agents,
  required final CatalogImportService _catalogImport,
  required final FilesystemRepository _filesystem,
}) {
  static const int defaultLimit = 20;
  static const int maxLimit = 50;
  static const Duration rescanWait = Duration(seconds: 30);

  /// Rows read per page. Large, so the plugins' activity, which every page
  /// reads, is usually read once.
  static const int _pageSize = 500;

  /// The newest outside sessions, at most [limit], of the harness [pluginId]
  /// and, when [folder] is given, in its catalog project or in that folder or
  /// under it, such as a worktree [list] showed. [folder] may start with `~`
  /// and pass through symlinks. With [rescan], every harness imports first,
  /// for at most [rescanWait].
  Future<OutsideSessionList> list({
    required SesoriToolCaller caller,
    required String? pluginId,
    required String? folder,
    required int limit,
    required bool rescan,
  }) async {
    await _requireOrchestrator(caller: caller);
    if (pluginId != null && !_catalogImport.knowsPlugin(pluginId: pluginId)) {
      throw const OutsideSessionRefusedException(reason: OutsideSessionRefusal.unknownHarness);
    }
    final expanded = folder == null ? null : _filesystem.expandFolder(path: folder);
    if (expanded != null && !p.isAbsolute(expanded)) {
      throw const OutsideSessionRefusedException(reason: OutsideSessionRefusal.folderNotAbsolute);
    }
    final importStillRunning = rescan && !await _rescannedWithinWait();
    // The project keeps the spelling given, as a project stored under a link
    // is found by that link. An unknown folder resolves to an id no stored
    // project has.
    final projectId = expanded == null ? null : (await _projects.resolveProjectOpenTarget(path: expanded)).id;
    final wanted = expanded == null ? null : await _filesystem.canonicalFolder(path: expanded);
    // Whether each session folder lies in [wanted], resolved once per call.
    final inWanted = <String, bool>{};
    final sessions = <OutsideSession>[];
    SessionPageCursor? cursor;
    // The filters run on each page, so paging goes on until [limit] match or
    // the catalog ends.
    do {
      final page = await _sessions.getSessionPage(
        mode: SessionPageMode.active,
        pinnedFirst: false,
        projectId: null,
        query: null,
        filter: SessionPageFilter.all,
        cursor: cursor,
        limit: _pageSize,
        // Only the counts fold task runs, and they are not read here.
        recurringTaskIds: const {},
      );
      if (wanted != null) {
        final unseen = {
          for (final session in page.items)
            if (!inWanted.containsKey(session.directory)) session.directory,
        }.toList();
        final canonical = await Future.wait([
          for (final directory in unseen) _filesystem.canonicalFolder(path: directory),
        ]);
        for (final (index, directory) in unseen.indexed) {
          inWanted[directory] = _folderHolds(folder: wanted, directory: canonical[index]);
        }
      }
      for (final session in page.items) {
        if (sessions.length == limit) break;
        if (_agents.isPivotSession(sessionId: session.id)) continue;
        if (pluginId != null && session.pluginId != pluginId) continue;
        if (wanted != null && session.projectID != projectId && inWanted[session.directory] != true) continue;
        sessions.add(OutsideSession(session: session, running: page.runningIds.contains(session.id)));
      }
      cursor = page.nextCursor;
    } while (cursor != null && sessions.length < limit);
    return OutsideSessionList(sessions: sessions, importStillRunning: importStillRunning);
  }

  /// The folders of the newest outside sessions already in the catalog, each
  /// once, at most [limit]. No rescan: an import reads every project folder,
  /// which without Full Disk Access raises the prompts this list avoids. Only
  /// the folders: a session's title can hold its first prompt, which the user
  /// has not agreed to share before the first run's past-sessions question.
  Future<List<String>> recentFolders({required int limit}) async {
    final folders = <String>{};
    SessionPageCursor? cursor;
    do {
      final page = await _sessions.getSessionPage(
        mode: SessionPageMode.active,
        pinnedFirst: false,
        projectId: null,
        query: null,
        filter: SessionPageFilter.all,
        cursor: cursor,
        limit: _pageSize,
        recurringTaskIds: const {},
      );
      for (final session in page.items) {
        if (folders.length == limit) break;
        if (_agents.isPivotSession(sessionId: session.id)) continue;
        folders.add(session.directory);
      }
      cursor = page.nextCursor;
    } while (cursor != null && folders.length < limit);
    return folders.toList();
  }

  /// The stored session [sessionId] when it is one [list] can list: in the
  /// catalog, a root, not archived and not an orchestrator's or an agent's.
  Future<StoredSession> requireOutsideSession({required String sessionId}) async {
    final session =
        await _sessions.getStoredSession(sessionId: sessionId) ??
        (throw const OutsideSessionRefusedException(reason: OutsideSessionRefusal.unknownSession));
    if (session.parentSessionId != null) {
      throw const OutsideSessionRefusedException(reason: OutsideSessionRefusal.notRootSession);
    }
    if (session.archivedAt != null) {
      throw const OutsideSessionRefusedException(reason: OutsideSessionRefusal.sessionArchived);
    }
    if (_agents.isPivotSession(sessionId: session.id)) {
      throw const OutsideSessionRefusedException(reason: OutsideSessionRefusal.sessionIsSesoris);
    }
    return session;
  }

  /// Whether every harness finished its rescan within [rescanWait]. A rescan
  /// still going keeps running after this returns.
  Future<bool> _rescannedWithinWait() =>
      _catalogImport.rescanAll().then((_) => true).timeout(rescanWait, onTimeout: () => false);

  Future<void> _requireOrchestrator({required SesoriToolCaller caller}) async {
    final member =
        await _agents.agentForSession(sessionId: caller.sessionId) ??
        (throw const OutsideSessionRefusedException(reason: OutsideSessionRefusal.notSesori));
    if (member.role != SesoriAgentRole.orchestrator) {
      throw const OutsideSessionRefusedException(reason: OutsideSessionRefusal.orchestratorOnly);
    }
  }

  /// Whether [directory] is [folder] or lies under it, by path segments, so
  /// `/a/proj2` is not under `/a/proj`.
  bool _folderHolds({required String folder, required String directory}) =>
      p.equals(folder, directory) || p.isWithin(folder, directory);
}
