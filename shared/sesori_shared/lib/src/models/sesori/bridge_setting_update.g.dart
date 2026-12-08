// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'bridge_setting_update.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

PullRequestRefreshIntervalSettingUpdate
_$PullRequestRefreshIntervalSettingUpdateFromJson(Map json) =>
    PullRequestRefreshIntervalSettingUpdate(
      intervalSeconds: strictIntJsonConverter.fromJson(json['intervalSeconds']),
      $type: json['type'] as String?,
    );

Map<String, dynamic> _$PullRequestRefreshIntervalSettingUpdateToJson(
  PullRequestRefreshIntervalSettingUpdate instance,
) => <String, dynamic>{
  'intervalSeconds': ?strictIntJsonConverter.toJson(instance.intervalSeconds),
  'type': instance.$type,
};

YoloSettingUpdate _$YoloSettingUpdateFromJson(Map json) => YoloSettingUpdate(
  enabled: json['enabled'] as bool,
  $type: json['type'] as String?,
);

Map<String, dynamic> _$YoloSettingUpdateToJson(YoloSettingUpdate instance) =>
    <String, dynamic>{'enabled': instance.enabled, 'type': instance.$type};

WarmUpPluginsOnSessionOpenSettingUpdate
_$WarmUpPluginsOnSessionOpenSettingUpdateFromJson(Map json) =>
    WarmUpPluginsOnSessionOpenSettingUpdate(
      enabled: json['enabled'] as bool,
      $type: json['type'] as String?,
    );

Map<String, dynamic> _$WarmUpPluginsOnSessionOpenSettingUpdateToJson(
  WarmUpPluginsOnSessionOpenSettingUpdate instance,
) => <String, dynamic>{'enabled': instance.enabled, 'type': instance.$type};

AgentToolsSettingUpdate _$AgentToolsSettingUpdateFromJson(Map json) =>
    AgentToolsSettingUpdate(
      enabled: json['enabled'] as bool,
      $type: json['type'] as String?,
    );

Map<String, dynamic> _$AgentToolsSettingUpdateToJson(
  AgentToolsSettingUpdate instance,
) => <String, dynamic>{'enabled': instance.enabled, 'type': instance.$type};

ToolGroupSettingUpdate _$ToolGroupSettingUpdateFromJson(Map json) =>
    ToolGroupSettingUpdate(
      id: json['id'] as String,
      enabled: json['enabled'] as bool,
      $type: json['type'] as String?,
    );

Map<String, dynamic> _$ToolGroupSettingUpdateToJson(
  ToolGroupSettingUpdate instance,
) => <String, dynamic>{
  'id': instance.id,
  'enabled': instance.enabled,
  'type': instance.$type,
};

ReleaseTrackSettingUpdate _$ReleaseTrackSettingUpdateFromJson(Map json) =>
    ReleaseTrackSettingUpdate(
      track: $enumDecode(
        _$BridgeReleaseTrackEnumMap,
        json['track'],
        unknownValue: BridgeReleaseTrack.unknown,
      ),
      $type: json['type'] as String?,
    );

Map<String, dynamic> _$ReleaseTrackSettingUpdateToJson(
  ReleaseTrackSettingUpdate instance,
) => <String, dynamic>{
  'track': _$BridgeReleaseTrackEnumMap[instance.track]!,
  'type': instance.$type,
};

const _$BridgeReleaseTrackEnumMap = {
  BridgeReleaseTrack.stable: 'stable',
  BridgeReleaseTrack.internal: 'internal',
  BridgeReleaseTrack.unknown: 'unknown',
};

PreventSleepSettingUpdate _$PreventSleepSettingUpdateFromJson(Map json) =>
    PreventSleepSettingUpdate(
      enabled: json['enabled'] as bool,
      $type: json['type'] as String?,
    );

Map<String, dynamic> _$PreventSleepSettingUpdateToJson(
  PreventSleepSettingUpdate instance,
) => <String, dynamic>{'enabled': instance.enabled, 'type': instance.$type};

CheckInsSettingUpdate _$CheckInsSettingUpdateFromJson(Map json) =>
    CheckInsSettingUpdate(
      settings: CheckInSettings.fromJson(
        Map<String, dynamic>.from(json['settings'] as Map),
      ),
      $type: json['type'] as String?,
    );

Map<String, dynamic> _$CheckInsSettingUpdateToJson(
  CheckInsSettingUpdate instance,
) => <String, dynamic>{
  'settings': instance.settings.toJson(),
  'type': instance.$type,
};

UnknownBridgeSettingUpdate _$UnknownBridgeSettingUpdateFromJson(Map json) =>
    UnknownBridgeSettingUpdate($type: json['type'] as String?);

Map<String, dynamic> _$UnknownBridgeSettingUpdateToJson(
  UnknownBridgeSettingUpdate instance,
) => <String, dynamic>{'type': instance.$type};

PullRequestRefreshIntervalOutOfRangeSettingUpdateRejection
_$PullRequestRefreshIntervalOutOfRangeSettingUpdateRejectionFromJson(
  Map json,
) => PullRequestRefreshIntervalOutOfRangeSettingUpdateRejection(
  minimumIntervalSeconds: strictIntJsonConverter.fromJson(
    json['minimumIntervalSeconds'],
  ),
  maximumIntervalSeconds: strictIntJsonConverter.fromJson(
    json['maximumIntervalSeconds'],
  ),
  $type: json['type'] as String?,
);

Map<String, dynamic>
_$PullRequestRefreshIntervalOutOfRangeSettingUpdateRejectionToJson(
  PullRequestRefreshIntervalOutOfRangeSettingUpdateRejection instance,
) => <String, dynamic>{
  'minimumIntervalSeconds': ?strictIntJsonConverter.toJson(
    instance.minimumIntervalSeconds,
  ),
  'maximumIntervalSeconds': ?strictIntJsonConverter.toJson(
    instance.maximumIntervalSeconds,
  ),
  'type': instance.$type,
};

UnknownBridgeSettingUpdateRejection
_$UnknownBridgeSettingUpdateRejectionFromJson(Map json) =>
    UnknownBridgeSettingUpdateRejection($type: json['type'] as String?);

Map<String, dynamic> _$UnknownBridgeSettingUpdateRejectionToJson(
  UnknownBridgeSettingUpdateRejection instance,
) => <String, dynamic>{'type': instance.$type};
