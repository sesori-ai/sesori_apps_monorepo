// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'sesori_secrets.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_SesoriSecretList _$SesoriSecretListFromJson(Map json) => _SesoriSecretList(
  secrets: (json['secrets'] as List<dynamic>)
      .map(
        (e) =>
            SesoriSecretSummary.fromJson(Map<String, dynamic>.from(e as Map)),
      )
      .toList(),
);

Map<String, dynamic> _$SesoriSecretListToJson(_SesoriSecretList instance) =>
    <String, dynamic>{
      'secrets': instance.secrets.map((e) => e.toJson()).toList(),
    };

_SesoriSecretSummary _$SesoriSecretSummaryFromJson(Map json) =>
    _SesoriSecretSummary(
      id: json['id'] as String,
      title: json['title'] as String,
      note: json['note'] as String?,
      form: $enumDecode(
        _$PageSecretFormEnumMap,
        json['form'],
        unknownValue: PageSecretForm.unknown,
      ),
      retention: $enumDecode(
        _$PageSecretRetentionEnumMap,
        json['retention'],
        unknownValue: PageSecretRetention.unknown,
      ),
      askedBy: json['askedBy'] as String?,
      receivedAt: (json['receivedAt'] as num).toInt(),
      expiresAt: (json['expiresAt'] as num?)?.toInt(),
      lastUsedAt: (json['lastUsedAt'] as num?)?.toInt(),
      alwaysAllowed: json['alwaysAllowed'] as bool,
    );

Map<String, dynamic> _$SesoriSecretSummaryToJson(
  _SesoriSecretSummary instance,
) => <String, dynamic>{
  'id': instance.id,
  'title': instance.title,
  'note': ?instance.note,
  'form': _$PageSecretFormEnumMap[instance.form]!,
  'retention': _$PageSecretRetentionEnumMap[instance.retention]!,
  'askedBy': ?instance.askedBy,
  'receivedAt': instance.receivedAt,
  'expiresAt': ?instance.expiresAt,
  'lastUsedAt': ?instance.lastUsedAt,
  'alwaysAllowed': instance.alwaysAllowed,
};

const _$PageSecretFormEnumMap = {
  PageSecretForm.key: 'key',
  PageSecretForm.usernamePassword: 'usernamePassword',
  PageSecretForm.unknown: 'unknown',
};

const _$PageSecretRetentionEnumMap = {
  PageSecretRetention.persistent: 'persistent',
  PageSecretRetention.ephemeral: 'ephemeral',
  PageSecretRetention.unknown: 'unknown',
};

_RemoveSecretRequest _$RemoveSecretRequestFromJson(Map json) =>
    _RemoveSecretRequest(secretId: json['secretId'] as String);

Map<String, dynamic> _$RemoveSecretRequestToJson(
  _RemoveSecretRequest instance,
) => <String, dynamic>{'secretId': instance.secretId};

_UpdateSecretRequest _$UpdateSecretRequestFromJson(Map json) =>
    _UpdateSecretRequest(
      secretId: json['secretId'] as String,
      title: json['title'] as String?,
      note: json['note'] as String?,
    );

Map<String, dynamic> _$UpdateSecretRequestToJson(
  _UpdateSecretRequest instance,
) => <String, dynamic>{
  'secretId': instance.secretId,
  'title': ?instance.title,
  'note': ?instance.note,
};

_SetSecretAlwaysAllowedRequest _$SetSecretAlwaysAllowedRequestFromJson(
  Map json,
) => _SetSecretAlwaysAllowedRequest(
  secretId: json['secretId'] as String,
  alwaysAllowed: json['alwaysAllowed'] as bool,
);

Map<String, dynamic> _$SetSecretAlwaysAllowedRequestToJson(
  _SetSecretAlwaysAllowedRequest instance,
) => <String, dynamic>{
  'secretId': instance.secretId,
  'alwaysAllowed': instance.alwaysAllowed,
};
