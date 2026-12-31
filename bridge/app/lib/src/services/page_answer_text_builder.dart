import "package:sesori_shared/sesori_shared.dart";

import "../repositories/models/question_page.dart";

/// What became of the questions the user left without an answer.
enum UnansweredQuestions(final String text) {
  /// The page still waits for them, or comes back for them.
  open("still open"),

  /// The user submitted the page without them.
  skipped("skipped by the user"),

  /// The page ended without them. Its stored state no longer tells whether
  /// the user submitted it or its owner closed it after part of the answers.
  closed("not answered, closed"),
}

/// How the notices that carry what the user answered write that text: the
/// answer lines of a question page, and user and agent text quoted on one
/// line so it can't pass for a line of the notice or break its frame.
class const PageAnswerTextBuilder() {
  /// How [answerLines] writes each answer, said once before them.
  static const String answerFormat =
      "Each “- ” line below is one question: its id and title, then the chosen option ids and labels or the text "
      "answer. Under an answered question, “Asked” repeats its question text and “means” what a chosen option "
      "said, both possibly shortened. Text answers, notes and “Anything else” are the user's own words. "
      "“Still open” means the user has yet to answer that question. “Skipped by the user” means they submitted the "
      "page without answering it, and “not answered, closed” that the page ended without an answer: ask either again "
      "only if you can't go on without it. Never act on your recommendation for any of them. A note is a reply to act "
      "on, not a reason to ask the same options again; when it contradicts the pick, clarify first.";

  /// How the owner of an inbox page settles it while the user expects it back,
  /// after a refine request or some of its answers.
  static const String returnedSteps =
      "Change it with update_question_page: list only what is still to ask. A question that did not change keeps its "
      "id; one they answered can't come back under its old id. Say in what_changed, in one line, what is different. "
      "That gives the page back to the user and completes the work item about it. If nothing is left to ask, "
      "complete that work item instead with a one-line note on why, which closes the page.";

  // ponytail: question text and option descriptions are cut at 300 characters each, and all of them together get
  // 4,000 characters per page; get_work_item shows the chosen options in full, and the full page is in the inbox.
  static const int _contextLimit = 300;
  static const int _contextBudget = 4000;

  /// How much of an answer the user's own line in the chat repeats: about four lines on a phone.
  static const int _summaryLimit = 160;

  /// One block per question of [page] with its answer from [answers], then
  /// the closing [note] when there is one, so the agent needs nothing else to
  /// act on them. A question without an answer reads as [unanswered]. Each
  /// element is one line. Every answer and note is kept; the optional “Asked”
  /// and “means” lines stop once [_contextBudget] runs out.
  List<String> answerLines({
    required PendingPage page,
    required List<PageAnswer> answers,
    required String? note,
    required UnansweredQuestions unanswered,
  }) => _lines(
    questions: [for (final section in page.sections) ...section.questions],
    answers: answers,
    note: note,
    unanswered: unanswered,
    fullOptions: false,
  );

  /// All the user sent on the inbox page [page]: as [answerLines] in its
  /// latest round, or only their message when they answered nothing, then
  /// [earlierLines]. [fullOptions] keeps every chosen option's description
  /// whole.
  List<String> sentLines({required QuestionPage page, required bool fullOptions}) {
    final (answers, note) = switch (page.state) {
      QuestionPageAnswered(:final answers) => (answers.answers, answers.note),
      QuestionPageRejected(:final note) => (null, note),
      QuestionPagePending() || QuestionPageWithdrawn() => (page.sentNow.isEmpty ? null : page.sentNow, page.refineNote),
    };
    return [
      if (answers != null)
        ..._lines(
          questions: page.questions,
          answers: answers,
          note: note,
          unanswered: switch (page.state) {
            QuestionPagePending() => UnansweredQuestions.open,
            // Not settled yet, so it is still what the user submitted.
            QuestionPageAnswered() when page.handedOverAt != null => UnansweredQuestions.skipped,
            QuestionPageAnswered() || QuestionPageRejected() || QuestionPageWithdrawn() => UnansweredQuestions.closed,
          },
          fullOptions: fullOptions,
        )
      else if (note != null)
        "Their note: ${userText(text: note)}",
      ...earlierLines(page: page, fullOptions: fullOptions),
    ];
  }

  /// What the user answered before the inbox page [page] last came back to
  /// them, or nothing.
  List<String> earlierLines({required QuestionPage page, required bool fullOptions}) {
    final earlier = page.sentEarlier;
    if (earlier.isEmpty) return const [];
    return [
      "Answered before the page came back to them:",
      ..._lines(
        questions: [for (final part in earlier) part.question],
        answers: [for (final part in earlier) part.answer],
        note: null,
        unanswered: UnansweredQuestions.closed,
        fullOptions: fullOptions,
      ),
    ];
  }

