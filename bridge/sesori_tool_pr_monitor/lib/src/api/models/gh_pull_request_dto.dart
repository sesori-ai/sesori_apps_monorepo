import "package:freezed_annotation/freezed_annotation.dart";

part "gh_pull_request_dto.freezed.dart";
part "gh_pull_request_dto.g.dart";

// The GraphQL shapes [GhCliApi] asks for. Field nullability follows GitHub's
// schema. Open-ended enums fall back to `unknown` so a new GitHub value never
// fails a poll; the pull request state is a closed set.

@JsonEnum(fieldRename: FieldRename.screamingSnake)
enum GhPullRequestStateDto() {
  open,
  merged,
  closed,
}

@JsonEnum(fieldRename: FieldRename.screamingSnake)
enum GhMergeableStateDto() {
  mergeable,
  conflicting,
  unknown,
}

@JsonEnum(fieldRename: FieldRename.screamingSnake)
enum GhCheckStatusDto() {
  requested,
  queued,
  inProgress,
  waiting,
  pending,
  completed,
  unknown,
}

@JsonEnum(fieldRename: FieldRename.screamingSnake)
enum GhCheckConclusionDto() {
  success,
  neutral,
  skipped,
  failure,
  cancelled,
  timedOut,
  actionRequired,
  startupFailure,
  stale,
  unknown,
}

@JsonEnum(fieldRename: FieldRename.screamingSnake)
enum GhStatusStateDto() {
  success,
  pending,
  expected,
  error,
  failure,
  unknown,
}

@JsonEnum(fieldRename: FieldRename.screamingSnake)
enum GhReviewStateDto() {
  pending,
  commented,
  approved,
  changesRequested,
  dismissed,
  unknown,
}

enum GhActorKindDto() {
  @JsonValue("Bot")
  bot,
  other,
}

@Freezed(fromJson: true, toJson: false)
sealed class GhPullRequestDto with _$GhPullRequestDto {
  const factory({
    required String title,
    required String url,
    required GhPullRequestStateDto state,
    @JsonKey(unknownEnumValue: GhMergeableStateDto.unknown) required GhMergeableStateDto mergeable,
    required String headRefOid,
    required String baseRefName,
    required GhRepositoryDto repository,
    required GhCommitConnectionDto commits,
    required GhReviewRequestConnectionDto reviewRequests,
    required GhReviewConnectionDto latestReviews,

    /// Each reviewer's latest review that is not COMMENTED, as GitHub's
    /// merge rules see it: a later comment does not hide an approval.
    required GhReviewConnectionDto latestOpinionatedReviews,

    /// Every kind of review, the newest 100. [latestReviews] leaves out the PR
    /// author's own and all but the newest of each reviewer.
    required GhReviewConnectionDto reviews,
    required GhReviewThreadConnectionDto reviewThreads,
    required GhIssueCommentConnectionDto comments,
    required GhLabelConnectionDto labels,
  }) = _GhPullRequestDto;

  factory fromJson(Map<String, dynamic> json) => _$GhPullRequestDtoFromJson(json);
}

/// The part of a [GhPullRequestDto] that changes without the rest changing.
@Freezed(fromJson: true, toJson: false)
sealed class GhPullRequestChecksDto with _$GhPullRequestChecksDto {
  const factory({
    @JsonKey(unknownEnumValue: GhMergeableStateDto.unknown) required GhMergeableStateDto mergeable,
    required GhCommitConnectionDto commits,
  }) = _GhPullRequestChecksDto;

  factory fromJson(Map<String, dynamic> json) => _$GhPullRequestChecksDtoFromJson(json);
}

/// A cheap look at a pull request: its [checks], and in [rest] the JSON of
/// what else the look asked for, only ever compared with an earlier one.
typedef GhPullRequestProbe = ({GhPullRequestChecksDto checks, String rest});

