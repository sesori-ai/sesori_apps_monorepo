// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'generate_voice_summary_response.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_GenerateVoiceSummaryResponse _$GenerateVoiceSummaryResponseFromJson(
  Map json,
) => _GenerateVoiceSummaryResponse(
  summary: json['summary'] as String,
  generationMs: (json['generationMs'] as num).toInt(),
);

Map<String, dynamic> _$GenerateVoiceSummaryResponseToJson(
  _GenerateVoiceSummaryResponse instance,
) => <String, dynamic>{
  'summary': instance.summary,
  'generationMs': instance.generationMs,
};
