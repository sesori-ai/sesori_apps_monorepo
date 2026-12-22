import "package:sesori_plugin_interface/sesori_plugin_interface.dart" show Log;
import "package:sesori_shared/sesori_shared.dart";

import "../models/session_stop_source.dart";
import "../repositories/filesystem_repository.dart";
import "../repositories/models/session_abort_result.dart";
import "../repositories/models/session_operation.dart";
import "../repositories/models/stored_session.dart";
import "../repositories/sesori_agent_repository.dart";
import "../repositories/session_continuation_repository.dart";
import "../repositories/session_repository.dart";
import "archived_session_validator.dart";
import "chat_history_service.dart";
import "sesori_session_protected_exception.dart";
import "session_abort_service.dart";
import "session_cleanup_result.dart";
import "session_mutation_dispatcher.dart";
import "session_operation_dispatcher.dart";
import "session_view_service.dart";
import "worktree_service.dart";

enum SessionCleanupOperation() {
  removeWorktree,
}

/// Which workflow runs a session's cleanup.
enum SessionCleanupPurpose() {
  archive,
  deletion,

  /// The session still has work, so its files go only once that has ended.
  deletionAfterWork,
}

class SessionCleanupFailedException({
  required final String sessionId,
  required final SessionCleanupOperation operation,
}) implements Exception {
  @override
  String toString() => "session cleanup failed for $sessionId while ${operation.name}";
}

class SessionArchiveConflictException({required final SessionCleanupRejection rejection}) implements Exception;

class ArchiveStatusUpdate({
  required final Session session,
  required final bool changed,

  /// The stored project id the session row is keyed by. A dedicated-worktree
  /// session can report its worktree directory as the enriched project id.
  required final String projectId,
});

class SessionNotFoundException() implements Exception;

