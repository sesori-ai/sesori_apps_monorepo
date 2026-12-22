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
  pluginId: json['pluginId'] as String?,
  workingDirectory: json['workingDirectory'] as String?,
  startMarker: json['startMarker'] as String,
  program: json['program'] as String,
  sharedHelperArguments: (json['sharedHelperArguments'] as List<dynamic>).map((e) => e as String).toList(),
  bridgePid: (json['bridgePid'] as num).toInt(),
  bridgeStartMarker: json['bridgeStartMarker'] as String,
  bridgeExecutable: json['bridgeExecutable'] as String?,
);

Map<String, dynamic> _$HarnessProcessRecordToJson(
  _HarnessProcessRecord instance,
) => <String, dynamic>{
  'pid': instance.pid,
  'pluginId': ?instance.pluginId,
  'workingDirectory': ?instance.workingDirectory,
  'startMarker': instance.startMarker,
  'program': instance.program,
  'sharedHelperArguments': instance.sharedHelperArguments,
  'bridgePid': instance.bridgePid,
  'bridgeStartMarker': instance.bridgeStartMarker,
  'bridgeExecutable': ?instance.bridgeExecutable,
};
