import "package:acp_plugin/acp_plugin.dart";
import "package:sesori_plugin_interface/sesori_plugin_interface.dart";

import "../models/hermes_session_update_dto.dart";

/// Hermes's replay: the standard ACP history, with each compaction summary
/// shown as a compaction row.
///
/// Hermes compacts a session in place and sends no live sign of an automatic
/// compaction (verified v0.21.5). Its history then replays the summary in
/// place of the compacted turns, as a chunk marked
/// `_meta.hermes.compactionSummary` (`acp_adapter/history.py`). The chunk is
/// written for the model, so the row keeps only the summary body.
///
/// When neither role fits between the rows around the summary, Hermes folds it
/// into the message after it (`_merge_summary_into_tail_row`, v1.1.2). That
/// message then replays as one of its own, after the summary's row.
class HermesSessionReplayCollector({
  required final String sessionId,
  required final AcpReplayCollector standardCollector,
}) implements AcpSessionReplayCollector {
  // The start of `SUMMARY_PREFIX` and `_SUMMARY_END_MARKER`, and
  // `_MERGED_PRIOR_CONTEXT_HEADER` and `_MERGED_SUMMARY_DELIMITER`
  // (`session_rules/turns.py`).
  static const _summaryStart = "[CONTEXT COMPACTION";
  static const _summaryEnd = "--- END OF CONTEXT SUMMARY";
  static const _priorContextStart = "[PRIOR CONTEXT — for reference only; not a new message]";
  static const _priorContextEnd = "[END OF PRIOR CONTEXT — COMPACTION SUMMARY BELOW]";

  var _summaries = 0;

  @override
  void consumeNotification({required AcpNotification notification}) {
    final summary = _summaryIn(notification: notification);
    if (summary == null) {
      _consumeMessage(notification: notification);
      return;
    }
    // The replay's position names the row, so every reload keeps its id.
    final messageId = "$sessionId-compaction-${_summaries++}";
    standardCollector.upsertAssistantMessage(
      messageId: messageId,
      parts: [
        PluginMessagePart.compaction(
          id: "$messageId-part",
          sessionID: sessionId,
          messageID: messageId,
          compactionState: .completed(summary: summaryBody(text: summary.text), freedTokens: null, trigger: null),
        ),
      ],
      time: null,
    );
    if (summary.message case final message?) _consumeMessage(notification: message);
  }

  void _consumeMessage({required AcpNotification notification}) {
    // Hermes replays each stored user message as one chunk without a
    // `messageId` (`acp_adapter/history.py`), so none continues another.
    if (notification.params["update"] case {"sessionUpdate": "user_message_chunk"}) {
      standardCollector.startUserMessage();
    }
    standardCollector.consumeNotification(notification: notification);
  }

  /// The summary a marked chunk carries and the message folded into it, or
  /// null for a chunk to show as it is.
  static ({String text, AcpNotification? message})? _summaryIn({required AcpNotification notification}) {
    final update = notification.params["update"];
    if (notification.method != AcpMethods.sessionUpdate || update is! Map<String, dynamic>) return null;
    final isUser = update["sessionUpdate"] == "user_message_chunk";
    if (!isUser && update["sessionUpdate"] != "agent_message_chunk") return null;
    final HermesSessionUpdateDto dto;
    try {
      dto = HermesSessionUpdateDto.fromJson(update);
    } on Object catch (error, stackTrace) {
      Log.w("[hermes] read a replayed chunk without its compaction marker", error, stackTrace);
      return null;
    }
    final text = dto.content?.text;
    if (text == null || dto.content?.type != "text") return null;
    final marker = dto.meta?.hermes;
    final ({String summary, String message})? split;
    if (marker?.containsCompactionSummary ?? false) {
      split = _splitMessageBeforeSummary(text: text);
    } else if (marker?.compactionSummary ?? false) {
      split = _splitMessageAfterSummary(text: text) ?? (isUser ? null : (summary: text, message: ""));
    } else {
      return null;
    }
    // Hermes marks a user message by its text alone, so one that only starts
    // like a summary is the user's own and stays whole.
    if (split == null) return null;
    return (
      text: split.summary,
      message: split.message.isEmpty
          ? null
          : AcpNotification(
              method: notification.method,
              params: {
                ...notification.params,
                "update": {
                  ...update,
                  "content": {"type": "text", "text": split.message},
                },
              },
            ),
    );
  }

  static ({String summary, String message})? _splitMessageAfterSummary({required String text}) {
    if (!text.startsWith(_summaryStart)) return null;
    final end = text.indexOf(_summaryEnd);
    if (end < 0) return null;
    final lineEnd = text.indexOf("\n", end);
    return (summary: text, message: lineEnd < 0 ? "" : text.substring(lineEnd + 1).trim());
  }

  static ({String summary, String message})? _splitMessageBeforeSummary({required String text}) {
    // The last one: the message before it can quote the delimiter.
    final end = text.lastIndexOf(_priorContextEnd);
    if (!text.startsWith(_priorContextStart) || end < _priorContextStart.length) return null;
    return (
      summary: text.substring(end + _priorContextEnd.length).trim(),
      message: text.substring(_priorContextStart.length, end).trim(),
    );
  }

  @override
  List<PluginMessageWithParts> buildWithAssistantSelection({
    required String? modelId,
    required String? providerId,
    required String? variant,
  }) => standardCollector.buildWithAssistantSelection(modelId: modelId, providerId: providerId, variant: variant);

  /// The summary without Hermes's one-line instructions to the model before it
  /// and its end marker after it (`session_rules/turns.py::SUMMARY_PREFIX`,
  /// `_SUMMARY_END_MARKER`).
  static String? summaryBody({required String text}) {
    var body = text;
    if (body.startsWith(_summaryStart)) {
      final lineEnd = body.indexOf("\n");
      body = lineEnd < 0 ? "" : body.substring(lineEnd + 1);
    }
    final end = body.indexOf(_summaryEnd);
    if (end >= 0) body = body.substring(0, end);
    body = body.trim();
    return body.isEmpty ? null : body;
  }
}
