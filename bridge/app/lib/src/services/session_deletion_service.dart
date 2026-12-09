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
}) {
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
      cleanup: () {
        // Again under the session's lock: Sesori may have taken the session
        // over while this delete waited for it.
        _sessionLifecycleService.requireNotSesoriSession(sessionId: sessionId);
        return _sessionLifecycleService.cleanupAlreadyReserved(
          sessionId: sessionId,
          purpose: SessionCleanupPurpose.deletion,
          deleteWorktree: deleteWorktree,
          force: force,
        );
      },
      onDeleted: (deleted) async {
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
        if (deleteSessionFolder) {
          unawaited(_deleteSessionFolder(deleted: deleted));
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
