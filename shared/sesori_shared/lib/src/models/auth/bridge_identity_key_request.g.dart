// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'bridge_identity_key_request.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_BridgeIdentityKeyRequest _$BridgeIdentityKeyRequestFromJson(Map json) =>
    _BridgeIdentityKeyRequest(
      refreshToken: json['refreshToken'] as String,
      identityKey: json['identityKey'] as String,
    );

Map<String, dynamic> _$BridgeIdentityKeyRequestToJson(
  _BridgeIdentityKeyRequest instance,
) => <String, dynamic>{
  'refreshToken': instance.refreshToken,
  'identityKey': instance.identityKey,
};
