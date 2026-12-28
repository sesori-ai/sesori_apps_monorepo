import "package:sesori_shared/sesori_shared.dart";

/// Whether a submit must answer every required question of its page.
enum RequiredAnswers() {
  /// An agent's page waits for them.
  enforced,

  /// A question page in the inbox takes what the user answered so far.
  optional,
}

/// Checks the answers a user submits for a page.
class const PageSubmissionValidator() {
  /// The questions [answers] can't settle [page] with, in page order, then
  /// any ids the page doesn't have: an answer of another kind than its
  /// question, an option of another question, a question answered twice, and,
  /// when [required] is enforced, a required question left unanswered. Option
  /// ids are unique only within their question, so each is checked against
  /// its own.
  List<String> invalidQuestionIds({
    required PendingPage page,
    required List<PageAnswer> answers,
    required RequiredAnswers required,
  }) {
    final questions = {
      for (final section in page.sections)
        for (final question in section.questions) question.id: question,
    };
    final byQuestion = <String, PageAnswer>{};
    final invalid = <String>{};
    for (final answer in answers) {
      final question = questions[answer.questionId];
      if (question == null || byQuestion.containsKey(answer.questionId) || !_fits(question: question, answer: answer)) {
        invalid.add(answer.questionId);
      }
      byQuestion[answer.questionId] = answer;
    }
    if (required == RequiredAnswers.enforced) {
      for (final question in questions.values) {
        if (question.isRequired && !_answers(answer: byQuestion[question.id])) invalid.add(question.id);
      }
    }
    return [
      for (final id in questions.keys)
        if (invalid.contains(id)) id,
      for (final id in invalid)
        if (!questions.containsKey(id)) id,
    ];
  }

  /// Whether [answer]'s value, if any, is of [question]'s kind and names
  /// only its options. A note alone fits any question.
  bool _fits({required PageQuestion question, required PageAnswer answer}) {
    Set<String> optionIds(List<PageOption> options) => {for (final option in options) option.id};
    return switch ((question.kind, answer.value)) {
      (_, null) => true,
      (PageSingleChoice(:final options), PageChoiceAnswer(:final optionId)) => optionIds(options).contains(optionId),
      (PageMultipleChoice(:final options), PageChoicesAnswer(optionIds: final chosen)) => optionIds(
        options,
      ).containsAll(chosen),
      (PageTextInput(), PageTextAnswer()) => true,
      (PageSecretInput(form: PageSecretForm.key), PageSecretKeyAnswer(:final key)) => key.isNotEmpty,
      (
        PageSecretInput(form: PageSecretForm.usernamePassword),
        PageSecretLoginAnswer(:final username, :final password),
      ) =>
        username.isNotEmpty && password.isNotEmpty,
      _ => false,
    };
  }

  /// Whether [answer] answers its question; a note alone does, blank text
  /// doesn't. [_fits] already refused an empty secret.
  bool _answers({required PageAnswer? answer}) =>
      (answer?.note?.trim().isNotEmpty ?? false) ||
      switch (answer?.value) {
        null || PageAnswerUnknown() => false,
        PageChoiceAnswer() => true,
        PageChoicesAnswer(:final optionIds) => optionIds.isNotEmpty,
        PageTextAnswer(:final text) => text.trim().isNotEmpty,
        PageSecretKeyAnswer() || PageSecretLoginAnswer() || PageSecretProvided() => true,
      };
}
