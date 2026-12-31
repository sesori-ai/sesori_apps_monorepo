// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'sesori_declined_form.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_SesoriDeclinedForm _$SesoriDeclinedFormFromJson(Map json) =>
    _SesoriDeclinedForm(
      serverName: json['serverName'] as String?,
      reason: $enumDecode(
        _$SesoriFormDeclineReasonEnumMap,
        json['reason'],
        unknownValue: SesoriFormDeclineReason.unknown,
      ),
    );

Map<String, dynamic> _$SesoriDeclinedFormToJson(_SesoriDeclinedForm instance) =>
    <String, dynamic>{
      'serverName': ?instance.serverName,
      'reason': _$SesoriFormDeclineReasonEnumMap[instance.reason]!,
    };

const _$SesoriFormDeclineReasonEnumMap = {
  SesoriFormDeclineReason.secret: 'secret',
  SesoriFormDeclineReason.unsupported: 'unsupported',
  SesoriFormDeclineReason.unknown: 'unknown',
};