@Freezed(fromJson: true, toJson: false)
sealed class GhRepositoryDto with _$GhRepositoryDto {
  /// [defaultBranchRef] is null only in an empty repository.
  const factory({required GhRefDto? defaultBranchRef}) = _GhRepositoryDto;

  factory fromJson(Map<String, dynamic> json) => _$GhRepositoryDtoFromJson(json);
}

@Freezed(fromJson: true, toJson: false)
sealed class GhRefDto with _$GhRefDto {
  const factory({required String name}) = _GhRefDto;

  factory fromJson(Map<String, dynamic> json) => _$GhRefDtoFromJson(json);
}

@Freezed(fromJson: true, toJson: false)
sealed class GhPageInfoDto with _$GhPageInfoDto {
  const factory({required bool hasNextPage, required String? endCursor}) = _GhPageInfoDto;

  factory fromJson(Map<String, dynamic> json) => _$GhPageInfoDtoFromJson(json);
}

@Freezed(fromJson: true, toJson: false)
sealed class GhCommitConnectionDto with _$GhCommitConnectionDto {
  const factory({required List<GhCommitNodeDto> nodes}) = _GhCommitConnectionDto;

  factory fromJson(Map<String, dynamic> json) => _$GhCommitConnectionDtoFromJson(json);
}

@Freezed(fromJson: true, toJson: false)
sealed class GhCommitNodeDto with _$GhCommitNodeDto {
  const factory({required GhCommitDto commit}) = _GhCommitNodeDto;

  factory fromJson(Map<String, dynamic> json) => _$GhCommitNodeDtoFromJson(json);
}

@Freezed(fromJson: true, toJson: false)
sealed class GhCommitDto with _$GhCommitDto {
  /// [statusCheckRollup] is null when the commit has no checks at all.
  const factory({required DateTime committedDate, required GhStatusCheckRollupDto? statusCheckRollup}) = _GhCommitDto;

  factory fromJson(Map<String, dynamic> json) => _$GhCommitDtoFromJson(json);
}

@Freezed(fromJson: true, toJson: false)
sealed class GhStatusCheckRollupDto with _$GhStatusCheckRollupDto {
  const factory({required GhCheckContextConnectionDto contexts}) = _GhStatusCheckRollupDto;

  factory fromJson(Map<String, dynamic> json) => _$GhStatusCheckRollupDtoFromJson(json);
}

@Freezed(fromJson: true, toJson: false)
sealed class GhCheckContextConnectionDto with _$GhCheckContextConnectionDto {
  const factory({
    required GhPageInfoDto pageInfo,
    required List<GhCheckContextDto> nodes,
  }) = _GhCheckContextConnectionDto;

  factory fromJson(Map<String, dynamic> json) => _$GhCheckContextConnectionDtoFromJson(json);
}

@Freezed(unionKey: "__typename", fallbackUnion: "unknown", fromJson: true, toJson: false)
sealed class GhCheckContextDto with _$GhCheckContextDto {
  @FreezedUnionValue("CheckRun")
  const factory checkRun({
    required String id,
    required String name,
    @JsonKey(unknownEnumValue: GhCheckStatusDto.unknown) required GhCheckStatusDto status,
    @JsonKey(unknownEnumValue: GhCheckConclusionDto.unknown) required GhCheckConclusionDto? conclusion,
  }) = GhCheckRunDto;

  @FreezedUnionValue("StatusContext")
  const factory statusContext({
    required String context,
    @JsonKey(unknownEnumValue: GhStatusStateDto.unknown) required GhStatusStateDto state,
    required DateTime createdAt,
  }) = GhStatusContextDto;

  const factory unknown() = GhUnknownCheckContextDto;

  factory fromJson(Map<String, dynamic> json) => _$GhCheckContextDtoFromJson(json);
}

@Freezed(fromJson: true, toJson: false)
sealed class GhReviewRequestConnectionDto with _$GhReviewRequestConnectionDto {
  const factory({required List<GhReviewRequestDto> nodes}) = _GhReviewRequestConnectionDto;

