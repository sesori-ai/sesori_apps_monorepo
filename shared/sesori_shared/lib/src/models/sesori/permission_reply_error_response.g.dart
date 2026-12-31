// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'permission_reply_error_response.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_PermissionReplyErrorResponse _$PermissionReplyErrorResponseFromJson(
  Map json,
) => _PermissionReplyErrorResponse(
  code: $enumDecode(
    _$PermissionReplyErrorCodeEnumMap,
    json['code'],
    unknownValue: PermissionReplyErrorCode.unknown,
  ),
);

Map<String, dynamic> _$PermissionReplyErrorResponseToJson(
  _PermissionReplyErrorResponse instance,
) => <String, dynamic>{
  'code': _$PermissionReplyErrorCodeEnumMap[instance.code]!,
};

const _$PermissionReplyErrorCodeEnumMap = {
  PermissionReplyErrorCode.unanswered: 'unanswered',
  PermissionReplyErrorCode.refusedOrUnanswered: 'refusedOrUnanswered',
  PermissionReplyErrorCode.alreadyAnswered: 'alreadyAnswered',
  PermissionReplyErrorCode.unknown: 'unknown',
};
