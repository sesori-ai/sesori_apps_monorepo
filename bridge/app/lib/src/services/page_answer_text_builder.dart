import "package:sesori_shared/sesori_shared.dart";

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

  // ponytail: question text and option descriptions are cut at 300 characters; the full page is in the inbox.
  static const int _contextLimit = 300;

  /// One block per question of [page] with its answer from [answers], then
  /// the closing [note] when there is one, so the agent needs nothing else to
  /// act on them. Each element is one line.
  List<String> answerLines({required PendingPage page, required List<PageAnswer> answers, required String? note}) {
    final byQuestion = {for (final answer in answers) answer.questionId: answer};
    return [
      for (final section in page.sections)
        for (final question in section.questions) ..._answerBlock(question: question, answer: byQuestion[question.id]),
      if (note != null) "Anything else: ${userText(text: note)}",
    ];
  }

  /// The user's free text on one line, quoted.
  String userText({required String text}) => "“${text.trim().replaceAll(RegExp(r"\s*\n\s*"), " / ")}”";

  /// An agent's own text on one line, quoted.
  String plainText({required String text}) => "“${text.replaceAll(RegExp(r"\s+"), " ").trim()}”";

  /// [text] quoted on one line with Markdown syntax escaped, for a summary,
  /// which renders as Markdown.
  String markdownQuoted({required String text}) {
    final inline = text
        .replaceAll(RegExp(r"\s+"), " ")
        .trim()
        .replaceAllMapped(RegExp(r"[\\`*_\[\]<>~|#!]"), (match) => "\\${match[0]}");
    return "“$inline”";
  }

  /// The answer line of [question], then for an answered one its question
  /// text and what each chosen option means, when the page has them. A
  /// secret answer adds no value, only its id as the answer line says.
  List<String> _answerBlock({required PageQuestion question, required PageAnswer? answer}) {
    if (answer == null) return [_answerLine(question: question, answer: null)];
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
      _answerLine(question: question, answer: answer),
      if (question.body case final body? when body.trim().isNotEmpty) "  Asked: ${_shortened(text: body)}",
      for (final option in chosen)
        if (option.description case final description? when description.trim().isNotEmpty)
          "  ${option.id} means: ${_shortened(text: description)}",
    ];
  }

  /// An agent's [text] on one line, quoted and cut at [_contextLimit].
  String _shortened({required String text}) {
    final inline = text.replaceAll(RegExp(r"\s+"), " ").trim();
    return plainText(
      text: inline.length <= _contextLimit ? inline : "${inline.substring(0, _contextLimit).trimRight()}…",
    );
  }

  /// `- id “Title”: answer; note: …`, on one line.
  String _answerLine({required PageQuestion question, required PageAnswer? answer}) {
    final value = switch ((question.kind, answer?.value)) {
      (_, null) => "no answer",
      (PageSingleChoice(:final options), PageChoiceAnswer(:final optionId)) => _option(
        options: options,
        optionId: optionId,
      ),
      (PageMultipleChoice(), PageChoicesAnswer(optionIds: [])) => "none chosen",
      (PageMultipleChoice(:final options), PageChoicesAnswer(:final optionIds)) => [
        for (final optionId in optionIds) _option(options: options, optionId: optionId),
      ].join(", "),
      (_, PageTextAnswer(:final text)) => userText(text: text),
      (PageSecretInput(:final form, :final retention), PageSecretProvided(:final secretId)) => _secret(
        secretId: secretId,
        form: form,
        retention: retention,
      ),
      // Submit validation lets no other pairing through, and the bridge swaps
      // a secret for its id before anything is built from the answers.
      (
        _,
        PageChoiceAnswer() ||
            PageChoicesAnswer() ||
            PageSecretKeyAnswer() ||
            PageSecretLoginAnswer() ||
            PageSecretProvided() ||
            PageAnswerUnknown(),
      ) =>
        "no answer",
    };
    final note = answer?.note;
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
