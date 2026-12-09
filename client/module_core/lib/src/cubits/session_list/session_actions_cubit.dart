import "dart:async";

import "package:bloc/bloc.dart";
import "package:sesori_shared/sesori_shared.dart";

import "../../logging/logging.dart";
import "../../repositories/archive_after_send_preference_storage.dart";
import "../../repositories/models/send_to_session_result.dart";
import "../../repositories/models/session_abort_not_accepted_exception.dart";
import "../../repositories/models/session_abort_rejected_exception.dart";
import "../../repositories/models/session_fork_result.dart";
import "../../services/feedback_prompt_service.dart";
import "../../services/session_abort_service.dart";
import "../../services/session_action_service.dart";

/// The actions a session page offers: fork, send into another session, and
/// stop.
///
/// It holds no state. Each action returns its own outcome, so actions on
/// different sessions cannot overwrite each other's result.
class SessionActionsCubit({
  required final SessionActionService _actionService,
  required final SessionAbortService _abortService,
  required final FeedbackPromptService _feedbackPromptService,
  required final ArchiveAfterSendPreferenceStorage _archiveAfterSendStorage,
}) extends Cubit<void> {
  this : super(null) {
    // So the first menu already knows which harnesses fork.
    unawaited(_actionService.refreshForkCapabilities());
  }

  /// Whether the session menu offers Fork for [session].
  bool canFork({required Session session}) => _actionService.canFork(session: session);

  /// Forks [session] after its latest finished turn. [recreateFromBase]
  /// answers a [SessionForkWorktreeBranchMissing] with a new worktree from
  /// its base branch.
  Future<SessionForkResult> forkSession({required Session session, required bool recreateFromBase}) =>
      _actionService.forkSession(
        sessionId: session.id,
        pluginId: session.pluginId,
        point: const ForkPoint.latest(),
        recreateFromBase: recreateFromBase,
      );

  /// Completes once the bridge answers, which waits for the source's summary.
  Future<SendToSessionResult> sendToSession({
    required String sourceSessionId,
    required String sourcePluginId,
    required String targetSessionId,
    required String? targetTitle,
  }) => _actionService.sendToSession(
    sourceSessionId: sourceSessionId,
    sourcePluginId: sourcePluginId,
    targetSessionId: targetSessionId,
    targetTitle: targetTitle,
  );

  /// The send sheet's last "Archive this session after sending" choice; on
  /// until the user turns it off.
  Future<bool> archiveAfterSend() => _archiveAfterSendStorage.read();

  Future<void> setArchiveAfterSend({required bool value}) => _archiveAfterSendStorage.write(value: value);

  /// Stops [sessionId] and its sub-agents, so a busy source can be sent.
  /// False when the bridge did not stop it.
  // ponytail: no launch follow-up hold, unlike the session page's stop: only the page has a composer to return them to.
  Future<bool> stopSession({required String sessionId}) async {
    // As on the session page, the stopped turn earns no feedback point.
    _feedbackPromptService.recordUserStop(sessionId: sessionId);
    try {
      await _abortService.abortSession(sessionId: sessionId, subAgents: SessionAbortSubAgentPolicy.stop);
      return true;
    } on SessionAbortDescendantFailureException catch (error) {
      // The session itself stopped, which is all sending needs; only a sub-agent did not.
      loge("Failed to stop the sub-agents of session $sessionId", error.cause, error.causeStackTrace);
      return true;
    } on Object catch (error, stackTrace) {
      if (error is SessionAbortRejectedException || error is SessionAbortNotAcceptedException) {
        // Refused without changing anything, so the turn runs on.
        _feedbackPromptService.recordUserStopRefused(sessionId: sessionId);
      }
      loge("Failed to stop session $sessionId", error, stackTrace);
      return false;
    }
  }
}
