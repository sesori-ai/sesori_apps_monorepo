import "package:sesori_shared/sesori_shared.dart";

import "../repositories/models/stored_session.dart";

sealed class CleanupResult();

final class CleanupSuccess({
  /// Whether the session still had work, so the files the user asked to remove
  /// go only after that work was stopped.
  required final bool hadWork,

  /// The worktree still to remove, or null when none was asked for or it is
  /// gone already.
  required final WorktreeRemoval? pendingWorktree,
}) extends CleanupResult;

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
