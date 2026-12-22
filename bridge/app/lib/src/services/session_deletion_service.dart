import "dart:async";

import "package:sesori_plugin_interface/sesori_plugin_interface.dart" show Log;

import "../repositories/prompt_upload_repository.dart";
import "../repositories/scratch_repository.dart";
import "../repositories/session_repository.dart";
import "chat_history_service.dart";
import "session_cleanup_result.dart";
import "session_lifecycle_service.dart";
import "session_mutation_dispatcher.dart";

/// Owns the complete cleanup-and-delete workflow for one session family.
class SessionDeletionService({
  required final SessionLifecycleService _sessionLifecycleService,
  required final SessionMutationDispatcher _sessionMutationDispatcher,
  required final ChatHistoryService _chatHistoryService,
  required final ScratchRepository _scratchRepository,
  required final PromptUploadRepository _promptUploadRepository,
  required final PromptUploadRepository _transcriptRepository,
  required final PromptUploadRepository _pageImageRepository,
  required final PromptUploadRepository _commandOutputRepository,

  /// How long file removal waits for a deleted session's stopped work to end
  /// before it goes ahead anyway.
  required final Duration _workEndDeadline,
}) {
  /// Deletes the session. Without work in it, its worktree goes first, so a
  /// failed removal fails the delete and leaves the session usable. A session
  /// with work is stopped and deleted first and its files go afterwards in the
  /// background, because that work could write them back.
  ///
  /// The session's lock is held from the check for work to the deletion, so no
  /// prompt can start a turn in between.
  Future<CleanupResult> deleteSession({
    required String sessionId,
    required bool deleteWorktree,
    required bool force,
    required bool deleteSessionFolder,
  }) async {
    _sessionLifecycleService.requireNotSesoriSession(sessionId: sessionId);
    // The two stores are coordinated here rather than inside
    // SessionRepository, which owns no history dependency.
    return await _sessionMutationDispatcher.deleteSession(
      sessionId: sessionId,
      cleanup: () async {
        // Again under the session's lock: Sesori may have taken the session
        // over while this delete waited for it.
        _sessionLifecycleService.requireNotSesoriSession(sessionId: sessionId);
        final afterWork =
            (deleteWorktree || deleteSessionFolder) && await _sessionLifecycleService.hasWork(sessionId: sessionId);
        return await _sessionLifecycleService.cleanupAlreadyReserved(
          sessionId: sessionId,
          purpose: afterWork ? SessionCleanupPurpose.deletionAfterWork : SessionCleanupPurpose.deletion,
          deleteWorktree: deleteWorktree,
          force: force,
        );
      },
      onDeleted: ({required deleted, required cleanup}) async {
        await _sessionLifecycleService.releaseDeletedWorktreeHead(
          sessionId: deleted.session.id,
          projectId: deleted.projectId,
          worktreePath: deleted.worktreePath,
        );
        await _purgeHistory(deleted.sessionIds);
        // Not awaited: the family lock must not be held while large folders
        // are removed. The uploads, the transcripts sent into the family, the
        // images its agents sent on pages and the output of its wake-up
        // commands go on every delete, because they are Sesori's copies and
        // not the user's project files.
        final sessionIds = deleted.sessionIds;
        unawaited(
          _deleteSessionCopies(repository: _promptUploadRepository, files: "prompt uploads", sessionIds: sessionIds),
        );
        unawaited(
          _deleteSessionCopies(repository: _transcriptRepository, files: "transcripts", sessionIds: sessionIds),
        );
        unawaited(_deleteSessionCopies(repository: _pageImageRepository, files: "page images", sessionIds: sessionIds));
        unawaited(
          _deleteSessionCopies(repository: _commandOutputRepository, files: "command output", sessionIds: sessionIds),
        );
        switch (cleanup) {
          case CleanupDone():
            if (deleteSessionFolder) unawaited(_deleteSessionFolder(deleted: deleted));
          case CleanupAfterWork(:final worktree):
            unawaited(
              _removeFilesOnceWorkEnded(
                deleted: deleted,
                worktree: worktree,
                deleteSessionFolder: deleteSessionFolder,
              ),
            );
        }
      },
    );
  }

  /// Best-effort: the session rows are already gone, so a failure here leaves
  /// orphan history that the startup reconcile removes.
  Future<void> _purgeHistory(List<String> sessionIds) async {
    try {
      // Deletion removes the archive too: the session is gone, so an audit
      // file for it would outlive the thing it audits.
      await _chatHistoryService.purgeSessionsHistory(sessionIds: sessionIds, includeArchive: true);
    } on Object catch (error, stackTrace) {
      Log.w(
        "Failed to purge chat history for ${sessionIds.length} deleted "
        "session(s); retrying on next startup reconcile",
        error,
        stackTrace,
      );
    }
  }

  /// Best-effort: the sessions are already gone, so a failure leaves only
  /// their [files] on disk. The age sweep removes prompt uploads later.
  Future<void> _deleteSessionCopies({
    required PromptUploadRepository repository,
    required String files,
    required List<String> sessionIds,
  }) async {
    try {
      await repository.deleteSessions(sessionIds: sessionIds);
    } on Object catch (error, stackTrace) {
      Log.w("Failed to delete the $files of deleted sessions ${sessionIds.join(", ")}", error, stackTrace);
    }
  }

  /// Best-effort, as the session is already gone. Work still going at the
  /// deadline can write files back, so they are removed once more after it
  /// ended.
  Future<void> _removeFilesOnceWorkEnded({
    required DeletedSessionSubtree deleted,
    required WorktreeRemoval? worktree,
    required bool deleteSessionFolder,
  }) async {
    if (worktree == null && !deleteSessionFolder) return;
    final ended = await deleted.workEnded.then((_) => true).timeout(_workEndDeadline, onTimeout: () => false);
    if (worktree != null) {
      await _removeWorktree(removal: worktree, remove: _sessionLifecycleService.removeDeletedWorktree);
    }
    if (deleteSessionFolder) await _deleteSessionFolder(deleted: deleted);
    if (ended) return;
    Log.w("Deleted session ${deleted.session.id} may still be working; its files are checked again once it ended");
    await deleted.workEnded;
    if (worktree != null) {
      await _removeWorktree(removal: worktree, remove: _sessionLifecycleService.removeDeletedWorktreeLeftover);
    }
    if (deleteSessionFolder) await _deleteSessionFolder(deleted: deleted);
  }

  Future<void> _removeWorktree({
    required WorktreeRemoval removal,
    required Future<void> Function({required WorktreeRemoval removal}) remove,
  }) async {
    try {
      await remove(removal: removal);
    } on Object catch (error, stackTrace) {
      Log.w(
        "Failed to remove the worktree ${removal.worktreePath} of deleted session ${removal.session.id}",
        error,
        stackTrace,
      );
    }
  }

  /// Best-effort: the session is already gone, so a failure leaves only its
  /// folder on disk.
  Future<void> _deleteSessionFolder({required DeletedSessionSubtree deleted}) async {
    final directory = deleted.session.directory;
    try {
      await _scratchRepository.deleteSessionDirectoryIfUnused(path: directory);
    } on Object catch (error, stackTrace) {
      Log.w("Failed to delete the folder $directory of deleted session ${deleted.session.id}", error, stackTrace);
    }
  }
}
