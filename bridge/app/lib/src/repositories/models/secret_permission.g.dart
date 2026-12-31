// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'secret_permission.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_SecretTimePermissions _$SecretTimePermissionsFromJson(Map json) => _SecretTimePermissions(
  byAgentId: (json['byAgentId'] as Map).map(
    (k, e) => MapEntry(
      k as String,
      SecretTimePermission.fromJson(Map<String, dynamic>.from(e as Map)),
    ),
  ),
);

Map<String, dynamic> _$SecretTimePermissionsToJson(
  _SecretTimePermissions instance,
) => <String, dynamic>{
  'byAgentId': instance.byAgentId.map((k, e) => MapEntry(k, e.toJson())),
};

_SecretTimePermission _$SecretTimePermissionFromJson(Map json) => _SecretTimePermission(
  from: (json['from'] as num).toInt(),
  until: (json['until'] as num).toInt(),
  endedAt: (json['endedAt'] as num?)?.toInt(),
);

Map<String, dynamic> _$SecretTimePermissionToJson(
  _SecretTimePermission instance,
) => <String, dynamic>{
  'from': instance.from,
  'until': instance.until,
  'endedAt': ?instance.endedAt,
};
