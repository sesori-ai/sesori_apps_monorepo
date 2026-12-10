// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'sesori_calendar.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_SesoriCalendar _$SesoriCalendarFromJson(Map json) => _SesoriCalendar(
  from: (json['from'] as num).toInt(),
  until: (json['until'] as num).toInt(),
  duties: (json['duties'] as List<dynamic>)
      .map(
        (e) => SesoriCalendarDuty.fromJson(Map<String, dynamic>.from(e as Map)),
      )
      .toList(),
  occurrences: (json['occurrences'] as List<dynamic>)
      .map(
        (e) =>
            SesoriDutyOccurrence.fromJson(Map<String, dynamic>.from(e as Map)),
      )
      .toList(),
);

Map<String, dynamic> _$SesoriCalendarToJson(_SesoriCalendar instance) =>
    <String, dynamic>{
      'from': instance.from,
      'until': instance.until,
      'duties': instance.duties.map((e) => e.toJson()).toList(),
      'occurrences': instance.occurrences.map((e) => e.toJson()).toList(),
    };

_SesoriCalendarDuty _$SesoriCalendarDutyFromJson(Map json) =>
    _SesoriCalendarDuty(
      id: json['id'] as String,
      name: json['name'] as String,
      category: json['category'] as String?,
      projects: (json['projects'] as List<dynamic>)
          .map((e) => e as String)
          .toList(),
      ownerAgentId: json['ownerAgentId'] as String?,
      cadence: SesoriDutyCadence.fromJson(
        Map<String, dynamic>.from(json['cadence'] as Map),
      ),
      itemName: json['itemName'] as String,
      enabled: json['enabled'] as bool,
      nextDueAt: (json['nextDueAt'] as num?)?.toInt(),
    );

Map<String, dynamic> _$SesoriCalendarDutyToJson(_SesoriCalendarDuty instance) =>
    <String, dynamic>{
      'id': instance.id,
      'name': instance.name,
      'category': ?instance.category,
      'projects': instance.projects,
      'ownerAgentId': ?instance.ownerAgentId,
      'cadence': instance.cadence.toJson(),
      'itemName': instance.itemName,
      'enabled': instance.enabled,
      'nextDueAt': ?instance.nextDueAt,
    };

SesoriDutyCadenceScheduled _$SesoriDutyCadenceScheduledFromJson(Map json) =>
    SesoriDutyCadenceScheduled(
      schedule: TaskSchedule.fromJson(
        Map<String, dynamic>.from(json['schedule'] as Map),
      ),
      timeZone: json['timeZone'] as String,
      $type: json['kind'] as String?,
    );

Map<String, dynamic> _$SesoriDutyCadenceScheduledToJson(
  SesoriDutyCadenceScheduled instance,
) => <String, dynamic>{
  'schedule': instance.schedule.toJson(),
  'timeZone': instance.timeZone,
  'kind': instance.$type,
};

SesoriDutyCadenceScript _$SesoriDutyCadenceScriptFromJson(Map json) =>
    SesoriDutyCadenceScript(
      everyMinutes: (json['everyMinutes'] as num).toInt(),
      $type: json['kind'] as String?,
    );

Map<String, dynamic> _$SesoriDutyCadenceScriptToJson(
  SesoriDutyCadenceScript instance,
) => <String, dynamic>{
  'everyMinutes': instance.everyMinutes,
  'kind': instance.$type,
};

SesoriDutyCadenceUnknown _$SesoriDutyCadenceUnknownFromJson(Map json) =>
    SesoriDutyCadenceUnknown($type: json['kind'] as String?);

Map<String, dynamic> _$SesoriDutyCadenceUnknownToJson(
  SesoriDutyCadenceUnknown instance,
) => <String, dynamic>{'kind': instance.$type};

_SesoriDutyOccurrence _$SesoriDutyOccurrenceFromJson(Map json) =>
    _SesoriDutyOccurrence(
      dutyId: json['dutyId'] as String,
      at: (json['at'] as num).toInt(),
    );

Map<String, dynamic> _$SesoriDutyOccurrenceToJson(
  _SesoriDutyOccurrence instance,
) => <String, dynamic>{'dutyId': instance.dutyId, 'at': instance.at};
