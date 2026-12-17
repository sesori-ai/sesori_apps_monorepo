import "dart:async";
import "dart:convert" show utf8;

import "package:clock/clock.dart";
import "package:sesori_plugin_interface/sesori_plugin_interface.dart"
    show BridgeSseSessionError, BridgeSseSessionIdle, Log;
import "package:sesori_shared/sesori_shared.dart";

import "../repositories/mappers/session_transcript_markdown_builder.dart";
import "../repositories/models/history_window.dart";
import "../repositories/models/normalized_bridge_event.dart";
import "../repositories/prompt_upload_repository.dart";
import "../repositories/session_repository.dart";
import "../repositories/trackers/hidden_session_tracker.dart";
import "chat_history_service.dart";
import "session_cleanup_result.dart";
import "session_creation_service.dart";
import "session_deletion_service.dart";
import "session_event_dispatcher.dart";
import "session_prompt_service.dart";

/// What [HarnessHandoffService.handOff] has for the new session of a member
/// that moved to another harness.
sealed class const HarnessHandoff();

/// The new harness summarised the earlier conversation, whose full
/// transcript is saved at [transcriptPath].
final class const HarnessHandoffSummarized({required final String summary, required final String transcriptPath})
    extends HarnessHandoff;

/// The earlier conversation could not be summarised. Its transcript is saved
/// at [transcriptPath], or null when it could not be read or saved.
final class const HarnessHandoffFailed({required final String? transcriptPath}) extends HarnessHandoff;

