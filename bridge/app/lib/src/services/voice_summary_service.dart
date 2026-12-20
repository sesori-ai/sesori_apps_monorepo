import "package:clock/clock.dart";
import "package:sesori_shared/sesori_shared.dart";

import "../repositories/mappers/session_transcript_markdown_builder.dart";
import "../repositories/models/history_window.dart";
import "../repositories/session_repository.dart";
import "../repositories/voice_summary_repository.dart";
import "chat_history_service.dart";

typedef VoiceSummary = ({String summary, int generationMs, bool fromCache});

/// Summarizes a session's conversation for a voice session, so the voice
/// agent knows what was discussed beyond the few recent messages it starts
/// with.
///
/// Keeps the last summary written for each session in memory, keyed by the
/// newest message it covered. A later request on an unchanged conversation
/// gets it at once; a new message makes the next request write a new one.
/// A failed summary is not kept.
///
/// The voice tap starts a summary and the voice agent's tool asks for it
/// seconds later, so a request that finds the same summary still being
/// written waits for it instead of writing another. A failed one is not
/// shared with later requests.
class VoiceSummaryService({
  required final ChatHistoryService _history,
  required final SessionRepository _sessions,
  required final VoiceSummaryRepository _summaries,
  required final SessionTranscriptMarkdownBuilder _markdown,
  required final Clock _clock,
}) {
  final Map<String, ({_NewestMessage newest, GenerateVoiceSummaryResponse summary})> _cache = {};
  final Map<String, ({_NewestMessage newest, Future<GenerateVoiceSummaryResponse> summary})> _inFlight = {};

  /// Aborts a summary being written, and every later one.
  void beginShutdown() => _summaries.beginShutdown();

  /// The summary of session [sessionId], or null when it has no messages.
  /// Throws when the session is unknown or the summary can't be written.
  Future<VoiceSummary?> summarize({required String sessionId}) async {
    final newestMessages = await _messages(
      sessionId: sessionId,
      window: const HistoryWindowNewest(limit: 1, before: null),
    );
    final newestMessage = newestMessages.lastOrNull?.info;
    if (newestMessage == null) return null;
    // A reply still being written keeps its id when it finishes, so its
    // completion time is part of the key.
    final _NewestMessage newest = (id: newestMessage.id, completedAt: newestMessage.time?.completed);

    final cached = _cache[sessionId];
    if (cached != null && cached.newest == newest) {
      return (summary: cached.summary.summary, generationMs: cached.summary.generationMs, fromCache: true);
    }

    final inFlight = _inFlight[sessionId];
    if (inFlight != null && inFlight.newest == newest) {
      final generated = await inFlight.summary;
      return (summary: generated.summary, generationMs: generated.generationMs, fromCache: false);
    }

    final generation = _generate(sessionId: sessionId);
    _inFlight[sessionId] = (newest: newest, summary: generation);
    try {
      final generated = await generation;
      // A newer request may have started meanwhile; only it fills the cache.
      if (identical(_inFlight[sessionId]?.summary, generation)) {
        _cache[sessionId] = (newest: newest, summary: generated);
      }
      return (summary: generated.summary, generationMs: generated.generationMs, fromCache: false);
    } finally {
      if (identical(_inFlight[sessionId]?.summary, generation)) _inFlight.remove(sessionId);
    }
  }

  Future<GenerateVoiceSummaryResponse> _generate({required String sessionId}) async {
    final session =
        await _sessions.getCatalogSession(sessionId: sessionId) ??
        (throw StateError("Session $sessionId is not stored"));
    final messages = await _messages(sessionId: sessionId, window: const HistoryWindowAll());
    return await _summaries.generateSummary(
      transcript: _markdown.build(
        session: session,
        harnessName: session.pluginId,
        exportedAt: _clock.now(),
        messages: [for (final message in messages) _withoutToolOutput(message: message)],
      ),
    );
  }

  Future<List<MessageWithParts>> _messages({required String sessionId, required HistoryWindow window}) async {
    final page = await _history.getSessionMessages(
      sessionId: sessionId,
      window: window,
      attachmentDelivery: MessageAttachmentDelivery.storedReference,
      toolOutputDelivery: ToolOutputDelivery.onExpand,
      storedOnly: false,
      backgroundRefresh: false,
    );
    return page.messages;
  }

  /// [message] with every tool call reduced to its one line: no output or
  /// error, even from a running tool, which the history keeps in full. That
  /// is enough for a summary and leaves more of the conversation within the
  /// transcript cap.
  static MessageWithParts _withoutToolOutput({required MessageWithParts message}) => message.copyWith(
    parts: [
      for (final part in message.parts)
        switch (part) {
          MessagePartTool(state: ToolStateFull(:final status, :final title, :final shellCommand, :final attachments)) =>
            part.copyWith(
              state: ToolState.summary(
                status: status,
                title: title,
                shellCommand: shellCommand,
                attachments: attachments,
              ),
            ),
          _ => part,
        },
    ],
  );
}

typedef _NewestMessage = ({String id, int? completedAt});
