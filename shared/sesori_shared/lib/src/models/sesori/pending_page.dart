import "package:freezed_annotation/freezed_annotation.dart";

part "pending_page.freezed.dart";
part "pending_page.g.dart";

/// An image the bridge copied when the page was sent. [path] points at that
/// copy, which the client reads through the file preview route.
@Freezed(copyWith: false, fromJson: true, toJson: true, toStringOverride: false)
sealed class PageImage with _$PageImage {
  const factory({
    required String path,
    required int width,
    required int height,
    required String? caption,
  }) = _PageImage;

  factory fromJson(Map<String, dynamic> json) => _$PageImageFromJson(json);
}

/// [recommended] shows a label; it never preselects the option.
@Freezed(copyWith: false, fromJson: true, toJson: true, toStringOverride: false)
sealed class PageOption with _$PageOption {
  const factory({
    required String id,
    required String label,
    required String? description,
    required PageImage? image,
    required bool recommended,
  }) = _PageOption;

  factory fromJson(Map<String, dynamic> json) => _$PageOptionFromJson(json);
}

@Freezed(copyWith: false, fromJson: true, toJson: true, toStringOverride: false)
sealed class PageQuestion with _$PageQuestion {
  const factory({
    required String id,
    required String title,
    required String? body,
    required List<PageImage> images,
    required PageQuestionKind kind,
    required bool isRequired,
  }) = _PageQuestion;

  factory fromJson(Map<String, dynamic> json) => _$PageQuestionFromJson(json);
}

/// What a secret question asks for.
enum PageSecretForm() {
  /// One value, such as an API key or a token.
  key,

  /// A username and a password.
  usernamePassword,

  /// A form this build does not know.
  unknown,
}

/// How long the bridge keeps a secret the user gave.
enum PageSecretRetention() {
  /// Until the user deletes it.
  persistent,

  /// A day at most; the agent that received it can forget it sooner.
  ephemeral,

  /// A retention this build does not know.
  unknown,
}

/// How a question is answered. Only choice questions carry options.
@Freezed(
  unionKey: "type",
  fallbackUnion: "unknown",
  copyWith: false,
  fromJson: true,
  toJson: true,
  toStringOverride: false,
)
sealed class PageQuestionKind with _$PageQuestionKind {
  const factory unknown() = PageQuestionKindUnknown;
  const factory single({required List<PageOption> options}) = PageSingleChoice;
  const factory multiple({required List<PageOption> options}) = PageMultipleChoice;
  const factory text() = PageTextInput;

  /// A secret the user types. It goes only to the bridge, which keeps it out
  /// of every page, notice and log, and shows them a [PageSecretProvided].
  const factory secret({
    @JsonKey(unknownEnumValue: PageSecretForm.unknown) required PageSecretForm form,
    @JsonKey(unknownEnumValue: PageSecretRetention.unknown) required PageSecretRetention retention,

    /// The name the secret is kept under; null on a page from a bridge that
    /// kept it under the question's title.
    required String? name,

    /// What the secret is for, kept with it.
    required String? note,
  }) = PageSecretInput;

  factory fromJson(Map<String, dynamic> json) => _$PageQuestionKindFromJson(json);
}

@Freezed(copyWith: false, fromJson: true, toJson: true, toStringOverride: false)
sealed class PageSection with _$PageSection {
  const factory({
    required String? heading,
    required String? body,
    required List<PageImage> images,
    required List<PageQuestion> questions,
  }) = _PageSection;

  factory fromJson(Map<String, dynamic> json) => _$PageSectionFromJson(json);
}

/// Request-scoped page content. Answers never belong in broadcasts; the
/// pending-question pipeline only carries a marker for the page.
@Freezed(copyWith: false, fromJson: true, toJson: true, toStringOverride: false)
sealed class PendingPage with _$PendingPage {
  const factory({
    required String id,
    required String sessionId,
    required String? displaySessionId,
    required String title,
    required String? intro,
    required List<PageSection> sections,
  }) = _PendingPage;

  factory fromJson(Map<String, dynamic> json) => _$PendingPageFromJson(json);
}

/// Omit an unanswered question. A null [value] with a [note] is a note-only answer.
@Freezed(copyWith: false, fromJson: true, toJson: true, toStringOverride: false)
sealed class PageAnswer with _$PageAnswer {
  const factory({
    required String questionId,
    required PageAnswerValue? value,
    required String? note,
  }) = _PageAnswer;

  factory fromJson(Map<String, dynamic> json) => _$PageAnswerFromJson(json);
}

