import "package:path/path.dart" as p;
import "package:sesori_shared/sesori_shared.dart";
import "package:sesori_tool_interface/sesori_tool_interface.dart" show SesoriToolCaller;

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

  /// The catalog has no session of that id.
  unknownSession,

  /// The session is another session's subagent.
  notRootSession,
  sessionArchived,

  /// The session is already an orchestrator's or an agent's.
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
}) {
  static const int defaultLimit = 20;
  static const int maxLimit = 50;
  static const Duration rescanWait = Duration(seconds: 30);
  static const int _pageSize = 50;

  /// Bounds the rows read to fill a page that a harness filter thins out.
  static const int _maxPages = 10;

  /// The newest outside sessions, at most [limit], of the harness [pluginId]
  /// and in the catalog project of [folder] when given. With [rescan], every
  /// harness imports first, for at most [rescanWait].
  Future<OutsideSessionList> list({
    required SesoriToolCaller caller,
    required String? pluginId,
    required String? folder,
    required int limit,
    required bool rescan,
  }) async {
    await _requireOrchestrator(caller: caller);
    if (folder != null && !p.isAbsolute(folder)) {
      throw const OutsideSessionRefusedException(reason: OutsideSessionRefusal.folderNotAbsolute);
    }
    final importStillRunning = rescan && !await _rescannedWithinWait();
    // An unknown folder resolves to an id no stored project has, which lists
    // nothing.
    final projectId = folder == null ? null : (await _projects.resolveProjectOpenTarget(path: folder)).id;
    final sessions = <OutsideSession>[];
    SessionPageCursor? cursor;
    for (var pageIndex = 0; pageIndex < _maxPages && sessions.length < limit; pageIndex++) {
      final page = await _sessions.getSessionPage(
        mode: SessionPageMode.active,
        pinnedFirst: false,
        projectId: projectId,
        query: null,
        filter: SessionPageFilter.all,
        cursor: cursor,
        limit: _pageSize,
        // Only the counts fold task runs, and they are not read here.
        recurringTaskIds: const {},
      );
      for (final session in page.items) {
        if (sessions.length == limit) break;
        if (_agents.isPivotSession(sessionId: session.id)) continue;
        if (pluginId != null && session.pluginId != pluginId) continue;
        sessions.add(OutsideSession(session: session, running: page.runningIds.contains(session.id)));
      }
      cursor = page.nextCursor;
      if (cursor == null) break;
    }
    return OutsideSessionList(sessions: sessions, importStillRunning: importStillRunning);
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
}
