// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'harness_process_record.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_HarnessProcessRecords _$HarnessProcessRecordsFromJson(Map json) => _HarnessProcessRecords(
  processes: (json['processes'] as List<dynamic>)
      .map(
        (e) => HarnessProcessRecord.fromJson(
          Map<String, dynamic>.from(e as Map),
        ),
      )
      .toList(),
);

Map<String, dynamic> _$HarnessProcessRecordsToJson(
  _HarnessProcessRecords instance,
) => <String, dynamic>{
  'processes': instance.processes.map((e) => e.toJson()).toList(),
};

_HarnessProcessRecord _$HarnessProcessRecordFromJson(Map json) => _HarnessProcessRecord(
  pid: (json['pid'] as num).toInt(),
  startMarker: json['startMarker'] as String,
  executable: json['executable'] as String,
  lastArgument: json['lastArgument'] as String?,
  sharedHelperArguments: (json['sharedHelperArguments'] as List<dynamic>).map((e) => e as String).toList(),
  bridgePid: (json['bridgePid'] as num).toInt(),
  bridgeStartMarker: json['bridgeStartMarker'] as String,
  bridgeCommandLine: json['bridgeCommandLine'] as String,
);

Map<String, dynamic> _$HarnessProcessRecordToJson(
  _HarnessProcessRecord instance,
) => <String, dynamic>{
  'pid': instance.pid,
  'startMarker': instance.startMarker,
  'executable': instance.executable,
  'lastArgument': ?instance.lastArgument,
  'sharedHelperArguments': instance.sharedHelperArguments,
  'bridgePid': instance.bridgePid,
  'bridgeStartMarker': instance.bridgeStartMarker,
  'bridgeCommandLine': instance.bridgeCommandLine,
};
