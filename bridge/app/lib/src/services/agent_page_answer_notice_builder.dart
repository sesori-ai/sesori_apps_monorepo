import "package:sesori_bridge_foundation/sesori_bridge_foundation.dart" show SessionNoticePage;
import "package:sesori_shared/sesori_shared.dart";

import "../repositories/models/session_notice.dart";
import "page_answer_text_builder.dart";

/// What the session that sent a page is told once the user settled it: a
/// short line for the user and the agent's guidance.
class const AgentPageAnswerNoticeBuilder({required final PageAnswerTextBuilder _text}) {
  /// The user submitted [page] with [answers] and the closing [note]. The
  /// guidance carries every answer in full, one line per question, so the
  /// agent needs nothing else to act on it.
  SessionNotice answered({required PendingPage page, required List<PageAnswer> answers, required String? note}) {
    return SessionNotice(
      summary: _text.answeredSummary(page: page, answers: answers, note: note),
      guidance: [
        if (page.displaySessionId != null) "Sub-agent session ${page.sessionId} sent this page.",
        "The user answered the page ${_text.plainText(text: page.title)}.",
        PageAnswerTextBuilder.answerFormat,
        ..._text.answerLines(page: page, answers: answers, note: note, unanswered: UnansweredQuestions.skipped),
        "Act on the answers, and acknowledge them in one short line.",
      ].join("\n"),
      reference: SessionNoticePage(requestId: page.id),
      detail: null,
    );
  }

  /// The user closed [page] without answering.
  SessionNotice dismissed({required PendingPage page}) {
    return SessionNotice(
      summary: "You closed ${_text.markdownQuoted(text: page.title)} without answering.",
      guidance: [
        if (page.displaySessionId != null) "Sub-agent session ${page.sessionId} sent this page.",
        "The user closed the page without answering it. Don't send it again unless they ask.",
        "Reply in one short line.",
      ].join(" "),
      reference: SessionNoticePage(requestId: page.id),
      detail: null,
    );
  }
}
