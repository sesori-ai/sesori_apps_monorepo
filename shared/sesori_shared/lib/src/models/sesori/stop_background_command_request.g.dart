// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'stop_background_command_request.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_StopBackgroundCommandRequest _$StopBackgroundCommandRequestFromJson(
  Map json,
) => _StopBackgroundCommandRequest(
  sessionId: json['sessionId'] as String,
  commandId: json['commandId'] as String,
);

Map<String, dynamic> _$StopBackgroundCommandRequestToJson(
  _StopBackgroundCommandRequest instance,
) => <String, dynamic>{
  'sessionId': instance.sessionId,
  'commandId': instance.commandId,
};

StopBackgroundCommandStopped _$StopBackgroundCommandStoppedFromJson(Map json) =>
    StopBackgroundCommandStopped($type: json['kind'] as String?);

Map<String, dynamic> _$StopBackgroundCommandStoppedToJson(
  StopBackgroundCommandStopped instance,
) => <String, dynamic>{'kind': instance.$type};

StopBackgroundCommandRefused _$StopBackgroundCommandRefusedFromJson(Map json) =>
    StopBackgroundCommandRefused(
      reason: json['reason'] as String,
      $type: json['kind'] as String?,
    );

Map<String, dynamic> _$StopBackgroundCommandRefusedToJson(
  StopBackgroundCommandRefused instance,
) => <String, dynamic>{'reason': instance.reason, 'kind': instance.$type};

StopBackgroundCommandUnknown _$StopBackgroundCommandUnknownFromJson(Map json) =>
    StopBackgroundCommandUnknown($type: json['kind'] as String?);

Map<String, dynamic> _$StopBackgroundCommandUnknownToJson(
  StopBackgroundCommandUnknown instance,
) => <String, dynamic>{'kind': instance.$type};
