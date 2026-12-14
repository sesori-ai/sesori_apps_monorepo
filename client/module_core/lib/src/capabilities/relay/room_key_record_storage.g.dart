// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'room_key_record_storage.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_RoomKeyRecord _$RoomKeyRecordFromJson(Map json) => _RoomKeyRecord(
  bridgeId: json['bridgeId'] as String,
  identityKey: json['identityKey'] as String,
  roomKey: json['roomKey'] as String,
);

Map<String, dynamic> _$RoomKeyRecordToJson(_RoomKeyRecord instance) =>
    <String, dynamic>{
      'bridgeId': instance.bridgeId,
      'identityKey': instance.identityKey,
      'roomKey': instance.roomKey,
    };

_RoomKeyRecordList _$RoomKeyRecordListFromJson(Map json) => _RoomKeyRecordList(
  records: (json['records'] as List<dynamic>)
      .map((e) => RoomKeyRecord.fromJson(Map<String, dynamic>.from(e as Map)))
      .toList(),
);

Map<String, dynamic> _$RoomKeyRecordListToJson(_RoomKeyRecordList instance) =>
    <String, dynamic>{
      'records': instance.records.map((e) => e.toJson()).toList(),
    };
