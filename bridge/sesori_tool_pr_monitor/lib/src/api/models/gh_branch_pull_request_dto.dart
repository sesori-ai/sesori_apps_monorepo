import "package:freezed_annotation/freezed_annotation.dart";

import "gh_pull_request_dto.dart";

part "gh_branch_pull_request_dto.freezed.dart";
part "gh_branch_pull_request_dto.g.dart";

/// `gh pr view <branch> --json state,headRefOid`: the pull request whose head
/// is a branch.
@Freezed(fromJson: true, toJson: false)
sealed class GhBranchPullRequestDto with _$GhBranchPullRequestDto {
  const factory({required GhPullRequestStateDto state, required String headRefOid}) = _GhBranchPullRequestDto;

  factory fromJson(Map<String, dynamic> json) => _$GhBranchPullRequestDtoFromJson(json);
}
