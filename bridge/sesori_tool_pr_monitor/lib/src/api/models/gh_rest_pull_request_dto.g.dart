// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'gh_rest_pull_request_dto.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_GhRestPullRequestDto _$GhRestPullRequestDtoFromJson(Map json) =>
    _GhRestPullRequestDto(
      state: $enumDecode(_$GhRestPullRequestStateDtoEnumMap, json['state']),
      merged: json['merged'] as bool,
      title: json['title'] as String,
      head: GhRestHeadDto.fromJson(
        Map<String, dynamic>.from(json['head'] as Map),
      ),
    );

const _$GhRestPullRequestStateDtoEnumMap = {
  GhRestPullRequestStateDto.open: 'open',
  GhRestPullRequestStateDto.closed: 'closed',
};

_GhRestHeadDto _$GhRestHeadDtoFromJson(Map json) =>
    _GhRestHeadDto(sha: json['sha'] as String);

_GhMergeResultDto _$GhMergeResultDtoFromJson(Map json) => _GhMergeResultDto(
  merged: json['merged'] as bool?,
  message: json['message'] as String?,
);

_GhStackDto _$GhStackDtoFromJson(Map json) => _GhStackDto(
  pullRequests: (json['pull_requests'] as List<dynamic>)
      .map(
        (e) =>
            GhStackPullRequestDto.fromJson(Map<String, dynamic>.from(e as Map)),
      )
      .toList(),
);

_GhStackPullRequestDto _$GhStackPullRequestDtoFromJson(Map json) =>
    _GhStackPullRequestDto(
      number: (json['number'] as num).toInt(),
      state: $enumDecode(_$GhRestPullRequestStateDtoEnumMap, json['state']),
    );

_GhAsyncMergeDto _$GhAsyncMergeDtoFromJson(Map json) => _GhAsyncMergeDto(
  status: $enumDecode(_$GhAsyncMergeStatusDtoEnumMap, json['status']),
  details: GhAsyncMergeDetailsDto.fromJson(
    Map<String, dynamic>.from(json['details'] as Map),
  ),
);

const _$GhAsyncMergeStatusDtoEnumMap = {
  GhAsyncMergeStatusDto.pending: 'pending',
  GhAsyncMergeStatusDto.merged: 'merged',
  GhAsyncMergeStatusDto.enqueued: 'enqueued',
  GhAsyncMergeStatusDto.failed: 'failed',
};

_GhAsyncMergeDetailsDto _$GhAsyncMergeDetailsDtoFromJson(Map json) =>
    _GhAsyncMergeDetailsDto(
      message: json['message'] as String?,
      uuid: json['uuid'] as String?,
    );
