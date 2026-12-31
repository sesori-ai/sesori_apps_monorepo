import "package:sesori_shared/sesori_shared.dart";

/// What the user has picked and written on one question page, and the page's
/// closing note. A question the user hasn't touched has no entry in [answers].
/// Blank text counts as no text, so the draft never holds an empty string.
/// A secret answer lives only in the draft the open page shows: see
/// [withoutSecretValues].
final class PageDraft({required Map<String, PageAnswer> answers, required final String? note}) {
  final Map<String, PageAnswer> answers = Map.unmodifiable(answers);

  static final PageDraft empty = PageDraft(answers: const {}, note: null);

  /// Whether the user has picked or written anything on the page.
  bool get hasInput => answers.isNotEmpty || note != null;

  /// The questions of [page] this draft leaves unanswered, required or
  /// optional, in page order. A note alone answers its question. A question of
  /// a kind this app doesn't know can't be answered here, so it never counts.
  /// On a page that takes only a decision, [noteAnswers] is false: a note
  /// alone picks nothing.
  List<PageQuestion> unansweredIn({required PendingPage page, required bool noteAnswers}) => [
    for (final question in page.sections.expand((section) => section.questions))
      if (isAnswerable(kind: question.kind) &&
          !_isAnswered(question: question, answer: answers[question.id], noteAnswers: noteAnswers))
        question,
  ];

  /// How many questions of [page] this app can answer.
  static int answerableIn({required PendingPage page}) => page.sections
      .expand((section) => section.questions)
      .where((question) => isAnswerable(kind: question.kind))
      .length;

  /// Whether this app can answer a question of [kind].
  static bool isAnswerable({required PageQuestionKind kind}) => switch (kind) {
    PageQuestionKindUnknown() || PageSecretInput(form: PageSecretForm.unknown) => false,
    PageSingleChoice() || PageMultipleChoice() || PageTextInput() || PageSecretInput() => true,
  };

  /// The answers to send for [page], in page order.
  List<PageAnswer> answersIn({required PendingPage page}) => [
    for (final question in page.sections.expand((section) => section.questions)) ?answers[question.id],
  ];

  /// What of this draft still holds on a new version [page]: nothing for a
  /// question no longer on it or that now asks for a secret, and no pick on one
  /// of [updatedQuestionIds], as its options may mean something else now. What
  /// the user wrote stays.
  PageDraft fitting({required PendingPage page, required Set<String> updatedQuestionIds}) {
    var draft = PageDraft(
      answers: {
        for (final question in page.sections.expand((section) => section.questions))
          if (answers[question.id] case final answer?
              when question.kind is! PageSecretInput || _isSecret(answer: answer))
            question.id: answer,
      },
      note: note,
    );
    for (final id in updatedQuestionIds) {
      if (draft.answers[id]?.value case PageChoiceAnswer() || PageChoicesAnswer()) {
        draft = draft.withChoice(questionId: id, optionId: null);
      }
    }
    return draft;
  }

  /// A null [optionId] clears a single-choice pick.
  PageDraft withChoice({required String questionId, required String? optionId}) => _withAnswer(
    questionId: questionId,
    value: optionId == null ? null : PageChoiceAnswer(optionId: optionId),
    note: answers[questionId]?.note,
  );

  /// An empty [optionIds] clears a multiple-choice pick.
  PageDraft withChoices({required String questionId, required List<String> optionIds}) => _withAnswer(
    questionId: questionId,
    value: optionIds.isEmpty ? null : PageChoicesAnswer(optionIds: List.unmodifiable(optionIds)),
    note: answers[questionId]?.note,
  );

  /// The text typed for a text question.
  String? textOf({required String questionId}) => switch (answers[questionId]?.value) {
    PageTextAnswer(:final text) => text,
    PageAnswerUnknown() ||
    PageChoiceAnswer() ||
    PageChoicesAnswer() ||
    PageSecretKeyAnswer() ||
    PageSecretLoginAnswer() ||
    PageSecretProvided() ||
    null => null,
  };

  PageDraft withText({required String questionId, required String? text}) {
    final present = _present(text: text);
    return _withAnswer(
      questionId: questionId,
      value: present == null ? null : PageTextAnswer(text: present),
      note: answers[questionId]?.note,
    );
  }

  /// A blank [key] clears the answer. The key is trimmed, as a pasted one
  /// often ends in a line break.
  PageDraft withSecretKey({required String questionId, required String key}) {
    final present = _present(text: key)?.trim();
    return _withAnswer(
      questionId: questionId,
      value: present == null ? null : PageSecretKeyAnswer(key: present),
      note: null,
    );
  }

  /// Answered only once both are filled in. The password is kept as typed.
  PageDraft withSecretLogin({required String questionId, required String username, required String password}) {
    final presentUsername = _present(text: username)?.trim();
    final presentPassword = _present(text: password);
    return _withAnswer(
      questionId: questionId,
      value: presentUsername == null || presentPassword == null
          ? null
          : PageSecretLoginAnswer(username: presentUsername, password: presentPassword),
      note: null,
    );
  }

  /// This draft without the secrets the user typed, for anything that keeps
  /// or shows it beyond the open page: they go only to the bridge, once.
  PageDraft withoutSecretValues() => PageDraft(
    answers: {
      for (final MapEntry(:key, :value) in answers.entries)
        if (!_isSecret(answer: value)) key: value,
    },
    note: note,
  );

  static bool _isSecret({required PageAnswer answer}) =>
      answer.value is PageSecretKeyAnswer || answer.value is PageSecretLoginAnswer;

  PageDraft withQuestionNote({required String questionId, required String? note}) =>
      _withAnswer(questionId: questionId, value: answers[questionId]?.value, note: note);

  PageDraft withNote({required String? note}) => PageDraft(
    answers: answers,
    note: _present(text: note),
  );

  PageDraft _withAnswer({required String questionId, required PageAnswerValue? value, required String? note}) {
    final presentNote = _present(text: note);
    final next = {...answers};
    if (value == null && presentNote == null) {
      next.remove(questionId);
    } else {
      next[questionId] = PageAnswer(questionId: questionId, value: value, note: presentNote);
    }
    return PageDraft(answers: next, note: this.note);
  }

  static bool _isAnswered({
    required PageQuestion question,
    required PageAnswer? answer,
    required bool noteAnswers,
  }) =>
      (noteAnswers && answer?.note != null) ||
      switch ((question.kind, answer?.value)) {
        (PageSingleChoice(), PageChoiceAnswer()) ||
        (PageTextInput(), PageTextAnswer()) ||
        (PageSecretInput(form: PageSecretForm.key), PageSecretKeyAnswer()) ||
        (PageSecretInput(form: PageSecretForm.usernamePassword), PageSecretLoginAnswer()) => true,
        (PageMultipleChoice(), PageChoicesAnswer(:final optionIds)) => optionIds.isNotEmpty,
        _ => false,
      };

  static String? _present({required String? text}) => text == null || text.trim().isEmpty ? null : text;
}
