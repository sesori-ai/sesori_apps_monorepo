// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'pull_request_readiness_hold.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

PullRequestReadinessHoldUnbound _$PullRequestReadinessHoldUnboundFromJson(
  Map json,
) => PullRequestReadinessHoldUnbound($type: json['kind'] as String?);

Map<String, dynamic> _$PullRequestReadinessHoldUnboundToJson(
  PullRequestReadinessHoldUnbound instance,
) => <String, dynamic>{'kind': instance.$type};

PullRequestReadinessHoldAtHead _$PullRequestReadinessHoldAtHeadFromJson(
  Map json,
) => PullRequestReadinessHoldAtHead(
  sha: json['sha'] as String,
  $type: json['kind'] as String?,
);

Map<String, dynamic> _$PullRequestReadinessHoldAtHeadToJson(
  PullRequestReadinessHoldAtHead instance,
) => <String, dynamic>{'sha': instance.sha, 'kind': instance.$type};
