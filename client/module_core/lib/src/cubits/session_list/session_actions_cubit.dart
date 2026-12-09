import "package:bloc/bloc.dart";

import "../../repositories/models/session_pin_result.dart";
import "../../services/models/session_delete_result.dart";
import "../../services/session_action_service.dart";
import "../../services/session_window_service.dart";

/// The actions a session row or page offers: pin, rename, delete, mark read
/// or unread. The rows they change live in [SessionWindowService] and the
/// trackers.
///
/// It holds no state. Each action returns its own outcome, so actions on
/// different sessions cannot overwrite each other's result.
class SessionActionsCubit({
  required final SessionWindowService _window,
  required final SessionActionService _actionService,
}) extends Cubit<void> {
  this : super(null);

  /// The row shows [title] at once. False when the bridge refused it, after
  /// the row got its previous title back.
  Future<bool> renameSession({required String sessionId, required String title}) =>
      _window.renameSession(sessionId: sessionId, title: title);

  /// The row moves into or out of Pinned once the bridge answers.
  Future<SessionPinResult> setPinned({required String sessionId, required bool pinned}) =>
      _window.setPinned(sessionId: sessionId, pinned: pinned);

  /// Moves pinned [sessionId] directly below pinned [afterSessionId], or to
  /// the top of Pinned when it is null. The row stands there at once. False
  /// when the bridge refused it, after the rows went back to their places.
  Future<bool> movePin({required String sessionId, required String? afterSessionId}) =>
      _window.movePin(sessionId: sessionId, afterSessionId: afterSessionId);

  /// [deleteSessionFolder] also removes a "No project" session's own folder.
  Future<SessionDeleteResult> deleteSession({
    required String sessionId,
    required bool deleteWorktree,
    required bool deleteSessionFolder,
    required bool force,
  }) => _actionService.deleteSession(
    sessionId: sessionId,
    deleteWorktree: deleteWorktree,
    deleteSessionFolder: deleteSessionFolder,
    force: force,
  );

  Future<void> markSessionSeen({required String projectId, required String sessionId, required bool read}) =>
      _actionService.markSessionSeen(projectId: projectId, sessionId: sessionId, read: read);
}
