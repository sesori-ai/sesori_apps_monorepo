// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'start_session_process_response.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

StartSessionProcessStarted _$StartSessionProcessStartedFromJson(Map json) =>
    StartSessionProcessStarted($type: json['type'] as String?);

Map<String, dynamic> _$StartSessionProcessStartedToJson(
  StartSessionProcessStarted instance,
) => <String, dynamic>{'type': instance.$type};

StartSessionProcessRefused _$StartSessionProcessRefusedFromJson(Map json) =>
    StartSessionProcessRefused(
      message: json['message'] as String?,
      $type: json['type'] as String?,
    );

Map<String, dynamic> _$StartSessionProcessRefusedToJson(
  StartSessionProcessRefused instance,
) => <String, dynamic>{'message': ?instance.message, 'type': instance.$type};

StartSessionProcessUnknown _$StartSessionProcessUnknownFromJson(Map json) =>
    StartSessionProcessUnknown($type: json['type'] as String?);

Map<String, dynamic> _$StartSessionProcessUnknownToJson(
  StartSessionProcessUnknown instance,
) => <String, dynamic>{'type': instance.$type};