  factory fromJson(Map<String, dynamic> json) => _$GhReviewRequestConnectionDtoFromJson(json);
}

@Freezed(fromJson: true, toJson: false)
sealed class GhReviewRequestDto with _$GhReviewRequestDto {
  const factory({required GhRequestedReviewerDto? requestedReviewer}) = _GhReviewRequestDto;

  factory fromJson(Map<String, dynamic> json) => _$GhReviewRequestDtoFromJson(json);
}

@Freezed(unionKey: "__typename", fallbackUnion: "unknown", fromJson: true, toJson: false)
sealed class GhRequestedReviewerDto with _$GhRequestedReviewerDto {
  @FreezedUnionValue("User")
  const factory user({required String login}) = GhRequestedUserDto;

  @FreezedUnionValue("Bot")
  const factory bot({required String login}) = GhRequestedBotDto;

  @FreezedUnionValue("Team")
  const factory team({required String slug}) = GhRequestedTeamDto;

  /// A mannequin or a reviewer kind GitHub adds later.
  const factory unknown() = GhUnknownRequestedReviewerDto;

  factory fromJson(Map<String, dynamic> json) => _$GhRequestedReviewerDtoFromJson(json);
}

@Freezed(fromJson: true, toJson: false)
sealed class GhReviewConnectionDto with _$GhReviewConnectionDto {
  const factory({
    required GhPageInfoDto pageInfo,
    required List<GhReviewDto> nodes,
  }) = _GhReviewConnectionDto;

  factory fromJson(Map<String, dynamic> json) => _$GhReviewConnectionDtoFromJson(json);
}

@Freezed(fromJson: true, toJson: false)
sealed class GhReviewDto with _$GhReviewDto {
  const factory({
    required String id,
    required GhActorDto? author,
    @JsonKey(unknownEnumValue: GhReviewStateDto.unknown) required GhReviewStateDto state,
    required DateTime? submittedAt,
    required String body,
    required GhTotalCountDto comments,

    /// The commit the review was submitted on; null once that commit is gone.
    required GhReviewCommitDto? commit,
  }) = _GhReviewDto;

  factory fromJson(Map<String, dynamic> json) => _$GhReviewDtoFromJson(json);
}

@Freezed(fromJson: true, toJson: false)
sealed class GhReviewThreadConnectionDto with _$GhReviewThreadConnectionDto {
  const factory({
    required GhPageInfoDto pageInfo,
    required List<GhReviewThreadDto> nodes,
  }) = _GhReviewThreadConnectionDto;

  factory fromJson(Map<String, dynamic> json) => _$GhReviewThreadConnectionDtoFromJson(json);
}

@Freezed(fromJson: true, toJson: false)
sealed class GhReviewThreadDto with _$GhReviewThreadDto {
  const factory({
    required String id,
    required bool isResolved,
    required String? path,
    required int? line,
    required int? originalLine,
    required GhThreadCommentConnectionDto comments,
  }) = _GhReviewThreadDto;

  factory fromJson(Map<String, dynamic> json) => _$GhReviewThreadDtoFromJson(json);
}

@Freezed(fromJson: true, toJson: false)
sealed class GhThreadCommentConnectionDto with _$GhThreadCommentConnectionDto {
  const factory({required List<GhCommentDto> nodes}) = _GhThreadCommentConnectionDto;

  factory fromJson(Map<String, dynamic> json) => _$GhThreadCommentConnectionDtoFromJson(json);
}

@Freezed(fromJson: true, toJson: false)
sealed class GhIssueCommentConnectionDto with _$GhIssueCommentConnectionDto {
  const factory({
    required int totalCount,
    required List<GhCommentDto> nodes,
  }) = _GhIssueCommentConnectionDto;

