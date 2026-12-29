// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'kept_notice.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_KeptNotice _$KeptNoticeFromJson(Map json) => _KeptNotice(
  afterTurn: json['afterTurn'] as bool,
  summary: json['summary'] as String,
  guidance: json['guidance'] as String,
  detail: json['detail'] == null ? null : SesoriNotice.fromJson(Map<String, dynamic>.from(json['detail'] as Map)),
  pageRequestId: json['pageRequestId'] as String?,
  mergedExchangeCount: (json['mergedExchangeCount'] as num?)?.toInt(),
  secretId: json['secretId'] as String?,
);

Map<String, dynamic> _$KeptNoticeToJson(_KeptNotice instance) => <String, dynamic>{
  'afterTurn': instance.afterTurn,
  'summary': instance.summary,
  'guidance': instance.guidance,
  'detail': ?instance.detail?.toJson(),
  'pageRequestId': ?instance.pageRequestId,
  'mergedExchangeCount': ?instance.mergedExchangeCount,
  'secretId': ?instance.secretId,
};
