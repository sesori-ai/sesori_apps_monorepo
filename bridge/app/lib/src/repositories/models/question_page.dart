import "package:freezed_annotation/freezed_annotation.dart";
import "package:sesori_shared/sesori_shared.dart"
    show
        PageAnswer,
        PageMultipleChoice,
        PageOption,
        PageQuestion,
        PageQuestionKind,
        PageQuestionKindUnknown,
        PageSecretInput,
        PageSection,
        PageSingleChoice,
        PageTextInput,
        PendingPage,
        SesoriInboxPriority,
        SesoriInboxSentPart,
        SesoriOpeningPage;

part "question_page.freezed.dart";
part "question_page.g.dart";

/// A question page Sesori filed for the user in one profile.
final class const QuestionPage({
  required final String profileId,

  /// Its id is the page's id.
  required final PendingPage page,
  required final SesoriInboxPriority priority,

  /// The id of the agent the page is for. Null for none, or once the agent
  /// is gone.
  required final String? forAgentId,
  required final DateTime createdAt,

  /// When the user first opened it; Sesori adds questions only before then.
  required final DateTime? openedAt,

  /// When Sesori last replaced its content; null if it never did.
  required final DateTime? updatedAt,

  /// Counts the changes to its content, 0 as filed; a submit must name the
  /// current one.
  required final int revision,
  required final QuestionPageState state,

  /// What the bridge does once the user decides the page, for a page the
  /// bridge filed itself; null for Sesori's pages.
  required final QuestionPageAction? action,

  /// When the user last read it; null while unread.
  required final DateTime? readAt,

  /// When the user last read it, kept while it is unread again; null when they
  /// never did.
  required final DateTime? lastReadAt,

  /// When it comes back from a snooze, unread; null when not snoozed.
  required final DateTime? snoozedUntil,

  /// When it last came back from a snooze; null when it never did.
  required final DateTime? returnedAt,

  /// When it was last announced to the user again; null while its filing is
  /// the only announcement.
  required final DateTime? announcedAt,

  /// Which of the first run's two pages it is, which the app shows as a
  /// one-tap card in the chat; null for every other page.
  required final SesoriOpeningPage? opening,

  /// When the user's answer went to its owner, who has not settled it yet; null
  /// before that and once settled.
  required final DateTime? handedOverAt,

  /// What its owner did about the user's answer; null until settled so. On a
  /// page that came back to the user, what changed.
  required final String? result,

  /// What the user answered without ending the page, one per question, oldest
  /// first. The parts about questions still on [page] are the latest round's:
  /// a page never comes back with a question they answered.
  required final List<SesoriInboxSentPart> sentParts,

  /// The user's message about the whole page, while it is back with its owner.
  required final String? refineNote,
}) {
  List<PageQuestion> get questions => [for (final section in page.sections) ...section.questions];

  /// The answers in [sentParts] to questions still on [page].
  List<PageAnswer> get sentNow {
    final onPage = {for (final question in questions) question.id};
    return [
      for (final part in sentParts)
        if (onPage.contains(part.question.id)) part.answer,
    ];
  }

  /// The [sentParts] of the rounds before this one.
  List<SesoriInboxSentPart> get sentEarlier {
    final onPage = {for (final question in questions) question.id};
    return [
      for (final part in sentParts)
        if (!onPage.contains(part.question.id)) part,
    ];
  }

  /// Everything the user answered so far, also with the submit that settled
  /// the page.
  List<SesoriInboxSentPart> get allSentParts => switch (state) {
    QuestionPageAnswered(:final answers) => sentPartsWith(answers: answers.answers),
    QuestionPagePending() || QuestionPageWithdrawn() || QuestionPageRejected() => sentParts,
  };

  /// [sentParts] with [answers] to the questions on [page], each in place of
  /// an earlier answer to the same question.
  List<SesoriInboxSentPart> sentPartsWith({required List<PageAnswer> answers}) {
    final given = {
      for (final answer in answers)
        if (answer.value != null || answer.note != null) answer.questionId: answer,
    };
    return {
      for (final part in sentParts) part.question.id: part,
      for (final question in questions)
        if (given[question.id] case final answer?)
          question.id: SesoriInboxSentPart(
            question: _withoutImages(question: question),
            answer: answer,
          ),
    }.values.toList();
  }

  static PageQuestion _withoutImages({required PageQuestion question}) {
    List<PageOption> plain({required List<PageOption> options}) => [
      for (final option in options)
        PageOption(
          id: option.id,
          label: option.label,
          description: option.description,
          image: null,
          recommended: option.recommended,
        ),
    ];
    return PageQuestion(
      id: question.id,
      title: question.title,
      body: question.body,
      images: const [],
      kind: switch (question.kind) {
        PageSingleChoice(:final options) => PageQuestionKind.single(options: plain(options: options)),
        PageMultipleChoice(:final options) => PageQuestionKind.multiple(options: plain(options: options)),
        final PageTextInput kind => kind,
        final PageSecretInput kind => kind,
        final PageQuestionKindUnknown kind => kind,
      },
      isRequired: question.isRequired,
    );
  }
}

