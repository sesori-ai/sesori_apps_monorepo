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
class VoiceSummaryService({
  required final ChatHistoryService _history,
  required final SessionRepository _sessions,
  required final VoiceSummaryRepository _summaries,
  required final SessionTranscriptMarkdownBuilder _markdown,
  required final Clock _clock,
}) {
  final Map<String, ({String newestMessageId, GeneratedVoiceSummary summary})> _cache = {};

  /// Aborts a summary being written, and every later one.
  void beginShutdown() => _summaries.beginShutdown();

  /// The summary of session [sessionId], or null when it has no messages.
  /// Throws when the session is unknown or the summary can't be written.
  Future<VoiceSummary?> summarize({required String sessionId}) async {
    final newest = await _messages(sessionId: sessionId, window: const HistoryWindowNewest(limit: 1, before: null));
    final newestMessageId = newest.lastOrNull?.info.id;
    if (newestMessageId == null) return null;

    final cached = _cache[sessionId];
    if (cached != null && cached.newestMessageId == newestMessageId) {
      return (summary: cached.summary.summary, generationMs: cached.summary.generationMs, fromCache: true);
    }

    final session =
        await _sessions.getCatalogSession(sessionId: sessionId) ??
        (throw StateError("Session $sessionId is not stored"));
    final messages = await _messages(sessionId: sessionId, window: const HistoryWindowAll());
    final generated = await _summaries.generateSummary(
      transcript: _markdown.build(
        session: session,
        harnessName: session.pluginId,
        exportedAt: _clock.now(),
        messages: messages,
      ),
    );
    _cache[sessionId] = (newestMessageId: newestMessageId, summary: generated);
    return (summary: generated.summary, generationMs: generated.generationMs, fromCache: false);
  }

  Future<List<MessageWithParts>> _messages({required String sessionId, required HistoryWindow window}) async {
    final page = await _history.getSessionMessages(
      sessionId: sessionId,
      window: window,
      attachmentDelivery: MessageAttachmentDelivery.storedReference,
      // One line per tool is enough for a summary, and leaves more of the
      // conversation within the transcript cap.
      toolOutputDelivery: ToolOutputDelivery.onExpand,
      storedOnly: false,
      backgroundRefresh: false,
    );
    return page.messages;
  }
}
