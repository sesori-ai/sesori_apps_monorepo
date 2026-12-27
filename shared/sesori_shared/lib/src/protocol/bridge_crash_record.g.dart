// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'bridge_crash_record.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_BridgeCrashRecord _$BridgeCrashRecordFromJson(Map json) => _BridgeCrashRecord(
  type: json['type'] as String,
  frames: (json['frames'] as List<dynamic>).map((e) => e as String).toList(),
  bridgeVersion: json['bridgeVersion'] as String,
  at: DateTime.parse(json['at'] as String),
);

Map<String, dynamic> _$BridgeCrashRecordToJson(_BridgeCrashRecord instance) =>
    <String, dynamic>{
      'type': instance.type,
      'frames': instance.frames,
      'bridgeVersion': instance.bridgeVersion,
      'at': instance.at.toIso8601String(),
    };
