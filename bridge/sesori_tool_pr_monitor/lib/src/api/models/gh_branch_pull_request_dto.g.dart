// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'gh_branch_pull_request_dto.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_GhBranchPullRequestDto _$GhBranchPullRequestDtoFromJson(Map json) =>
    _GhBranchPullRequestDto(
      state: $enumDecode(_$GhPullRequestStateDtoEnumMap, json['state']),
      headRefOid: json['headRefOid'] as String,
    );

const _$GhPullRequestStateDtoEnumMap = {
  GhPullRequestStateDto.open: 'OPEN',
  GhPullRequestStateDto.merged: 'MERGED',
  GhPullRequestStateDto.closed: 'CLOSED',
};
