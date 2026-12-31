// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'kept_notice.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_KeptNotice _$KeptNoticeFromJson(Map json) => _KeptNotice(
  afterTurn: json['afterTurn'] as bool,
  summary: json['summary'] as String,
  guidance: json['guidance'] as String,
  detail: json['detail'] == null
      ? null
      : SesoriNotice.fromJson(Map<String, dynamic>.from(json['detail'] as Map)),
  reference: json['reference'] == null
      ? null
      : KeptNoticeReference.fromJson(
          Map<String, dynamic>.from(json['reference'] as Map),
        ),
  secretId: json['secretId'] as String?,
);

Map<String, dynamic> _$KeptNoticeToJson(_KeptNotice instance) =>
    <String, dynamic>{
      'afterTurn': instance.afterTurn,
      'summary': instance.summary,
      'guidance': instance.guidance,
      'detail': ?instance.detail?.toJson(),
      'reference': ?instance.reference?.toJson(),
      'secretId': ?instance.secretId,
    };

KeptNoticePage _$KeptNoticePageFromJson(Map json) => KeptNoticePage(
  requestId: json['requestId'] as String,
  $type: json['kind'] as String?,
);

Map<String, dynamic> _$KeptNoticePageToJson(KeptNoticePage instance) =>
    <String, dynamic>{'requestId': instance.requestId, 'kind': instance.$type};

KeptNoticeSideChatMerge _$KeptNoticeSideChatMergeFromJson(Map json) =>
    KeptNoticeSideChatMerge(
      exchangeCount: (json['exchangeCount'] as num).toInt(),
      $type: json['kind'] as String?,
    );

Map<String, dynamic> _$KeptNoticeSideChatMergeToJson(
  KeptNoticeSideChatMerge instance,
) => <String, dynamic>{
  'exchangeCount': instance.exchangeCount,
  'kind': instance.$type,
};
