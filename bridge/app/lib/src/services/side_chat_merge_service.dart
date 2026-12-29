import "dart:async";

import "package:sesori_bridge_foundation/sesori_bridge_foundation.dart" show SessionNoticeSideChatMerge;
import "package:sesori_plugin_interface/sesori_plugin_interface.dart"
    show Log, PluginOperationException, PluginSideExchange;
import "package:sesori_shared/sesori_shared.dart";

import "../repositories/models/kept_notice.dart";
import "../repositories/models/session_notice.dart";
import "../repositories/models/session_operation.dart";
import "../repositories/models/side_question_ask_result.dart";
import "../repositories/session_repository.dart";
import "../repositories/side_chat_repository.dart";
import "archived_session_validator.dart";
import "kept_notice_service.dart";
import "session_notice_service.dart";

/// Merges a side chat into its session: the session's harness summarizes the
/// chat as one more side question, and the summary reaches the session as a
/// Sesori notice.
///
/// [merge] answers once the request is valid; the summary and the delivery
/// run on afterwards, so they finish when the app closes. The summarizing
/// question is not stored as an exchange. When the harness refuses or fails,
/// the chat's own exchanges go in place of a summary. A bridge restart loses
/// a summary still being written; the notice itself is kept until it is sent.
///
/// Logs never carry question, answer or summary text.
class SideChatMergeService({
  required final ArchivedSessionValidator _archivedSessionValidator,
  required final SessionRepository _sessionRepository,
  required final SideChatRepository _sideChatRepository,
  required final KeptNoticeService _notices,
}) {
  /// What the harness is asked, with the side chat as its history.
  static const summaryInstruction =
      "This side conversation is about to be merged into the main conversation. Summarize what from it matters "
      "for the main conversation now, given where the main conversation stands: decisions, findings, open "
      "questions and anything the user asked for. Leave out what the main conversation already covers. Keep it "
      "short. Start directly with the summary, with no preamble or closing remarks. Markdown is allowed.";

  /// What the agent reads beside the merged summary or raw exchanges.
  static const guidance =
      "The user merged a side conversation they had about this session into this chat. The text above is its "
      "summary, or its own exchanges when no summary could be made. Take it into account as context from the "
      "user. If it asks for nothing new, acknowledge it in one short line and carry on.";

  /// The rough size of the raw exchanges sent when there is no summary.
  static const rawExchangesMaxLength = 6000;

  static const _exchangeSeparator = "\n\n---\n\n";

  Future<void> merge({required MergeSideChatRequest request}) async {
    final MergeSideChatRequest(:sessionId, :sideChatId) = request;
    final storedSession = await _archivedSessionValidator.requireNotArchived(sessionId: sessionId);
    if (storedSession == null) {
      throw PluginOperationException.notFound(
        operation: SessionOperation.mergeSideChat.name,
        message: "session $sessionId was not found",
      );
    }
    if (storedSession.parentSessionId != null) {
      throw PluginOperationException(
        operation: SessionOperation.mergeSideChat.name,
        statusCode: 400,
        message: "session $sessionId is a sub-agent session; side chats belong to its root session",
      );
    }
    final exchanges = await _sideChatRepository.historyFor(sessionId: sessionId, sideChatId: sideChatId);
    if (exchanges.isEmpty) {
      throw PluginOperationException.notFound(
        operation: SessionOperation.mergeSideChat.name,
        message: "side chat $sideChatId of session $sessionId was not found",
      );
    }
    unawaited(
      _summarizeAndDeliver(
        sessionId: sessionId,
        pluginId: storedSession.pluginId,
        sideChatId: sideChatId,
        exchanges: exchanges,
      ),
    );
  }

  Future<void> _summarizeAndDeliver({
    required String sessionId,
    required String pluginId,
    required String sideChatId,
    required List<PluginSideExchange> exchanges,
  }) async {
    final subject = "side chat $sideChatId (exchanges: ${exchanges.length}) into session $sessionId ($pluginId)";
    try {
      final merged = await _summarize(sessionId: sessionId, exchanges: exchanges);
      await _notices.deliver(
        sessionId: sessionId,
        timing: SessionNoticeTiming.derived,
        kind: KeptNoticeKind.sideChatMerge,
        notice: SessionNotice(
          summary: merged.text,
          guidance: guidance,
          reference: SessionNoticeSideChatMerge(exchangeCount: exchanges.length),
          detail: null,
        ),
        secretId: null,
      );
      switch (merged) {
        case _Summarized():
          Log.i("Merged $subject as a summary");
        case _RefusedRaw(:final reason):
          Log.i("Merged $subject as raw exchanges after a ${reason.name} refusal");
        case _FailedRaw(:final error, :final stackTrace):
          Log.w(
            "Merged $subject as raw exchanges after a ${error.runtimeType} from the summary",
            error,
            stackTrace,
          );
      }
    } on Object catch (error, stackTrace) {
      Log.w("Failed to merge $subject", error, stackTrace);
    }
  }

  /// The summary the harness writes, or the raw exchanges when it refuses or
  /// fails.
  Future<_MergedText> _summarize({required String sessionId, required List<PluginSideExchange> exchanges}) async {
    try {
      final result = await _sessionRepository.askSideQuestion(
        sessionId: sessionId,
        question: summaryInstruction,
        history: exchanges,
      );
      return switch (result) {
        SideQuestionAnswered(:final text) => _Summarized(text: text),
        SideQuestionRefused(:final reason) => _RefusedRaw(
          text: rawExchanges(exchanges: exchanges),
          reason: reason,
        ),
      };
    } on Object catch (error, stackTrace) {
      return _FailedRaw(
        text: rawExchanges(exchanges: exchanges),
        error: error,
        stackTrace: stackTrace,
      );
    }
  }

  /// [exchanges] as Markdown question and answer blocks, oldest first, within
  /// about [rawExchangesMaxLength] characters: the oldest are left out first,
  /// and the newest alone is cut short when it is still too long.
  static String rawExchanges({required List<PluginSideExchange> exchanges}) {
    final newestFirst = <String>[];
    var length = 0;
    for (final exchange in exchanges.reversed) {
      final block = _exchangeBlock(question: exchange.question, answer: exchange.answer);
      if (newestFirst.isEmpty) {
        final kept = block.length <= rawExchangesMaxLength
            ? block
            : "${block.substring(0, rawExchangesMaxLength - 1)}…";
        newestFirst.add(kept);
        length = kept.length;
        continue;
      }
      length += _exchangeSeparator.length + block.length;
      if (length > rawExchangesMaxLength) break;
      newestFirst.add(block);
    }
    final leftOut = exchanges.length - newestFirst.length;
    return [
      if (leftOut > 0) "_${leftOut == 1 ? "1 earlier exchange" : "$leftOut earlier exchanges"} left out._",
      ...newestFirst.reversed,
    ].join(_exchangeSeparator);
  }

  static String _exchangeBlock({required String question, required String answer}) =>
      "**Q:** $question\n\n**A:** $answer";
}

/// The text a merge sends, and how it came about.
sealed class const _MergedText() {
  String get text;
}

final class const _Summarized({@override required final String text}) extends _MergedText;

final class const _RefusedRaw({
  @override required final String text,
  required final SideQuestionRefusal reason,
}) extends _MergedText;

final class const _FailedRaw({
  @override required final String text,
  required final Object error,
  required final StackTrace stackTrace,
}) extends _MergedText;
