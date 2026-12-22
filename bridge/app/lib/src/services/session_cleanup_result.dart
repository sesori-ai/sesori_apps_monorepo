import "package:sesori_shared/sesori_shared.dart";

import "../repositories/models/stored_session.dart";

sealed class CleanupResult();

sealed class CleanupSuccess() extends CleanupResult;

/// The worktree is gone if the user asked to remove it. Nothing has to wait.
final class CleanupDone() extends CleanupSuccess;

/// The session still had work, so the files the user asked to remove go only
/// once that work has ended.
final class CleanupAfterWork({
  /// Null when only the session folder is left to remove.
  required final WorktreeRemoval? worktree,
}) extends CleanupSuccess;

final class CleanupRejected({required final SessionCleanupRejection rejection}) extends CleanupResult;

/// A checked worktree removal that waits for the deleted session's work to end.
class const WorktreeRemoval({
  /// The session's row as it was before the deletion.
  required final StoredSession session,
  required final String worktreePath,
  required final bool force,

  /// The live sessions that already shared the worktree when it was checked.
  required final Set<String> knownSharers,
});