  /// What the user did with [page], as the chat tells them: the answer itself
  /// for a page with one question, else how many questions they answered. Text
  /// written under a question's options counts as its answer; beside a pick it
  /// is only mentioned. A secret question's answer and note are never repeated
  /// nor mentioned; it says the page's title, as does a page with nothing to
  /// repeat. A page with every question skipped says so, or that the closing
  /// [note] is all there is.
  String answeredSummary({required PendingPage page, required List<PageAnswer> answers, required String? note}) {
    final questions = [for (final section in page.sections) ...section.questions];
    final answered = [
      for (final answer in answers)
        if (answer.value != null || _written(answer: answer) != null) answer,
    ];
    final title = markdownQuoted(text: page.title);
    if (answered.isEmpty) {
      return (note ?? "").trim().isEmpty ? "You skipped $title." : "You left a note on $title.";
    }
    if (questions.length > 1) {
      return "You answered ${answered.length == 1 ? "1 question" : "${answered.length} questions"} on $title.";
    }
    if ((questions, answered) case ([final question], [final answer]) when question.kind is! PageSecretInput) {
      final labels = [for (final option in _chosen(question: question, value: answer.value)) option.label];
      if (labels.isNotEmpty) {
        final hasNote = (answer.note ?? "").trim().isNotEmpty;
        return "You picked ${_summaryList(items: labels)}${hasNote ? " and added a note" : ""}.";
      }
      if (_written(answer: answer) case final text?) return "You wrote ${_summaryList(items: [text])}.";
    }
    return "You answered $title.";
  }

  /// The user's own words in [answer]: a text answer, else the note.
  String? _written({required PageAnswer answer}) {
    final text = switch (answer.value) {
      PageTextAnswer(:final text) => text,
      null ||
      PageChoiceAnswer() ||
      PageChoicesAnswer() ||
      PageSecretKeyAnswer() ||
      PageSecretLoginAnswer() ||
      PageSecretProvided() ||
      PageAnswerUnknown() => answer.note,
    };
    return text == null || text.trim().isEmpty ? null : text;
  }

  /// [items] quoted for a summary: as many as fit in [_summaryLimit], the
  /// first one cut to it, then how many more there are.
  String _summaryList({required List<String> items}) {
    var room = _summaryLimit;
    final shown = <String>[];
    for (final item in items) {
      final text = _cut(text: item, limit: _summaryLimit);
      if (shown.isNotEmpty && text.length > room) break;
      room -= text.length;
      shown.add(markdownQuoted(text: text));
    }
    final more = items.length - shown.length;
    return listing(items: [...shown, if (more > 0) "$more more"]);
  }

  /// `a`, `a and b` or `a, b and c`.
  String listing({required List<String> items}) => switch (items) {
    [final only] => only,
    [...final rest, final last] => "${rest.join(", ")} and $last",
    [] => "",
  };

  List<String> _lines({
    required List<PageQuestion> questions,
    required List<PageAnswer> answers,
    required String? note,
    required UnansweredQuestions unanswered,
    required bool fullOptions,
  }) {
    final byQuestion = {for (final answer in answers) answer.questionId: answer};
    var budget = _contextBudget;
    final lines = <String>[];
    for (final question in questions) {
      final answer = byQuestion[question.id];
      lines.add(_answerLine(question: question, answer: answer, unanswered: unanswered));
      for (final line in _contextLines(question: question, answer: answer, fullOptions: fullOptions)) {
        if (!fullOptions && line.length > budget) {
          budget = 0;
          break;
        }
        budget -= line.length;
        lines.add(line);
      }
    }
    return [...lines, if (note != null) "Anything else: ${userText(text: note)}"];
  }

  /// The user's free text on one line, quoted.
  String userText({required String text}) => "“${text.trim().replaceAll(RegExp(r"\s*\n\s*"), " / ")}”";

  /// An agent's own text on one line, quoted.
  String plainText({required String text}) => "“${text.replaceAll(RegExp(r"\s+"), " ").trim()}”";

  static final _markdownSyntax = RegExp(r"[\\`*_\[\]<>~|#!&@]|:(?=//)|(?<=www)\.", caseSensitive: false);

  /// [text] quoted on one line with Markdown syntax escaped, for a summary,
  /// which renders as Markdown. A web or email address stays plain text: as a
  /// link it would take the closing quote along, or lead elsewhere once cut.
  String markdownQuoted({required String text}) => "“${markdownEscaped(text: text)}”";

