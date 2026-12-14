// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'device_keys_response.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_DeviceKeysResponse _$DeviceKeysResponseFromJson(Map json) =>
    _DeviceKeysResponse(
      deviceKeys: (json['deviceKeys'] as List<dynamic>)
          .map(
            (e) =>
                DeviceKeySummary.fromJson(Map<String, dynamic>.from(e as Map)),
          )
          .toList(),
      legacyClientsRefused: json['legacyClientsRefused'] as bool,
    );

Map<String, dynamic> _$DeviceKeysResponseToJson(_DeviceKeysResponse instance) =>
    <String, dynamic>{
      'deviceKeys': instance.deviceKeys.map((e) => e.toJson()).toList(),
      'legacyClientsRefused': instance.legacyClientsRefused,
    };

_DeviceKeySummary _$DeviceKeySummaryFromJson(Map json) => _DeviceKeySummary(
  publicKey: json['publicKey'] as String,
  createdAt: DateTime.parse(json['createdAt'] as String),
);

Map<String, dynamic> _$DeviceKeySummaryToJson(_DeviceKeySummary instance) =>
    <String, dynamic>{
      'publicKey': instance.publicKey,
      'createdAt': instance.createdAt.toIso8601String(),
    };
