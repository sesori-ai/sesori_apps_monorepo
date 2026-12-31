// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'check_in_settings.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_CheckInSettings _$CheckInSettingsFromJson(Map json) => _CheckInSettings(
  cadenceMinutes: strictIntJsonConverter.fromJson(json['cadenceMinutes']),
  quietHours: json['quietHours'] == null
      ? null
      : CheckInQuietHours.fromJson(
          Map<String, dynamic>.from(json['quietHours'] as Map),
        ),
  dailyCheckInCap: strictIntJsonConverter.fromJson(json['dailyCheckInCap']),
  autoContinueAfterQuota: json['autoContinueAfterQuota'] as bool? ?? true,
);

Map<String, dynamic> _$CheckInSettingsToJson(
  _CheckInSettings instance,
) => <String, dynamic>{
  'cadenceMinutes': ?strictIntJsonConverter.toJson(instance.cadenceMinutes),
  'quietHours': ?instance.quietHours?.toJson(),
  'dailyCheckInCap': ?strictIntJsonConverter.toJson(instance.dailyCheckInCap),
  'autoContinueAfterQuota': instance.autoContinueAfterQuota,
};

_CheckInQuietHours _$CheckInQuietHoursFromJson(Map json) => _CheckInQuietHours(
  startMinute: strictIntJsonConverter.fromJson(json['startMinute']),
  endMinute: strictIntJsonConverter.fromJson(json['endMinute']),
);

Map<String, dynamic> _$CheckInQuietHoursToJson(_CheckInQuietHours instance) =>
    <String, dynamic>{
      'startMinute': ?strictIntJsonConverter.toJson(instance.startMinute),
      'endMinute': ?strictIntJsonConverter.toJson(instance.endMinute),
    };
