// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'pull_request_readiness_grant.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_PullRequestReadinessGrant _$PullRequestReadinessGrantFromJson(Map json) =>
    _PullRequestReadinessGrant(
      headSha: json['headSha'] as String,
      baseBranch: json['baseBranch'] as String,
      failedMerge: $enumDecodeNullable(
        _$PullRequestFailedMergeEnumMap,
        json['failedMerge'],
      ),
    );

Map<String, dynamic> _$PullRequestReadinessGrantToJson(
  _PullRequestReadinessGrant instance,
) => <String, dynamic>{
  'headSha': instance.headSha,
  'baseBranch': instance.baseBranch,
  'failedMerge': ?_$PullRequestFailedMergeEnumMap[instance.failedMerge],
};

const _$PullRequestFailedMergeEnumMap = {
  PullRequestFailedMerge.awaitingChange: 'awaitingChange',
  PullRequestFailedMerge.retryDue: 'retryDue',
};
