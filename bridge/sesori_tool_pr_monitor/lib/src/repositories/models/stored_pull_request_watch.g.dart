// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'stored_pull_request_watch.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_StoredPullRequestWatch _$StoredPullRequestWatchFromJson(Map json) =>
    _StoredPullRequestWatch(
      owner: json['owner'] as String,
      repo: json['repo'] as String,
      number: (json['number'] as num).toInt(),
      title: json['title'] as String,
      autoMerge: json['autoMerge'] as bool,
      autoMergeSource:
          $enumDecodeNullable(
            _$PullRequestAutoMergeSourceEnumMap,
            json['autoMergeSource'],
          ) ??
          PullRequestAutoMergeSource.unrecorded,
      requiredReviewers: (json['requiredReviewers'] as List<dynamic>?)
          ?.map((e) => e as String)
          .toList(),
      baseline: PullRequestBaseline.fromJson(
        Map<String, dynamic>.from(json['baseline'] as Map),
      ),
      lastReportAt: DateTime.parse(json['lastReportAt'] as String),
      status: PullRequestWatchStatus.fromJson(
        Map<String, dynamic>.from(json['status'] as Map),
      ),
      readinessGrant: json['readinessGrant'] == null
          ? null
          : PullRequestReadinessGrant.fromJson(
              Map<String, dynamic>.from(json['readinessGrant'] as Map),
            ),
      readinessHold: json['readinessHold'] == null
          ? null
          : PullRequestReadinessHold.fromJson(
              Map<String, dynamic>.from(json['readinessHold'] as Map),
            ),
    );

Map<String, dynamic> _$StoredPullRequestWatchToJson(
  _StoredPullRequestWatch instance,
) => <String, dynamic>{
  'owner': instance.owner,
  'repo': instance.repo,
  'number': instance.number,
  'title': instance.title,
  'autoMerge': instance.autoMerge,
  'autoMergeSource':
      _$PullRequestAutoMergeSourceEnumMap[instance.autoMergeSource]!,
  'requiredReviewers': ?instance.requiredReviewers,
  'baseline': instance.baseline.toJson(),
  'lastReportAt': instance.lastReportAt.toIso8601String(),
  'status': instance.status.toJson(),
  'readinessGrant': ?instance.readinessGrant?.toJson(),
  'readinessHold': ?instance.readinessHold?.toJson(),
};

const _$PullRequestAutoMergeSourceEnumMap = {
  PullRequestAutoMergeSource.requested: 'requested',
  PullRequestAutoMergeSource.repositorySetting: 'repositorySetting',
  PullRequestAutoMergeSource.defaultSetting: 'defaultSetting',
  PullRequestAutoMergeSource.appSwitch: 'appSwitch',
  PullRequestAutoMergeSource.unrecorded: 'unrecorded',
};
