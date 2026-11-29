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
  $type: json['status'] as String?,
);

Map<String, dynamic> _$DesktopUpdateOfferRestartWhenIdleToJson(
  DesktopUpdateOfferRestartWhenIdle instance,
) => <String, dynamic>{
  'update': instance.update.toJson(),
  'status': instance.$type,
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
