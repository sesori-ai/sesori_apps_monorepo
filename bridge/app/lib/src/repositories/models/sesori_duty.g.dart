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
      $type: json['kind'] as String?,
    );

Map<String, dynamic> _$DutyCadenceScheduledToJson(
  DutyCadenceScheduled instance,
) => <String, dynamic>{
  'schedule': instance.schedule.toJson(),
  'timeZone': instance.timeZone,
  'kind': instance.$type,
};

DutyCadenceScript _$DutyCadenceScriptFromJson(Map json) => DutyCadenceScript(
  script: json['script'] as String,
  everyMinutes: (json['everyMinutes'] as num).toInt(),
  $type: json['kind'] as String?,
);

Map<String, dynamic> _$DutyCadenceScriptToJson(DutyCadenceScript instance) =>
    <String, dynamic>{
      'script': instance.script,
      'everyMinutes': instance.everyMinutes,
      'kind': instance.$type,
    };

_WorkTemplate _$WorkTemplateFromJson(Map json) => _WorkTemplate(
  name: json['name'] as String,
  summary: json['summary'] as String?,
  details: json['details'] as String?,
  subtasks: (json['subtasks'] as List<dynamic>)
      .map((e) => e as String)
      .toList(),
  command: json['command'] == null
      ? null
      : WorkCommand.fromJson(Map<String, dynamic>.from(json['command'] as Map)),
);

Map<String, dynamic> _$WorkTemplateToJson(_WorkTemplate instance) =>
    <String, dynamic>{
      'name': instance.name,
      'summary': ?instance.summary,
      'details': ?instance.details,
      'subtasks': instance.subtasks,
      'command': ?instance.command?.toJson(),
    };

_WorkCommand _$WorkCommandFromJson(Map json) => _WorkCommand(
  command: json['command'] as String,
  workingDirectory: json['workingDirectory'] as String,
);

Map<String, dynamic> _$WorkCommandToJson(_WorkCommand instance) =>
    <String, dynamic>{
      'command': instance.command,
      'workingDirectory': instance.workingDirectory,
    };
