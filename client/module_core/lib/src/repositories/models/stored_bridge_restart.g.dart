// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'stored_bridge_restart.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_StoredBridgeRestart _$StoredBridgeRestartFromJson(Map json) =>
    _StoredBridgeRestart(
      bridgeId: json['bridgeId'] as String,
      app: $enumDecode(_$RestartingAppEnumMap, json['app']),
      startedAt: DateTime.parse(json['startedAt'] as String),
    );

Map<String, dynamic> _$StoredBridgeRestartToJson(
  _StoredBridgeRestart instance,
) => <String, dynamic>{
  'bridgeId': instance.bridgeId,
  'app': _$RestartingAppEnumMap[instance.app]!,
  'startedAt': instance.startedAt.toIso8601String(),
};

const _$RestartingAppEnumMap = {
  RestartingApp.sesoriDesktop: 'sesoriDesktop',
  RestartingApp.bridge: 'bridge',
};
