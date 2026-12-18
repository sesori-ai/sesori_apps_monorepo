import "dart:async";
import "dart:convert" show utf8;

import "package:clock/clock.dart";
import "package:sesori_plugin_interface/sesori_plugin_interface.dart" show Log;
import "package:sesori_shared/sesori_shared.dart";

import "../repositories/mappers/session_transcript_markdown_builder.dart";
import "../repositories/models/harness_handoff.dart";
import "../repositories/models/history_window.dart";
import "../repositories/prompt_upload_repository.dart";
import "../repositories/session_repository.dart";
import "../repositories/transcript_summary_repository.dart";
import "chat_history_service.dart";

export "../repositories/models/harness_handoff.dart";

/// Writes the summary an agent or Sesori gets when it moves to a new session
/// on another harness. The bridge's stored history of the old session is
/// saved as a transcript file for the new one, and a one-shot headless run of
/// the new harness, or of another running harness when it can't, summarises
/// that transcript, inline and newest part first when it is long. The run is
/// no session: nothing of it reaches the user's sessions or events. The old
/// harness is never asked anything, so a move away from a harness that is
/// signed out or out of quota is summarised too.
///
/// Logs carry ids, sizes and paths, never transcript or summary text.
class HarnessHandoffService({
  required final SessionRepository _sessions,
  required final ChatHistoryService _history,
  required final PromptUploadRepository _transcripts,
  required final SessionTranscriptMarkdownBuilder _markdown,
  required final TranscriptSummaryRepository _summaries,
  required final Clock _clock,

  /// How long the summary may take, from the transcript being saved to its
  /// answer.
  required final Duration _summaryTimeout,
}) {
  /// At most how many characters of the transcript the summary is written
  /// from: its newest part.
  static const int maxInlineTranscriptLength = 60000;

  /// Summarises the session [previousSessionId], which ran on the harness
  /// [previousHarnessName], for [memberName]'s new session [newSessionId] on
  /// [pluginId] and its account [accountId]. Never throws: any failure, or a
  /// summary that takes longer than the timeout, is a [HarnessHandoffFailed].
  Future<HarnessHandoff> handOff({
    required String memberName,
    required String previousSessionId,
    required String previousHarnessName,
    required String newSessionId,
    required String pluginId,
    required String? accountId,
  }) async {
    final String markdown;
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
      markdown = _markdown.build(
        session: previous,
        harnessName: previousHarnessName,
        exportedAt: _clock.now(),
        messages: messages,
      );
      final bytes = utf8.encode(markdown);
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

    final summarizer = _summaries.summarizerFor(preferredPluginId: pluginId);
    if (summarizer == null) {
      Log.i("No running harness can summarise session $previousSessionId for $newSessionId");
      return HarnessHandoff.failed(transcriptPath: transcriptPath);
    }
    try {
      final deadline = _clock.now().add(_summaryTimeout);
      final text =
          (await _summaries
                  .summarize(
                    pluginId: summarizer,
                    prompt: _compressPrompt(memberName: memberName, transcript: markdown),
                    // Another harness than the new session's runs on its computer's login.
                    accountId: summarizer == pluginId ? accountId : null,
                    deadline: deadline,
                  )
                  // The harness ends its own run at the deadline; this bounds a
                  // plugin that doesn't.
                  .timeout(_summaryTimeout))
              .trim();
      if (text.isEmpty) throw StateError("The summary of session $previousSessionId is empty");
      Log.i("Summarised session $previousSessionId for $newSessionId on $summarizer in ${text.length} characters");
      return HarnessHandoff.summarized(summary: text, transcriptPath: transcriptPath);
    } on Object catch (error, stackTrace) {
      Log.w("Could not summarise session $previousSessionId for $newSessionId on $summarizer", error, stackTrace);
      return HarnessHandoff.failed(transcriptPath: transcriptPath);
    }
  }

  /// The fixed instruction, with [transcript] inline: its newest
  /// [maxInlineTranscriptLength] characters when it is longer.
  static String _compressPrompt({required String memberName, required String transcript}) {
    final cut = transcript.length > maxInlineTranscriptLength;
    final kept = cut ? transcript.substring(transcript.length - maxInlineTranscriptLength) : transcript;
    return "$memberName moves to a new conversation on another harness. Below is "
        "${cut ? "the newest part of " : ""}its earlier conversation. Write a handoff summary for it: the goal, "
        "what was done and decided, the current state, open questions and next steps, and the files that matter. "
        "Reply with the summary only, and don't use tools.\n\n"
        "<earlier_conversation>\n$kept\n</earlier_conversation>";
  }
}