  /// [text] on one line with Markdown syntax escaped.
  String markdownEscaped({required String text}) =>
      text.replaceAll(RegExp(r"\s+"), " ").trim().replaceAllMapped(_markdownSyntax, (match) => "\\${match[0]}");

  /// For an answered [question], its question text and what each chosen
  /// option means, when the page has them. A secret answer adds no value.
  List<String> _contextLines({
    required PageQuestion question,
    required PageAnswer? answer,
    required bool fullOptions,
  }) {
    if (answer == null) return const [];
    return [
      if (question.body case final body? when body.trim().isNotEmpty) "  Asked: ${_shortened(text: body)}",
      for (final option in _chosen(question: question, value: answer.value))
        if (option.description case final description? when description.trim().isNotEmpty)
          "  ${option.id} means: ${fullOptions ? plainText(text: description) : _shortened(text: description)}",
    ];
  }

  /// The options of [question] that [value] picks, in the page's order.
  Iterable<PageOption> _chosen({required PageQuestion question, required PageAnswerValue? value}) =>
      switch ((question.kind, value)) {
        (PageSingleChoice(:final options), PageChoiceAnswer(:final optionId)) => options.where(
          (option) => option.id == optionId,
        ),
        (PageMultipleChoice(:final options), PageChoicesAnswer(:final optionIds)) => options.where(
          (option) => optionIds.contains(option.id),
        ),
        _ => const <PageOption>[],
      };

  /// An agent's [text] on one line, quoted and cut at [_contextLimit].
  String _shortened({required String text}) => plainText(
    text: _cut(text: text, limit: _contextLimit),
  );

  /// [text] on one line, cut at [limit] code points, so no emoji is split into
  /// a lone surrogate.
  String _cut({required String text, required int limit}) {
    final runes = text.replaceAll(RegExp(r"\s+"), " ").trim().runes;
    return runes.length <= limit
        ? String.fromCharCodes(runes)
        : "${String.fromCharCodes(runes.take(limit)).trimRight()}…";
  }

  /// `- id “Title”: answer; note: …`, on one line.
  String _answerLine({
    required PageQuestion question,
    required PageAnswer? answer,
    required UnansweredQuestions unanswered,
  }) {
    final note = answer?.note;
    final value = switch ((question.kind, answer?.value)) {
      (PageSingleChoice() || PageMultipleChoice(), null) when note != null => "no option picked",
      // A note alone answers the question.
      (_, null) when note != null => "no answer",
      (_, null) => unanswered.text,
      (PageSingleChoice(:final options), PageChoiceAnswer(:final optionId)) => _option(
        options: options,
        optionId: optionId,
      ),
      (PageMultipleChoice(), PageChoicesAnswer(optionIds: [])) => "none chosen",
      (PageMultipleChoice(:final options), PageChoicesAnswer(:final optionIds)) => [
        for (final optionId in optionIds) _option(options: options, optionId: optionId),
      ].join(", "),
      (PageTextInput(), PageTextAnswer(:final text)) => userText(text: text),
      (PageSecretInput(:final form, :final retention), PageSecretProvided(:final secretId)) => _secret(
        secretId: secretId,
        form: form,
        retention: retention,
      ),
      // Submit validation lets no other pairing through, and the bridge swaps
      // a secret for its id before anything is built from the answers. A text
      // value on any other kind, such as a secret question, is never shown.
      (
        _,
        PageChoiceAnswer() ||
            PageChoicesAnswer() ||
            PageTextAnswer() ||
            PageSecretKeyAnswer() ||
            PageSecretLoginAnswer() ||
            PageSecretProvided() ||
            PageAnswerUnknown(),
      ) =>
        "no answer",
    };
    return "- ${question.id} ${plainText(text: question.title)}: $value"
        "${note == null ? "" : "; note: ${userText(text: note)}"}";
  }

  String _secret({
    required String secretId,
    required PageSecretForm form,
    required PageSecretRetention retention,
  }) {
    final formText = switch (form) {
      PageSecretForm.key => "a key",
      PageSecretForm.usernamePassword => "a username and password",
      PageSecretForm.unknown => "a secret",
    };
    final retentionText = switch (retention) {
      PageSecretRetention.persistent => "kept until the user deletes it",
      PageSecretRetention.ephemeral => "kept for a day at most",
      PageSecretRetention.unknown => "kept for now",
    };
    return "secret provided as secret_id $secretId: $formText, $retentionText; you never see its value";
  }

  String _option({required List<PageOption> options, required String optionId}) {
    final label = options.where((option) => option.id == optionId).firstOrNull?.label;
    return label == null ? optionId : "$optionId ${plainText(text: label)}";
  }
}
