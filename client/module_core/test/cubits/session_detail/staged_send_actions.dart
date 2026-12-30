import "package:sesori_dart_core/sesori_dart_core.dart";

/// Presses the buttons of the rows the chat shows right now.
extension StagedSendActions on SessionDetailCubit {
  String get failedPromptId => switch (state) {
    SessionDetailLoaded(localSend: LocalSendFailed(:final submission)) => submission.promptId,
    final other => throw StateError("No failed message in $other"),
  };

  String waitingPromptId({required int index}) => switch (state) {
    SessionDetailLoaded(:final queuedMessages) ||
    SessionDetailLoading(:final queuedMessages) ||
    SessionDetailFailed(:final queuedMessages) ||
    SessionDetailHarnessUnavailable(:final queuedMessages) => queuedMessages[index].promptId,
  };

  void retryShownFailedSend() => retryFailedSend(promptId: failedPromptId);
  void removeShownFailedSend() => removeFailedSend(promptId: failedPromptId);
  void cancelShownMessage({required int index}) => cancelQueuedMessage(promptId: waitingPromptId(index: index));
}
