// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'pull_request_monitor_config.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_PullRequestMonitorConfig _$PullRequestMonitorConfigFromJson(Map json) =>
    _PullRequestMonitorConfig(
      autoMerge: json['autoMerge'] as bool,
      repositoryAutoMerge: Map<String, bool>.from(
        json['repositoryAutoMerge'] as Map,
      ),
      quietMinutes: (json['quietMinutes'] as num).toInt(),
      ciWaitMinutes: (json['ciWaitMinutes'] as num).toInt(),
      idleReminderMinutes: (json['idleReminderMinutes'] as num?)?.toInt(),
      replyLogins:
          (json['replyLogins'] as List<dynamic>?)
              ?.map((e) => e as String)
              .toList() ??
          ['sesori-bot[bot]'],
      requiredReviewers:
          (json['requiredReviewers'] as List<dynamic>?)
              ?.map((e) => e as String)
              .toList() ??
          [],
      ignoredChecks:
          (json['ignoredChecks'] as List<dynamic>?)
              ?.map((e) => e as String)
              .toList() ??
          ['cla'],
      replyTokenCommand:
          (json['replyTokenCommand'] as List<dynamic>?)
              ?.map((e) => e as String)
              .toList() ??
          [],
    );

Map<String, dynamic> _$PullRequestMonitorConfigToJson(
  _PullRequestMonitorConfig instance,
) => <String, dynamic>{
  'autoMerge': instance.autoMerge,
  'repositoryAutoMerge': instance.repositoryAutoMerge,
  'quietMinutes': instance.quietMinutes,
  'ciWaitMinutes': instance.ciWaitMinutes,
  'idleReminderMinutes': ?instance.idleReminderMinutes,
  'replyLogins': instance.replyLogins,
  'requiredReviewers': instance.requiredReviewers,
  'ignoredChecks': instance.ignoredChecks,
  'replyTokenCommand': instance.replyTokenCommand,
};
