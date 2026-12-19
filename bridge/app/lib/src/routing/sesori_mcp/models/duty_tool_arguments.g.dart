// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'duty_tool_arguments.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_CreateDutyArguments _$CreateDutyArgumentsFromJson(Map json) => $checkedCreate(
  '_CreateDutyArguments',
  json,
  ($checkedConvert) {
    $checkKeys(
      json,
      allowedKeys: const [
        'name',
        'category',
        'projects',
        'owner',
        'schedule',
        'time_zone',
        'script',
        'every_minutes',
        'item_name',
        'item_summary',
        'item_details',
        'item_subtasks',
        'secret_id',
        'command',
      ],
    );
    final val = _CreateDutyArguments(
      name: $checkedConvert('name', (v) => v as String),
      category: $checkedConvert('category', (v) => v as String?),
      projects: $checkedConvert(
        'projects',
        (v) => (v as List<dynamic>?)?.map((e) => e as String).toList(),
      ),
      owner: $checkedConvert('owner', (v) => v as String?),
      schedule: $checkedConvert(
        'schedule',
        (v) => v == null
            ? null
            : DutyScheduleArgument.fromJson(
                Map<String, dynamic>.from(v as Map),
              ),
      ),
      timeZone: $checkedConvert('time_zone', (v) => v as String?),
      script: $checkedConvert('script', (v) => v as String?),
      everyMinutes: $checkedConvert(
        'every_minutes',
        (v) => (v as num?)?.toInt(),
      ),
      itemName: $checkedConvert('item_name', (v) => v as String?),
      itemSummary: $checkedConvert('item_summary', (v) => v as String?),
      itemDetails: $checkedConvert('item_details', (v) => v as String?),
      itemSubtasks: $checkedConvert(
        'item_subtasks',
        (v) => (v as List<dynamic>?)?.map((e) => e as String).toList(),
      ),
      secretId: $checkedConvert('secret_id', (v) => v as String?),
      command: $checkedConvert('command', (v) => v as String?),
    );
    return val;
  },
  fieldKeyMap: const {
    'timeZone': 'time_zone',
    'everyMinutes': 'every_minutes',
    'itemName': 'item_name',
    'itemSummary': 'item_summary',
    'itemDetails': 'item_details',
    'itemSubtasks': 'item_subtasks',
    'secretId': 'secret_id',
  },
);

_UpdateDutyArguments _$UpdateDutyArgumentsFromJson(Map json) => $checkedCreate(
  '_UpdateDutyArguments',
  json,
  ($checkedConvert) {
    $checkKeys(
      json,
      allowedKeys: const [
        'duty_id',
        'name',
        'category',
        'projects',
        'owner',
        'schedule',
        'time_zone',
        'script',
        'every_minutes',
        'item_name',
        'item_summary',
        'item_details',
        'item_subtasks',
        'enabled',
        'secret_id',
        'command',
      ],
    );
    final val = _UpdateDutyArguments(
      dutyId: $checkedConvert('duty_id', (v) => v as String),
      name: $checkedConvert('name', (v) => v as String?),
      category: $checkedConvert('category', (v) => v as String?),
      projects: $checkedConvert(
        'projects',
        (v) => (v as List<dynamic>?)?.map((e) => e as String).toList(),
      ),
      owner: $checkedConvert('owner', (v) => v as String?),
      schedule: $checkedConvert(
        'schedule',
        (v) => v == null
            ? null
            : DutyScheduleArgument.fromJson(
                Map<String, dynamic>.from(v as Map),
              ),
      ),
      timeZone: $checkedConvert('time_zone', (v) => v as String?),
      script: $checkedConvert('script', (v) => v as String?),
      everyMinutes: $checkedConvert(
        'every_minutes',
        (v) => (v as num?)?.toInt(),
      ),
      itemName: $checkedConvert('item_name', (v) => v as String?),
      itemSummary: $checkedConvert('item_summary', (v) => v as String?),
      itemDetails: $checkedConvert('item_details', (v) => v as String?),
      itemSubtasks: $checkedConvert(
        'item_subtasks',
        (v) => (v as List<dynamic>?)?.map((e) => e as String).toList(),
      ),
      enabled: $checkedConvert('enabled', (v) => v as bool?),
      secretId: $checkedConvert('secret_id', (v) => v as String?),
      command: $checkedConvert('command', (v) => v as String?),
    );
    return val;
  },
  fieldKeyMap: const {
    'dutyId': 'duty_id',
    'timeZone': 'time_zone',
    'everyMinutes': 'every_minutes',
    'itemName': 'item_name',
    'itemSummary': 'item_summary',
    'itemDetails': 'item_details',
    'itemSubtasks': 'item_subtasks',
    'secretId': 'secret_id',
  },
);

_DutyIdArguments _$DutyIdArgumentsFromJson(Map json) => $checkedCreate('_DutyIdArguments', json, ($checkedConvert) {
  $checkKeys(json, allowedKeys: const ['duty_id']);
  final val = _DutyIdArguments(
    dutyId: $checkedConvert('duty_id', (v) => v as String),
  );
  return val;
}, fieldKeyMap: const {'dutyId': 'duty_id'});

_RelativeScheduleArguments _$RelativeScheduleArgumentsFromJson(Map json) =>
    $checkedCreate('_RelativeScheduleArguments', json, ($checkedConvert) {
      final val = _RelativeScheduleArguments(
        minutes: $checkedConvert('minutes', (v) => (v as num).toInt()),
      );
      return val;
    });
