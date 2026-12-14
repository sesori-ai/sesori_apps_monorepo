// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'sesori_setup_request.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_SesoriSetupRequest _$SesoriSetupRequestFromJson(Map json) =>
    _SesoriSetupRequest(
      profileName: json['profileName'] as String,
      pluginId: json['pluginId'] as String,
      accountId: json['accountId'] as String?,
    );

Map<String, dynamic> _$SesoriSetupRequestToJson(_SesoriSetupRequest instance) =>
    <String, dynamic>{
      'profileName': instance.profileName,
      'pluginId': instance.pluginId,
      'accountId': ?instance.accountId,
    };
