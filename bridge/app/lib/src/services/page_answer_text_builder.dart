import "package:sesori_shared/sesori_shared.dart";

import "../repositories/models/question_page.dart";

/// How the notices that carry what the user answered write that text: the
/// answer lines of a question page, and user and agent text quoted on one
/// line so it can't pass for a line of the notice or break its frame.
class const PageAnswerTextBuilder() {
  /// How [answerLines] writes each answer, said once before them.
  static const String answerFormat =
      "Each “- ” line below is one question: its id and title, then the chosen option ids and labels or the text "
      "answer. Under an answered question, “Asked” repeats its question text and “means” what a chosen option "
      "said, both possibly shortened. Text answers, notes and “Anything else” are the user's own words. A question "
      "with no answer and no note is still open: don't act on your recommendation. A note is a reply to act on, not "
      "a reason to ask the same options again; when it contradicts the pick, clarify first.";

  /// How the owner of an inbox page settles it while the user expects it back,
  /// after a refine request or some of its answers.
  static const String returnedSteps =
      "Change it with update_question_page: list only what is still to ask. A question that did not change keeps its "
      "id; one they answered can't come back under its old id. Say in what_changed, in one line, what is different. "
      "That gives the page back to the user and completes the work item about it. If nothing is left to ask, "
      "complete that work item instead with a one-line note on why, which closes the page.";

  // ponytail: question text and option descriptions are cut at 300 characters each, and all of them together get
  // 4,000 characters per page; the full page is in the inbox.
  static const int _contextLimit = 300;
  static const int _contextBudget = 4000;

  /// One block per question of [page] with its answer from [answers], then
  /// the closing [note] when there is one, so the agent needs nothing else to
  /// act on them. Each element is one line. Every answer and note is kept;
  /// the optional “Asked” and “means” lines stop once [_contextBudget] runs
  /// out.
  List<String> answerLines({required PendingPage page, required List<PageAnswer> answers, required String? note}) =>
      _lines(
        questions: [for (final section in page.sections) ...section.questions],
        answers: answers,
        note: note,
      );

  /// All the user sent on the inbox page [page]: as [answerLines] in its
  /// latest round, or only their message when they answered nothing, then
  /// [earlierLines].
  List<String> sentLines({required QuestionPage page}) {
    final (answers, note) = switch (page.state) {
      QuestionPageAnswered(:final answers) => (answers.answers, answers.note),
      QuestionPageRejected(:final note) => (null, note),
      QuestionPagePending() || QuestionPageWithdrawn() => (page.sentNow.isEmpty ? null : page.sentNow, page.refineNote),
    };
    return [
      if (answers != null)
        ...answerLines(page: page.page, answers: answers, note: note)
      else if (note != null)
        "Their note: ${userText(text: note)}",
      ...earlierLines(page: page),
    ];
  }

  /// What the user answered before the inbox page [page] last came back to
  /// them, or nothing.
  List<String> earlierLines({required QuestionPage page}) {
    final earlier = page.sentEarlier;
    if (earlier.isEmpty) return const [];
    return [
      "Answered before the page came back to them:",
      ..._lines(
        questions: [for (final part in earlier) part.question],
        answers: [for (final part in earlier) part.answer],
        note: null,
      ),
    ];
  }

  List<String> _lines({
    required List<PageQuestion> questions,
    required List<PageAnswer> answers,
    required String? note,
  }) {
    final byQuestion = {for (final answer in answers) answer.questionId: answer};
    var budget = _contextBudget;
    final lines = <String>[];
    for (final question in questions) {
      final answer = byQuestion[question.id];
      lines.add(_answerLine(question: question, answer: answer));
      for (final line in _contextLines(question: question, answer: answer)) {
        if (line.length > budget) {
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

  /// [text] quoted on one line with Markdown syntax escaped, for a summary,
  /// which renders as Markdown.
  String markdownQuoted({required String text}) => "“${markdownEscaped(text: text)}”";

  /// [text] on one line with Markdown syntax escaped.
  String markdownEscaped({required String text}) => text
      .replaceAll(RegExp(r"\s+"), " ")
      .trim()
      .replaceAllMapped(RegExp(r"[\\`*_\[\]<>~|#!]"), (match) => "\\${match[0]}");

  /// For an answered [question], its question text and what each chosen
  /// option means, when the page has them. A secret answer adds no value.
  List<String> _contextLines({required PageQuestion question, required PageAnswer? answer}) {
    if (answer == null) return const [];
    final chosen = switch ((question.kind, answer.value)) {
      (PageSingleChoice(:final options), PageChoiceAnswer(:final optionId)) => options.where(
        (option) => option.id == optionId,
      ),
      (PageMultipleChoice(:final options), PageChoicesAnswer(:final optionIds)) => options.where(
        (option) => optionIds.contains(option.id),
      ),
      _ => const <PageOption>[],
    };
    return [
      if (question.body case final body? when body.trim().isNotEmpty) "  Asked: ${_shortened(text: body)}",
      for (final option in chosen)
        if (option.description case final description? when description.trim().isNotEmpty)
          "  ${option.id} means: ${_shortened(text: description)}",
    ];
  }

  /// An agent's [text] on one line, quoted and cut at [_contextLimit] code
  /// points, so no emoji is split into a lone surrogate.
  String _shortened({required String text}) {
    final runes = text.replaceAll(RegExp(r"\s+"), " ").trim().runes;
    return plainText(
      text: runes.length <= _contextLimit
          ? String.fromCharCodes(runes)
          : "${String.fromCharCodes(runes.take(_contextLimit)).trimRight()}…",
    );
  }

  /// `- id “Title”: answer; note: …`, on one line.
  String _answerLine({required PageQuestion question, required PageAnswer? answer}) {
    final note = answer?.note;
    final value = switch ((question.kind, answer?.value)) {
      (PageSingleChoice() || PageMultipleChoice(), null) when note != null => "no option picked",
      (_, null) => "no answer",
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
