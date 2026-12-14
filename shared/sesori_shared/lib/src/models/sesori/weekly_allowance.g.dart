// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'weekly_allowance.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_WeeklyAllowance _$WeeklyAllowanceFromJson(Map json) => _WeeklyAllowance(
  pluginId: json['pluginId'] as String,
  accountId: json['accountId'] as String?,
  usedPercent: (json['usedPercent'] as num).toInt(),
  resetsAt: (json['resetsAt'] as num?)?.toInt(),
);

Map<String, dynamic> _$WeeklyAllowanceToJson(_WeeklyAllowance instance) =>
    <String, dynamic>{
      'pluginId': instance.pluginId,
      'accountId': ?instance.accountId,
      'usedPercent': instance.usedPercent,
      'resetsAt': ?instance.resetsAt,
    };

_WeeklyAllowanceListResponse _$WeeklyAllowanceListResponseFromJson(Map json) =>
    _WeeklyAllowanceListResponse(
      allowances: (json['allowances'] as List<dynamic>)
          .map(
            (e) =>
                WeeklyAllowance.fromJson(Map<String, dynamic>.from(e as Map)),
          )
          .toList(),
    );

Map<String, dynamic> _$WeeklyAllowanceListResponseToJson(
  _WeeklyAllowanceListResponse instance,
) => <String, dynamic>{
  'allowances': instance.allowances.map((e) => e.toJson()).toList(),
};
