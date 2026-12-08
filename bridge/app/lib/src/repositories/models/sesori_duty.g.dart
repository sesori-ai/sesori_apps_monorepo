// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'sesori_duty.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

DutyCadenceScheduled _$DutyCadenceScheduledFromJson(Map json) =>
    DutyCadenceScheduled(
      schedule: TaskSchedule.fromJson(
        Map<String, dynamic>.from(json['schedule'] as Map),
      ),
      timeZone: json['timeZone'] as String,
    );

Map<String, dynamic> _$DutyCadenceScheduledToJson(
  DutyCadenceScheduled instance,
) => <String, dynamic>{
  'schedule': instance.schedule.toJson(),
  'timeZone': instance.timeZone,
};

_WorkTemplate _$WorkTemplateFromJson(Map json) => _WorkTemplate(
  name: json['name'] as String,
  summary: json['summary'] as String?,
  details: json['details'] as String?,
  subtasks: (json['subtasks'] as List<dynamic>)
      .map((e) => e as String)
      .toList(),
);

Map<String, dynamic> _$WorkTemplateToJson(_WorkTemplate instance) =>
    <String, dynamic>{
      'name': instance.name,
      'summary': ?instance.summary,
      'details': ?instance.details,
      'subtasks': instance.subtasks,
    };
