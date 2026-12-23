import "package:freezed_annotation/freezed_annotation.dart";

part "gh_rest_pull_request_dto.freezed.dart";
part "gh_rest_pull_request_dto.g.dart";

// The REST shapes [GhCliApi] reads around a merge.

enum GhRestPullRequestStateDto() {
  open,
  closed,
}

/// `GET repos/{owner}/{repo}/pulls/{number}`: a merged PR is `closed` with
/// [merged] set.
@Freezed(fromJson: true, toJson: false)
sealed class GhRestPullRequestDto with _$GhRestPullRequestDto {
  const factory({
    required GhRestPullRequestStateDto state,
    required bool merged,
    required String title,
    required GhRestHeadDto head,
  }) = _GhRestPullRequestDto;

  factory fromJson(Map<String, dynamic> json) => _$GhRestPullRequestDtoFromJson(json);
}

@Freezed(fromJson: true, toJson: false)
sealed class GhRestHeadDto with _$GhRestHeadDto {
  const factory({required String sha}) = _GhRestHeadDto;

  factory fromJson(Map<String, dynamic> json) => _$GhRestHeadDtoFromJson(json);
}

/// `PUT repos/{owner}/{repo}/pulls/{number}/merge`.
@Freezed(fromJson: true, toJson: false)
sealed class GhMergeResultDto with _$GhMergeResultDto {
  const factory({required bool? merged, required String? message}) = _GhMergeResultDto;

  factory fromJson(Map<String, dynamic> json) => _$GhMergeResultDtoFromJson(json);
}

/// One of `GET repos/{owner}/{repo}/stacks`: a GitHub stack, its
/// [pullRequests] ordered from the bottom up.
@Freezed(fromJson: true, toJson: false)
sealed class GhStackDto with _$GhStackDto {
  const factory({@JsonKey(name: "pull_requests") required List<GhStackPullRequestDto> pullRequests}) = _GhStackDto;

  factory fromJson(Map<String, dynamic> json) => _$GhStackDtoFromJson(json);
}

/// A merged PR is `closed` here too.
@Freezed(fromJson: true, toJson: false)
sealed class GhStackPullRequestDto with _$GhStackPullRequestDto {
  const factory({required int number, required GhRestPullRequestStateDto state}) = _GhStackPullRequestDto;

  factory fromJson(Map<String, dynamic> json) => _$GhStackPullRequestDtoFromJson(json);
}

enum GhAsyncMergeStatusDto() {
  pending,
  merged,
  enqueued,
  failed,
}

/// `PUT repos/{owner}/{repo}/pulls/{number}/merge-async`, and its later reads.
@Freezed(fromJson: true, toJson: false)
sealed class GhAsyncMergeDto with _$GhAsyncMergeDto {
  const factory({required GhAsyncMergeStatusDto status, required GhAsyncMergeDetailsDto details}) = _GhAsyncMergeDto;

  factory fromJson(Map<String, dynamic> json) => _$GhAsyncMergeDtoFromJson(json);
}

@Freezed(fromJson: true, toJson: false)
sealed class GhAsyncMergeDetailsDto with _$GhAsyncMergeDetailsDto {
  const factory({required String? message, required String? uuid}) = _GhAsyncMergeDetailsDto;

  factory fromJson(Map<String, dynamic> json) => _$GhAsyncMergeDetailsDtoFromJson(json);
}
