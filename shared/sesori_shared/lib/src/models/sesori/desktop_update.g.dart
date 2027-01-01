// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'desktop_update.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_DesktopUpdateVersion _$DesktopUpdateVersionFromJson(Map json) =>
    _DesktopUpdateVersion(
      version: json['version'] as String,
      internalBuildNumber: (json['internalBuildNumber'] as num?)?.toInt(),
    );

Map<String, dynamic> _$DesktopUpdateVersionToJson(
  _DesktopUpdateVersion instance,
) => <String, dynamic>{
  'version': instance.version,
  'internalBuildNumber': ?instance.internalBuildNumber,
};

DesktopUpdateOfferNone _$DesktopUpdateOfferNoneFromJson(Map json) =>
    DesktopUpdateOfferNone($type: json['status'] as String?);

Map<String, dynamic> _$DesktopUpdateOfferNoneToJson(
  DesktopUpdateOfferNone instance,
) => <String, dynamic>{'status': instance.$type};

DesktopUpdateOfferReady _$DesktopUpdateOfferReadyFromJson(Map json) =>
    DesktopUpdateOfferReady(
      update: DesktopUpdateVersion.fromJson(
        Map<String, dynamic>.from(json['update'] as Map),
      ),
      $type: json['status'] as String?,
    );

Map<String, dynamic> _$DesktopUpdateOfferReadyToJson(
  DesktopUpdateOfferReady instance,
) => <String, dynamic>{
  'update': instance.update.toJson(),
  'status': instance.$type,
};

DesktopUpdateOfferRestartWhenIdle _$DesktopUpdateOfferRestartWhenIdleFromJson(
  Map json,
) => DesktopUpdateOfferRestartWhenIdle(
  update: DesktopUpdateVersion.fromJson(
    Map<String, dynamic>.from(json['update'] as Map),
  ),
  waitingFor: json['waitingFor'] == null
      ? null
      : RestartWait.fromJson(
          Map<String, dynamic>.from(json['waitingFor'] as Map),
        ),
  $type: json['status'] as String?,
);

Map<String, dynamic> _$DesktopUpdateOfferRestartWhenIdleToJson(
  DesktopUpdateOfferRestartWhenIdle instance,
) => <String, dynamic>{
  'update': instance.update.toJson(),
  'waitingFor': ?instance.waitingFor?.toJson(),
  'status': instance.$type,
};

_RestartWait _$RestartWaitFromJson(Map json) => _RestartWait(
  impact: RestartImpact.fromJson(
    Map<String, dynamic>.from(json['impact'] as Map),
  ),
  sessionCount: (json['sessionCount'] as num).toInt(),
  quietPluginIds: (json['quietPluginIds'] as List<dynamic>)
      .map((e) => e as String)
      .toList(),
  activityUnavailable: json['activityUnavailable'] as bool,
);

Map<String, dynamic> _$RestartWaitToJson(_RestartWait instance) =>
    <String, dynamic>{
      'impact': instance.impact.toJson(),
      'sessionCount': instance.sessionCount,
      'quietPluginIds': instance.quietPluginIds,
      'activityUnavailable': instance.activityUnavailable,
    };

_RestartToUpdateRequest _$RestartToUpdateRequestFromJson(Map json) =>
    _RestartToUpdateRequest(
      timing: $enumDecode(_$DesktopRestartTimingEnumMap, json['timing']),
    );

Map<String, dynamic> _$RestartToUpdateRequestToJson(
  _RestartToUpdateRequest instance,
) => <String, dynamic>{
  'timing': _$DesktopRestartTimingEnumMap[instance.timing]!,
};

const _$DesktopRestartTimingEnumMap = {
  DesktopRestartTiming.now: 'now',
  DesktopRestartTiming.whenIdle: 'when_idle',
};
