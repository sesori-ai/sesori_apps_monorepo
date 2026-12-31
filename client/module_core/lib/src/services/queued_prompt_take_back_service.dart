import "package:injectable/injectable.dart";
import "package:sesori_auth/sesori_auth.dart";

import "../capabilities/server_connection/request_computer.dart";
import "../foundation/models/composer/restored_submission.dart";
import "../logging/logging.dart";
import "../repositories/composer_draft_repository.dart";
import "../repositories/session_repository.dart";

/// What became of a prompt the app asked to take out of the bridge's queue.
enum QueuedPromptTakeBack() {
  removed,

  /// The bridge queued it no longer.
  alreadySent,

  /// No clear answer: the bridge may have removed it, so this app now has its
  /// own copy, also on the device.
  unclearCopySaved,

  /// As [unclearCopySaved], but the copy did not reach the device.
  unclearCopyNotSaved,
}

/// Takes prompts back out of the bridge's queue without losing one whose
/// removal is left unclear.
@lazySingleton
class QueuedPromptTakeBackService({
  required final SessionRepository _sessionRepository,
  required final ComposerDraftRepository _composerDraftRepository,
}) {
  /// Asks the bridge to drop [copy]'s prompt, and keeps [copy] on the device
  /// unless the answer is clear.
  Future<QueuedPromptTakeBack> takeBack({
    required OnlyComputer computer,
    required String sessionId,
    required RestoredSubmission copy,
  }) async {
    final promptId = copy.submission.promptId;
    switch (await _sessionRepository.cancelQueuedPrompt(computer: computer, sessionId: sessionId, promptId: promptId)) {
      case SuccessResponse():
        return QueuedPromptTakeBack.removed;
      case ErrorResponse(error: NonSuccessCodeError(errorCode: 404)):
        return QueuedPromptTakeBack.alreadySent;
      case ErrorResponse(:final error):
        logw("Taking back a queued prompt was not confirmed for $sessionId/$promptId", error);
        return await keepCopy(sessionId: sessionId, copy: copy)
            ? QueuedPromptTakeBack.unclearCopySaved
            : QueuedPromptTakeBack.unclearCopyNotSaved;
    }
  }

  /// Keeps [copy] as this app's own message. Returns whether it reached the
  /// device.
  Future<bool> keepCopy({required String sessionId, required RestoredSubmission copy}) =>
      _composerDraftRepository.keepOwed(sessionId: sessionId, messages: [copy]);

  /// Drops the copy of a prompt that something else holds by now.
  Future<void> dropCopy({required String sessionId, required String promptId}) =>
      _composerDraftRepository.removeQueued(sessionId: sessionId, promptIds: {promptId});
}