/// Writes the summary an agent or Sesori gets when it moves to a new session
/// on another harness. The bridge's stored history of the old session is
/// saved as a transcript file for the new one, and a throwaway session on
/// the new harness, hidden from the user, gets that transcript inline,
/// newest part first when it is long, writes the summary, and is deleted.
/// The old harness is never asked anything, so a move away from a harness
/// that is signed out or out of quota is summarised too.
///
/// Logs carry ids, sizes and paths, never transcript or summary text.
class HarnessHandoffService({
  required final SessionRepository _sessions,
  required final ChatHistoryService _history,
  required final SessionCreationService _sessionCreation,
  required final SessionPromptService _prompts,
  required final SessionDeletionService _deletion,
  required final SessionEventDispatcher _events,
  required final PromptUploadRepository _transcripts,
  required final SessionTranscriptMarkdownBuilder _markdown,
  required final HiddenSessionTracker _hidden,
  required final Clock _clock,

  /// How long the summary may take, from the throwaway session's creation to
  /// its answer.
  required final Duration _summaryTimeout,
}) {
  /// At most how many characters of the transcript the summary is written
  /// from: its newest part.
  static const int maxInlineTranscriptLength = 60000;

  /// Summarises the session [previousSessionId], which ran on the harness
  /// [previousHarnessName], for [memberName]'s new session [newSessionId], in
  /// a throwaway session on [pluginId] and its account [accountId], on
  /// [model] or the harness's default. Never throws: any failure, or a
  /// summary that takes longer than the timeout, is a [HarnessHandoffFailed].
  Future<HarnessHandoff> handOff({
    required String memberName,
    required String previousSessionId,
    required String previousHarnessName,
    required String newSessionId,
    required String pluginId,
    required String? accountId,
    required PromptModel? model,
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
      return const HarnessHandoffFailed(transcriptPath: null);
    }

    final stop = Completer<void>();
    final summary = _summarize(
      prompt: _compressPrompt(memberName: memberName, transcript: markdown),
      pluginId: pluginId,
      accountId: accountId,
      model: model,
      stop: stop.future,
    );
    try {
      final text = await summary.timeout(_summaryTimeout);
      Log.i("Summarised session $previousSessionId for $newSessionId in ${text.length} characters");
      return HarnessHandoffSummarized(summary: text, transcriptPath: transcriptPath);
    } on Object catch (error, stackTrace) {
      // A timed-out summary goes on until it sees the stop, then deletes its
      // session.
      if (!stop.isCompleted) stop.complete();
      summary.ignore();
      Log.w("Could not summarise session $previousSessionId for $newSessionId", error, stackTrace);
      return HarnessHandoffFailed(transcriptPath: transcriptPath);
    }
  }

  /// Runs [prompt] in a new hidden session on [pluginId] and answers the
  /// text of its reply. The session is deleted in every path, once it
  /// exists; [stop] ends the wait for the reply.
  Future<String> _summarize({
    required String prompt,
    required String pluginId,
    required String? accountId,
    required PromptModel? model,
    required Future<void> stop,
  }) async {
    String? sessionId;
    try {
      final session = await _sessionCreation.createSesoriSession(
        pluginId: pluginId,
        accountId: accountId,
        projectId: null,
        model: model,
        inFolderOf: null,
        // Hidden before the session is stored, so nothing about it shows.
        register: ({required sessionId}) async => _hidden.hide(sessionId: sessionId),
      );
      sessionId = session.id;
      final turn = _watchTurn(sessionId: session.id);
      try {
        await _prompts.sendPrompt(
          sessionId: session.id,
          promptId: null,
          parts: [PromptPart.text(text: prompt)],
          variant: null,
          fastMode: false,
          agent: null,
          model: model,
          command: null,
          commandSource: null,
          mark: null,
        );
        await Future.any<void>([
          turn.future,
          stop.then<void>((_) => throw TimeoutException("The summary took too long")),
        ]);
      } finally {
        await turn.cancel();
      }
      return await _reply(sessionId: session.id) ?? (throw StateError("Session ${session.id} wrote no summary"));
    } finally {
      if (sessionId case final created?) await _delete(sessionId: created);
    }
  }

  /// Completes [_Turn.future] at the first idle of [sessionId], or fails it
  /// when the session reports an error.
  _Turn _watchTurn({required String sessionId}) {
    final ended = Completer<void>();
    final subscription = _events.events.listen(
      (sourced) {
        final event = sourced.event;
        final payload = switch (event) {
          NormalizedTerminalHandoff(:final payload) => payload,
          final NormalizedBridgePayload payload => payload,
        };
        if (ended.isCompleted) return;
        switch (payload) {
          case NormalizedStatusEvent(sessionId: final idle, status: SessionStatusIdle()) ||
                  NormalizedOtherEvent(event: BridgeSseSessionIdle(sessionID: final idle))
              when idle == sessionId:
            if (event is NormalizedTerminalHandoff) {
              ended.completeError(StateError("The harness of session $sessionId stopped mid-turn"));
            } else {
              ended.complete();
            }
          case NormalizedOtherEvent(event: BridgeSseSessionError(:final sessionID)) when sessionID == sessionId:
            ended.completeError(StateError("Session $sessionId reported an error"));
          case NormalizedStatusEvent() ||
              NormalizedMessageEvent() ||
              NormalizedQueuedPromptsEvent() ||
              NormalizedQuotaInterruptionEvent() ||
              NormalizedOtherEvent():
            break;
        }
      },
      // A source error ends no turn; the orchestrator's own subscription
      // logs it as a warning.
      onError: (Object error) => Log.v("Summary watch of session $sessionId saw a source error: $error"),
    );
    // The turn can fail while its prompt is still being sent, before anyone
    // awaits it; later listeners still get the error.
    ended.future.ignore();
    return _Turn(future: ended.future, cancel: subscription.cancel);
  }

  /// The text of the agent's replies after the last user message of
  /// [sessionId], or null when it wrote none.
  Future<String?> _reply({required String sessionId}) async {
    // The live capture of the reply's parts can trail the idle event.
    try {
      await _history.backfillSession(sessionId: sessionId);
    } on Object catch (error, stackTrace) {
      Log.w("Could not refresh the history of session $sessionId; using stored history", error, stackTrace);
    }
    final messages = (await _history.getSessionMessages(
      sessionId: sessionId,
      window: const HistoryWindowAll(),
      attachmentDelivery: MessageAttachmentDelivery.storedReference,
      toolOutputDelivery: ToolOutputDelivery.inline,
      storedOnly: false,
      backgroundRefresh: false,
    )).messages;
    final lastUser = messages.lastIndexWhere((message) => message.info is MessageUser);
    final text = [
      for (final message in messages.skip(lastUser + 1))
        if (message.info case MessageAssistant())
          for (final part in message.parts)
            if (part case MessagePartText(:final text) when text.trim().isNotEmpty) text.trim(),
    ].join("\n\n");
    return text.isEmpty ? null : text;
  }

  Future<void> _delete({required String sessionId}) async {
    final CleanupResult result;
    try {
      result = await _deletion.deleteSession(
        sessionId: sessionId,
        deleteWorktree: true,
        force: true,
        deleteSessionFolder: true,
      );
    } on Object catch (error, stackTrace) {
      Log.w("Could not delete the summary session $sessionId; it stays hidden until a restart", error, stackTrace);
      return;
    }
    switch (result) {
      case CleanupSuccess():
        Log.i("Deleted the summary session $sessionId");
        _hidden.reveal(sessionId: sessionId);
      case CleanupRejected(:final rejection):
        Log.w("Could not delete the summary session $sessionId ($rejection); it stays hidden until a restart");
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

/// A watched turn: [future] completes at its end, and [cancel] ends the
/// watch.
final class const _Turn({required final Future<void> future, required final Future<void> Function() cancel});