@Freezed(
  unionKey: "type",
  fallbackUnion: "unknown",
  copyWith: false,
  fromJson: true,
  toJson: true,
  toStringOverride: false,
)
sealed class PageAnswerValue with _$PageAnswerValue {
  const factory unknown() = PageAnswerUnknown;
  const factory choice({required String optionId}) = PageChoiceAnswer;
  const factory choices({required List<String> optionIds}) = PageChoicesAnswer;
  const factory text({required String text}) = PageTextAnswer;

  /// A [PageSecretForm.key] secret, sent only from the app to the bridge in
  /// a submit. The bridge swaps it for a [PageSecretProvided] on arrival.
  const factory secretKey({required String key}) = PageSecretKeyAnswer;

  /// A [PageSecretForm.usernamePassword] secret, sent only from the app to
  /// the bridge in a submit. The bridge swaps it for a [PageSecretProvided]
  /// on arrival.
  const factory secretLogin({required String username, required String password}) = PageSecretLoginAnswer;

  /// The only form of a secret answer the bridge stores or sends out: the id
  /// the bridge keeps the value under.
  const factory secretProvided({required String secretId}) = PageSecretProvided;

  factory fromJson(Map<String, dynamic> json) => _$PageAnswerValueFromJson(json);
}

@Freezed(copyWith: false, fromJson: true, toJson: true, toStringOverride: false)
sealed class SubmitPageRequest with _$SubmitPageRequest {
  const factory({
    required String requestId,
    required String sessionId,
    required List<PageAnswer> answers,
    required String? note,
  }) = _SubmitPageRequest;

  factory fromJson(Map<String, dynamic> json) => _$SubmitPageRequestFromJson(json);
}

@Freezed(
  unionKey: "type",
  fallbackUnion: "unknown",
  copyWith: false,
  fromJson: true,
  toJson: true,
  toStringOverride: false,
)
sealed class PageSubmitResult with _$PageSubmitResult {
  const factory unknown() = PageSubmitUnknown;
  const factory accepted() = PageSubmitAccepted;
  const factory alreadySettled() = PageSubmitAlreadySettled;
  const factory invalid({required List<String> questionIds}) = PageSubmitInvalid;

  /// Sesori changed an inbox page after the user loaded it, so the answers
  /// were not applied: load the page again and resubmit.
  const factory changed() = PageSubmitChanged;

  /// A persistent secret answer could not be kept: this computer's secret
  /// store did not open on this start or refused the value. Nothing was
  /// stored or sent, and the page stays waiting. Older apps read it as
  /// unknown.
  const factory secretNotKept() = PageSubmitSecretNotKept;

  /// A persistent secret answer is longer than this computer's secret store
  /// keeps: [maxBytes] bytes as UTF-8, a username and password together.
  /// Nothing was stored or sent, and the page stays waiting. Older apps read
  /// it as unknown.
  const factory secretTooLong({required int maxBytes}) = PageSubmitSecretTooLong;

  /// The page already went back to Sesori, from another device or an earlier
  /// tap, so nothing was sent. Only `POST /inbox/page/return` answers this.
  const factory withSesori() = PageSubmitWithSesori;

  /// The page takes one decision, so it can't be refined or answered in
  /// parts. Only `POST /inbox/page/return` answers this.
  const factory decisionOnly() = PageSubmitDecisionOnly;

  factory fromJson(Map<String, dynamic> json) => _$PageSubmitResultFromJson(json);
}

/// [sessionId] may be the page's own session or its root (display) session,
/// where the answer notice sits.
@Freezed(copyWith: false, fromJson: true, toJson: true, toStringOverride: false)
sealed class PageLookupRequest with _$PageLookupRequest {
  const factory({
    required String sessionId,
    required String requestId,
  }) = _PageLookupRequest;

  factory fromJson(Map<String, dynamic> json) => _$PageLookupRequestFromJson(json);
}

@Freezed(
  unionKey: "type",
  fallbackUnion: "unknown",
  copyWith: false,
  fromJson: true,
  toJson: true,
  toStringOverride: false,
)
sealed class PageLookupResponse with _$PageLookupResponse {
  const factory unknown() = PageLookupUnknown;
  const factory pending({required PendingPage page}) = PageLookupPending;
  const factory answered({
    required PendingPage page,
    required List<PageAnswer> answers,
    required String? note,
  }) = PageLookupAnswered;
  const factory dismissed({required PendingPage page}) = PageLookupDismissed;
  const factory missing() = PageLookupMissing;

  factory fromJson(Map<String, dynamic> json) => _$PageLookupResponseFromJson(json);
}