  factory fromJson(Map<String, dynamic> json) => _$GhIssueCommentConnectionDtoFromJson(json);
}

/// An issue comment or a review-thread comment. Only thread comments carry
/// [pullRequestReview], and only issue comments are asked for [lastEditedAt],
/// which is null until the comment is edited.
@Freezed(fromJson: true, toJson: false)
sealed class GhCommentDto with _$GhCommentDto {
  const factory({
    required String id,
    required GhActorDto? author,
    required String body,
    required DateTime createdAt,
    required DateTime? lastEditedAt,
    required GhCommentReviewDto? pullRequestReview,
  }) = _GhCommentDto;

  factory fromJson(Map<String, dynamic> json) => _$GhCommentDtoFromJson(json);
}

@Freezed(fromJson: true, toJson: false)
sealed class GhCommentReviewDto with _$GhCommentReviewDto {
  const factory({
    @JsonKey(unknownEnumValue: GhReviewStateDto.unknown) required GhReviewStateDto state,
  }) = _GhCommentReviewDto;

  factory fromJson(Map<String, dynamic> json) => _$GhCommentReviewDtoFromJson(json);
}

@Freezed(fromJson: true, toJson: false)
sealed class GhActorDto with _$GhActorDto {
  const factory({
    required String login,
    @JsonKey(name: "__typename", unknownEnumValue: GhActorKindDto.other) required GhActorKindDto kind,
  }) = _GhActorDto;

  factory fromJson(Map<String, dynamic> json) => _$GhActorDtoFromJson(json);
}

@Freezed(fromJson: true, toJson: false)
sealed class GhReviewCommitDto with _$GhReviewCommitDto {
  const factory({required String oid}) = _GhReviewCommitDto;

  factory fromJson(Map<String, dynamic> json) => _$GhReviewCommitDtoFromJson(json);
}

@Freezed(fromJson: true, toJson: false)
sealed class GhTotalCountDto with _$GhTotalCountDto {
  const factory({required int totalCount}) = _GhTotalCountDto;

  factory fromJson(Map<String, dynamic> json) => _$GhTotalCountDtoFromJson(json);
}

@Freezed(fromJson: true, toJson: false)
sealed class GhLabelConnectionDto with _$GhLabelConnectionDto {
  const factory({
    required GhPageInfoDto pageInfo,
    required List<GhLabelDto> nodes,
  }) = _GhLabelConnectionDto;

  factory fromJson(Map<String, dynamic> json) => _$GhLabelConnectionDtoFromJson(json);
}

@Freezed(fromJson: true, toJson: false)
sealed class GhLabelDto with _$GhLabelDto {
  const factory({required String name}) = _GhLabelDto;

  factory fromJson(Map<String, dynamic> json) => _$GhLabelDtoFromJson(json);
}

/// A review thread as a reply needs it: only its first comment.
@Freezed(fromJson: true, toJson: false)
sealed class GhReplyThreadDto with _$GhReplyThreadDto {
  const factory({required GhReplyThreadCommentConnectionDto comments}) = _GhReplyThreadDto;

  factory fromJson(Map<String, dynamic> json) => _$GhReplyThreadDtoFromJson(json);
}

@Freezed(fromJson: true, toJson: false)
sealed class GhReplyThreadCommentConnectionDto with _$GhReplyThreadCommentConnectionDto {
  const factory({required List<GhReplyThreadCommentDto> nodes}) = _GhReplyThreadCommentConnectionDto;

  factory fromJson(Map<String, dynamic> json) => _$GhReplyThreadCommentConnectionDtoFromJson(json);
}

@Freezed(fromJson: true, toJson: false)
sealed class GhReplyThreadCommentDto with _$GhReplyThreadCommentDto {
  const factory({required String fullDatabaseId}) = _GhReplyThreadCommentDto;

  factory fromJson(Map<String, dynamic> json) => _$GhReplyThreadCommentDtoFromJson(json);
}