class SessionLifecycleService({
  required final WorktreeService _worktreeService,
  required final SessionRepository _sessionRepository,
  required final FilesystemRepository _filesystemRepository,
  required final SessionOperationDispatcher _sessionOperationDispatcher,
  required final ChatHistoryService _chatHistoryService,
  required final ArchivedSessionValidator _archivedSessionValidator,
  required final SessionContinuationRepository _continuations,
  required final SessionViewService _views,
  required final SessionMutationDispatcher _mutations,
  required final SessionAbortService _abortService,
  required final SesoriAgentRepository _sesoriAgents,

  /// How long an archive waits for a running session's stop before it
  /// archives anyway.
  required final Duration _stopDeadline,
}) {
  /// Whether deleting [sessionId] now would interrupt a turn, a sub-agent or a
  /// background command.
  Future<bool> hasWork({required String sessionId}) => _sessionRepository.sessionHasWork(sessionId: sessionId);

  /// Runs cleanup inside a session-family operation already reserved by the
  /// archive or deletion workflow, named by [purpose]. For
  /// [SessionCleanupPurpose.deletionAfterWork] it only checks and hands the
  /// removal back.
  ///
  /// Worktree removal is git-only, so this path deliberately skips the
  /// routability requirement: deleting a session must still work when its
  /// backend is uninstalled or cannot start.
  Future<CleanupResult> cleanupAlreadyReserved({
    required String sessionId,
    required SessionCleanupPurpose purpose,
    required bool deleteWorktree,
    required bool force,
  }) async {
    final storedSession = await _sessionRepository.requireStoredSession(
      sessionId: sessionId,
      operation: SessionOperation.cleanupSession,
    );
    final worktreePath = storedSession.worktreePath;
    if (!deleteWorktree || worktreePath == null) {
      return switch (purpose) {
        SessionCleanupPurpose.archive || SessionCleanupPurpose.deletion => CleanupDone(),
        SessionCleanupPurpose.deletionAfterWork => CleanupAfterWork(worktree: null),
      };
    }
    return await _worktreeService.holdPath(
      worktreePath: worktreePath,
      body: () async {
        if (await _cleanupRejection(storedSession: storedSession, force: force) case final rejection?) {
          return CleanupRejected(rejection: rejection);
        }
        switch (purpose) {
          case SessionCleanupPurpose.archive:
            await _keepWorktreeHead(storedSession: storedSession, worktreePath: worktreePath);
          case SessionCleanupPurpose.deletion:
            break;
          case SessionCleanupPurpose.deletionAfterWork:
            return CleanupAfterWork(
              worktree: WorktreeRemoval(
                session: storedSession,
                worktreePath: worktreePath,
                force: force,
                knownSharers: await _sharers(storedSession: storedSession, worktreePath: worktreePath),
              ),
            );
        }
        await _removeWorktree(storedSession: storedSession, worktreePath: worktreePath, force: force);
        return CleanupDone();
      },
    );
  }

  /// Removes the worktree of a session deleted while it worked. Checks again
  /// first, because the stopped work may have changed the worktree: what the
  /// user was not warned about is kept.
  Future<void> removeDeletedWorktree({required WorktreeRemoval removal}) => _worktreeService.holdPath(
    worktreePath: removal.worktreePath,
    body: () async {
      if (await _hasNewSharer(removal: removal)) return;
      if (await _cleanupRejection(storedSession: removal.session, force: removal.force) case final rejection?) {
        Log.w(
          "[delete] kept worktree ${removal.worktreePath} of deleted session ${removal.session.id}: "
          "it changed while the session was stopped (${rejection.issues.join(", ")})",
        );
        return;
      }
      await _removeWorktree(
        storedSession: removal.session,
        worktreePath: removal.worktreePath,
        force: removal.force,
      );
    },
  );

  /// Removes what the deleted session's work wrote back to its worktree folder
  /// after [removeDeletedWorktree]. The user was never warned about it, so it
  /// goes only when the deletion was forced.
  Future<void> removeDeletedWorktreeLeftover({required WorktreeRemoval removal}) => _worktreeService.holdPath(
    worktreePath: removal.worktreePath,
    body: () async {
      if (!_worktreeService.worktreePathExists(worktreePath: removal.worktreePath)) return;
      if (await _hasNewSharer(removal: removal)) return;
      if (!removal.force ||
          !await _worktreeService.removeLeftoverFolder(
            projectId: removal.session.projectId,
            worktreePath: removal.worktreePath,
          )) {
        Log.w("[delete] kept the folder ${removal.worktreePath} left by deleted session ${removal.session.id}");
      }
    },
  );

  Future<bool> _hasNewSharer({required WorktreeRemoval removal}) async {
    final sharers = await _sharers(storedSession: removal.session, worktreePath: removal.worktreePath);
    if (removal.knownSharers.containsAll(sharers)) return false;
    Log.w(
      "[delete] kept worktree ${removal.worktreePath} of deleted session ${removal.session.id}: "
      "another session uses it now",
    );
    return true;
  }

  Future<Set<String>> _sharers({required StoredSession storedSession, required String worktreePath}) =>
      _sessionRepository.getOtherActiveSessionIdsSharing(
        sessionId: storedSession.id,
        projectId: storedSession.projectId,
        worktreePath: worktreePath,
      );

  Future<void> _removeWorktree({
    required StoredSession storedSession,
    required String worktreePath,
    required bool force,
  }) async {
    final removed = await _worktreeService.removeWorktree(
      pluginId: storedSession.pluginId,
      projectId: storedSession.projectId,
      worktreePath: worktreePath,
      force: force,
    );
    if (!removed && _filesystemRepository.classifyPath(path: worktreePath) != FilesystemEntityKind.notFound) {
      throw SessionCleanupFailedException(
        sessionId: storedSession.id,
        operation: SessionCleanupOperation.removeWorktree,
      );
    }
  }

  /// Keeps where an archived session's worktree stands before it is removed,
  /// so a fork can recreate it with the work committed there. The user asked
  /// to archive, so a failure is logged and the archive goes on.
  Future<void> _keepWorktreeHead({required StoredSession storedSession, required String worktreePath}) async {
    try {
      final branchName = await _worktreeService.keepWorktreeHead(
        projectId: storedSession.projectId,
        worktreePath: worktreePath,
      );
      await _sessionRepository.recordWorktreeBranch(
        projectId: storedSession.projectId,
        worktreePath: worktreePath,
        branchName: branchName,
      );
    } on Object catch (error, stackTrace) {
      Log.w(
        "[archive] could not keep the HEAD of worktree $worktreePath of session ${storedSession.id}",
        error,
        stackTrace,
      );
    }
  }

  /// Drops the kept HEAD of deleted session [sessionId]'s worktree once no
  /// session names it.
  /// It runs only after the rows are gone, so a refused deletion keeps the
  /// HEAD its archived session may still recreate. The deletion already
  /// happened, so a failure is logged and leaves only a bridge-owned ref.
  Future<void> releaseDeletedWorktreeHead({
    required String sessionId,
    required String projectId,
    required String? worktreePath,
  }) async {
    if (worktreePath == null) return;
    try {
      if (await _sessionRepository.hasOtherSessionsNamingWorktree(
        sessionId: sessionId,
        projectId: projectId,
        worktreePath: worktreePath,
      )) {
        return;
      }
      await _worktreeService.releaseWorktreeHead(projectId: projectId, worktreePath: worktreePath);
    } on Object catch (error, stackTrace) {
      Log.w("[delete] could not release the kept HEAD of worktree $worktreePath", error, stackTrace);
    }
  }

  /// Why removing the session's worktree would be refused; changes nothing.
  Future<SessionCleanupRejection?> _cleanupRejection({
    required StoredSession storedSession,
    required bool force,
  }) async {
    final worktreePath = storedSession.worktreePath;
    if (force || worktreePath == null) {
      return null;
    }

    // Shared-worktree cleanup is forceable so the user can resolve a stalemate
    // when multiple sessions point at the same worktree.
    final sharers = await _sharers(storedSession: storedSession, worktreePath: worktreePath);
    if (sharers.isNotEmpty) {
      return const SessionCleanupRejection(issues: [CleanupIssue.sharedWorktree()]);
    }

    final safety = await _worktreeService.checkWorktreeSafety(
      worktreePath: worktreePath,
      baseCommit: storedSession.baseCommit,
    );
    if (safety case WorktreeUnsafe(:final issues)) {
      return SessionCleanupRejection(issues: _mapSafetyIssues(issues: issues));
    }
    return null;
  }

  /// Throws [SesoriSessionProtectedException] for an orchestrator's or an
  /// agent's session, which neither archiving nor deleting may end.
  void requireNotSesoriSession({required String sessionId}) {
    if (_sesoriAgents.isPivotSession(sessionId: sessionId)) {
      throw SesoriSessionProtectedException(sessionId: sessionId);
    }
  }

  Future<ArchiveStatusUpdate> updateArchiveStatus({
    required String sessionId,
    required bool archived,
    required bool deleteWorktree,
    required bool force,
  }) async {
    requireNotSesoriSession(sessionId: sessionId);
    return await _sessionOperationDispatcher.dispatch(
      sessionId: sessionId,
      operation: SessionOperation.updateSessionArchiveStatus,
      body: () => _updateArchiveStatusAlreadyReserved(
        sessionId: sessionId,
        archived: archived,
        deleteWorktree: deleteWorktree,
        force: force,
      ),
    );
  }

  Future<ArchiveStatusUpdate> _updateArchiveStatusAlreadyReserved({
    required String sessionId,
    required bool archived,
    required bool deleteWorktree,
    required bool force,
  }) async {
    // Again under the session's lock: Sesori may have taken the session over
    // while this archive waited for it.
    requireNotSesoriSession(sessionId: sessionId);
    // COMPATIBILITY 2026-08-07 (v1.7.0): apps older than v1.7.1 render Unarchive
    // from time.archived alone, so the request shape still accepts
    // `archived: false` and answers with an explicit rejection. Remove this
    // tolerance once public apps older than v1.7.1 are unsupported.
    if (!archived) {
      return await _refuseUnarchive(sessionId: sessionId);
    }
    final storedSession = await _getStoredSession(sessionId: sessionId);
    return ArchiveStatusUpdate(
      session: await _doArchive(
        storedSession: storedSession,
        deleteWorktree: deleteWorktree,
        force: force,
      ),
      changed: storedSession.archivedAt == null,
      projectId: storedSession.projectId,
    );
  }

  /// Archiving is permanent. `archived: false` is refused for an archived
  /// session and stays an unchanged no-op for one that is not.
  ///
  /// Neither answer needs the backend, so this path deliberately skips the
  /// routability requirement: an archived session must still be refused with
  /// the archived rejection when its plugin is stopped.
  Future<ArchiveStatusUpdate> _refuseUnarchive({required String sessionId}) async {
    final storedSession = await _archivedSessionValidator.requireNotArchived(sessionId: sessionId);
    final session = await _sessionRepository.getCatalogSession(sessionId: sessionId);
    if (storedSession == null || session == null) {
      throw SessionNotFoundException();
    }
    return ArchiveStatusUpdate(
      session: session,
      changed: false,
      projectId: storedSession.projectId,
    );
  }

  Future<StoredSession> _getStoredSession({required String sessionId}) async {
    return await _sessionRepository.requireRoutableStoredSession(
      sessionId: sessionId,
      operation: SessionOperation.updateSessionArchiveStatus,
    );
  }

  Future<Session> _doArchive({
    required StoredSession storedSession,
    required bool deleteWorktree,
    required bool force,
  }) async {
    if (await _continuations.cancelCurrentObservationAlreadyReserved(sessionId: storedSession.id)) {
      try {
        _mutations.continuationUpdated(session: await _views.get(sessionId: storedSession.id));
      } on Object catch (error, stackTrace) {
        Log.w("Could not publish quota cancellation before archive for session ${storedSession.id}", error, stackTrace);
      }
    }
    await _stopIfRunning(storedSession: storedSession, deleteWorktree: deleteWorktree, force: force);
    final archivedAt = DateTime.now().millisecondsSinceEpoch;
    // Export first, before worktree cleanup: bringing the store current may
    // need the session's worktree, since directory-scoped backends replay from
    // it. Exporting afterwards could silently archive a truncated transcript.
    // A cleanup rejection after a successful export leaves only an orphan
    // audit file, which the next attempt overwrites.
    await _exportHistory(storedSession: storedSession, archivedAt: archivedAt);
    await _cleanupIfNeeded(
      storedSession: storedSession,
      deleteWorktree: deleteWorktree,
      force: force,
    );
    await _sessionRepository.archiveStoredSession(
      sessionId: storedSession.id,
      archivedAt: archivedAt,
    );
    // After the flip: the audit file is durable, so the live rows are now
    // redundant. Shared attachment bytes remain outside this lifecycle. A
    // failure here leaves duplicate rows that startup reconciliation removes.
    try {
      await _chatHistoryService.purgeSessionHistory(sessionId: storedSession.id);
    } on Object catch (error, stackTrace) {
      Log.w(
        "[archive] failed to purge stored history for session ${storedSession.id}; "
        "the archive succeeded and startup reconciliation will retry",
        error,
        stackTrace,
      );
    }
    try {
      await _sessionRepository.notifySessionArchived(sessionId: storedSession.id);
    } on Object catch (error, stackTrace) {
      Log.w("[archive] failed to notify plugin for session ${storedSession.id}", error, stackTrace);
    }
    final session = await _sessionRepository.getCatalogSession(sessionId: storedSession.id);
    if (session == null) {
      throw SessionNotFoundException();
    }
    _mutations.sessionArchived(session: session);
    return session;
  }

  /// Stops a session with work the way Stop does, sub-agents and background
  /// commands included, so nothing keeps working unseen, or waits on input
  /// nobody can give, once it is archived. The user asked to archive, so a
  /// failed, refused or slow stop is logged and the archive goes on.
  ///
  /// A worktree cleanup the archive would refuse is refused first, so a
  /// refused archive leaves the session running. Cleanup checks again after
  /// the stop, in case the stopped turn changed the worktree.
  Future<void> _stopIfRunning({
    required StoredSession storedSession,
    required bool deleteWorktree,
    required bool force,
  }) async {
    final sessionId = storedSession.id;
    if (!await _sessionRepository.sessionHasWork(sessionId: sessionId)) {
      return;
    }
    if (deleteWorktree) {
      if (await _cleanupRejection(storedSession: storedSession, force: force) case final rejection?) {
        throw SessionArchiveConflictException(rejection: rejection);
      }
    }
    try {
      final result = await _abortService
          .abortSessionAlreadyReserved(
            sessionId: sessionId,
            subAgents: SessionAbortSubAgentPolicy.stop,
            useAtomicStop: true,
            source: SessionStopSource.archive,
          )
          .timeout(_stopDeadline);
      // A refused stop, or one that left resident work running.
      if (result is! SessionAborted || result.workKept) {
        Log.w("[archive] session $sessionId did not fully stop; archiving it anyway");
      }
    } on Object catch (error, stackTrace) {
      Log.w("[archive] could not stop session $sessionId; archiving it anyway", error, stackTrace);
    }
  }

  /// Only a storage-level write failure fails the archive: the session stays
  /// active with its live store intact rather than losing its transcript.
  Future<void> _exportHistory({
    required StoredSession storedSession,
    required int archivedAt,
  }) async {
    final session = await _sessionRepository.getCatalogSession(sessionId: storedSession.id);
    await _chatHistoryService.exportSessionHistory(
      session: storedSession,
      title: session?.title,
      createdAt: session?.time?.created ?? archivedAt,
      updatedAt: session?.time?.updated ?? archivedAt,
      archivedAt: archivedAt,
    );
  }

  Future<void> _cleanupIfNeeded({
    required StoredSession storedSession,
    required bool deleteWorktree,
    required bool force,
  }) async {
    if (!deleteWorktree) {
      return;
    }
    final cleanupResult = await cleanupAlreadyReserved(
      sessionId: storedSession.id,
      purpose: SessionCleanupPurpose.archive,
      deleteWorktree: deleteWorktree,
      force: force,
    );
    switch (cleanupResult) {
      case CleanupDone():
        return;
      case CleanupRejected(:final rejection):
        throw SessionArchiveConflictException(rejection: rejection);
      case CleanupAfterWork():
        throw StateError("An archive never leaves its worktree for later");
    }
  }

  List<CleanupIssue> _mapSafetyIssues({required List<SafetyIssue> issues}) {
    return issues
        .map(
          (issue) => switch (issue) {
            UnstagedChanges() => const CleanupIssue.unstagedChanges(),
            CommitsOnNoBranch() => const CleanupIssue.commitsOnNoBranch(),
          },
        )
        .toList();
  }
}
