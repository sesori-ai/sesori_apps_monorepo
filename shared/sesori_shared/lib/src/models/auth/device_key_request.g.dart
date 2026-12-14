// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'device_key_request.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_DeviceKeyRequest _$DeviceKeyRequestFromJson(Map json) => _DeviceKeyRequest(
  refreshToken: json['refreshToken'] as String,
  publicKey: json['publicKey'] as String,
);

Map<String, dynamic> _$DeviceKeyRequestToJson(_DeviceKeyRequest instance) =>
    <String, dynamic>{
      'refreshToken': instance.refreshToken,
      'publicKey': instance.publicKey,
    };
