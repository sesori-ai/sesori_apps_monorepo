import "dart:async";
import "dart:convert" show utf8;

import "package:clock/clock.dart";
import "package:sesori_plugin_interface/sesori_plugin_interface.dart" show Log;
import "package:sesori_shared/sesori_shared.dart";

import "../repositories/mappers/session_transcript_markdown_builder.dart";
import "../repositories/models/harness_handoff.dart";
import "../repositories/models/history_window.dart";
import "../repositories/models/side_question_ask_result.dart";
import "../repositories/prompt_upload_repository.dart";
import "../repositories/session_repository.dart";
import "chat_history_service.dart";

export "../repositories/models/harness_handoff.dart";

/// Writes what an agent or Sesori gets of its earlier conversation when it
/// moves to a new session on another harness. The bridge's stored history of
/// the old session is always saved as a transcript file for the new one.
/// When the old harness answers side questions, the old session is then asked
/// for a hand-off summary as one: it writes nothing to that session, and
/// nothing of it is stored or sent to the app. Without a summary, as when the
/// old harness can't answer, is signed out or out of quota, the new session
/// gets the transcript alone.
///
/// Logs carry ids, sizes and paths, never transcript or summary text.
class HarnessHandoffService({
  required final SessionRepository _sessions,
  required final ChatHistoryService _history,
  required final PromptUploadRepository _transcripts,
  required final SessionTranscriptMarkdownBuilder _markdown,
  required final Clock _clock,

  /// How long the old session may take to answer.
  required final Duration _summaryTimeout,
}) {
  /// Hands [memberName]'s session [previousSessionId], which ran on the
  /// harness [previousHarnessName], over to its new session [newSessionId].
  /// Never throws: any failure, or a summary that takes longer than the
  /// timeout, is a [HarnessHandoffFailed].
  Future<HarnessHandoff> handOff({
    required String memberName,
    required String previousSessionId,
    required String previousHarnessName,
    required String newSessionId,
  }) async {
    final String transcriptPath;
    try {
      final previous =
          await _sessions.getCatalogSession(sessionId: previousSessionId) ??
          (throw StateError("Session $previousSessionId is not stored"));
      // The store alone: the old harness may be signed out or gone.
      final messages = (await _history.getSessionMessages(
        sessionId: previousSessionId,
        window: const HistoryWindowAll(),
        attachmentDelivery: MessageAttachmentDelivery.storedReference,
        toolOutputDelivery: ToolOutputDelivery.inline,
        storedOnly: true,
        backgroundRefresh: false,
      )).messages;
      final bytes = utf8.encode(
        _markdown.build(
          session: previous,
          harnessName: previousHarnessName,
          exportedAt: _clock.now(),
          messages: messages,
          toolDetail: TranscriptToolDetail.full,
        ),
      );
      transcriptPath = await _transcripts.save(
        sessionId: newSessionId,
        bytes: bytes,
        filename: "earlier-conversation.md",
      );
      Log.i(
        "Saved the transcript of session $previousSessionId for $newSessionId at $transcriptPath "
        "(${messages.length} messages, ${bytes.length} bytes)",
      );
    } on Object catch (error, stackTrace) {
      Log.w("Could not save the transcript of session $previousSessionId for $newSessionId", error, stackTrace);
      return const HarnessHandoff.failed(transcriptPath: null);
    }

    try {
      final result = await _sessions
          .askSideQuestion(
            sessionId: previousSessionId,
            question: _summaryQuestion(memberName: memberName),
            history: const [],
          )
          .timeout(_summaryTimeout);
      switch (result) {
        case SideQuestionAnswered(:final text) when text.trim().isNotEmpty:
          Log.i("Session $previousSessionId summarised itself for $newSessionId in ${text.trim().length} characters");
          return HarnessHandoff.summarized(summary: text.trim(), transcriptPath: transcriptPath);
        case SideQuestionAnswered():
          Log.i("Session $previousSessionId gave an empty summary for $newSessionId");
        case SideQuestionRefused(:final reason):
          Log.i("Session $previousSessionId did not summarise itself for $newSessionId: ${reason.name}");
      }
    } on Object catch (error, stackTrace) {
      Log.w("Could not ask session $previousSessionId for a summary for $newSessionId", error, stackTrace);
    }
    return HarnessHandoff.failed(transcriptPath: transcriptPath);
  }

  static String _summaryQuestion({required String memberName}) =>
      "$memberName moves to a new conversation on another harness, which won't see this one. Write a hand-off "
      "summary of this conversation for it: the goal, what was done and decided, the current state, open questions "
      "and next steps, and the files that matter. Reply with the summary only.";
}