/// What the bridge does once the user decides a page it filed, stored as
/// JSON. Its page asks one question, answered with a
/// [QuestionPageActionOption].
@Freezed(fromJson: true, toJson: true, copyWith: false)
sealed class QuestionPageAction with _$QuestionPageAction {
  /// Move the agent [agentId] to the profile [toProfileId].
  const factory moveAgent({required String agentId, required String toProfileId}) = QuestionPageMoveAgent;

  factory fromJson(Map<String, dynamic> json) => _$QuestionPageActionFromJson(json);
}

/// The options of an action page's one question; each option's id is its
/// name.
enum QuestionPageActionOption({required final String label}) {
  approve(label: "Approve"),
  reject(label: "Reject"),
}

sealed class const QuestionPageState();

final class const QuestionPagePending() extends QuestionPageState;

/// Submitted, possibly with only some questions answered.
final class const QuestionPageAnswered({
  required final QuestionPageAnswers answers,
  required final DateTime settledAt,
}) extends QuestionPageState;

/// Sesori took the page back, for [reason], before the user answered it.
final class const QuestionPageWithdrawn({required final String reason, required final DateTime settledAt})
    extends QuestionPageState;

/// The user rejected the whole page, with an optional [note].
final class const QuestionPageRejected({required final String? note, required final DateTime settledAt})
    extends QuestionPageState;

/// What the user submitted for a question page, stored as JSON.
@Freezed(fromJson: true, toJson: true, copyWith: false)
sealed class QuestionPageAnswers with _$QuestionPageAnswers {
  const factory({required List<PageAnswer> answers, required String? note}) = _QuestionPageAnswers;

  factory fromJson(Map<String, dynamic> json) => _$QuestionPageAnswersFromJson(json);
}

/// Why Sesori withdrew a question page, stored as JSON.
@Freezed(fromJson: true, toJson: true, copyWith: false)
sealed class QuestionPageWithdrawal with _$QuestionPageWithdrawal {
  const factory({required String reason}) = _QuestionPageWithdrawal;

  factory fromJson(Map<String, dynamic> json) => _$QuestionPageWithdrawalFromJson(json);
}

/// The note the user left when rejecting a question page, stored as JSON.
@Freezed(fromJson: true, toJson: true, copyWith: false)
sealed class QuestionPageRejection with _$QuestionPageRejection {
  const factory({required String? note}) = _QuestionPageRejection;

  factory fromJson(Map<String, dynamic> json) => _$QuestionPageRejectionFromJson(json);
}

/// What adding questions to a page did.
enum QuestionPageExtension() {
  added,

  /// The user has opened the page, so it takes no more questions.
  opened,
  settled,
  missing,

  /// The page changed after the added sections were checked against it.
  changed,
}

/// The newest settled [pages] that matched a search, and how many matched
/// in all.
typedef QuestionPageMatches = ({List<QuestionPage> pages, int total});

/// What replacing a page's content did: the [page] now, and the [replaced]
/// sections it showed before, whose images nothing shows any more. [givenBack]
/// is whether it was handed over and waits for the user again.
typedef QuestionPageReplacement = ({QuestionPage page, List<PageSection> replaced, bool givenBack});
