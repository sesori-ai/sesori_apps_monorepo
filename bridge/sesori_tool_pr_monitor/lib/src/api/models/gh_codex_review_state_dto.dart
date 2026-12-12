import "package:freezed_annotation/freezed_annotation.dart";

part "gh_codex_review_state_dto.freezed.dart";
part "gh_codex_review_state_dto.g.dart";

// The JSON Codex embeds in its review-summary issue comment, as
// `<!-- codex-review-state:v1 {...} -->`. Codex owns the shape, so every
// field is optional and a new status falls back to `unknown`.

enum GhCodexReviewStatusDto() {
  completed,
  failed,
  unknown,
}

@Freezed(fromJson: true, toJson: false)
sealed class GhCodexReviewStateDto with _$GhCodexReviewStateDto {
  const factory({@JsonKey(name: "code_review") required GhCodexCodeReviewDto? codeReview}) = _GhCodexReviewStateDto;

  factory fromJson(Map<String, dynamic> json) => _$GhCodexReviewStateDtoFromJson(json);
}

@Freezed(fromJson: true, toJson: false)
sealed class GhCodexCodeReviewDto with _$GhCodexCodeReviewDto {
  const factory({
    /// The commit the review ran, or runs, on.
    @JsonKey(name: "commit_sha") required String? commitSha,
    @JsonKey(unknownEnumValue: GhCodexReviewStatusDto.unknown) required GhCodexReviewStatusDto? status,
  }) = _GhCodexCodeReviewDto;

  factory fromJson(Map<String, dynamic> json) => _$GhCodexCodeReviewDtoFromJson(json);
}
