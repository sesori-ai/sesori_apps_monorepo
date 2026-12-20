// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'voice_summary.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_VoiceSummaryRequest _$VoiceSummaryRequestFromJson(Map json) =>
    _VoiceSummaryRequest(sessionId: json['sessionId'] as String);

Map<String, dynamic> _$VoiceSummaryRequestToJson(
  _VoiceSummaryRequest instance,
) => <String, dynamic>{'sessionId': instance.sessionId};

VoiceSummaryReady _$VoiceSummaryReadyFromJson(Map json) => VoiceSummaryReady(
  summary: json['summary'] as String,
  generationMs: (json['generationMs'] as num).toInt(),
  $type: json['type'] as String?,
);

Map<String, dynamic> _$VoiceSummaryReadyToJson(VoiceSummaryReady instance) =>
    <String, dynamic>{
      'summary': instance.summary,
      'generationMs': instance.generationMs,
      'type': instance.$type,
    };

VoiceSummaryUnavailable _$VoiceSummaryUnavailableFromJson(Map json) =>
    VoiceSummaryUnavailable($type: json['type'] as String?);

Map<String, dynamic> _$VoiceSummaryUnavailableToJson(
  VoiceSummaryUnavailable instance,
) => <String, dynamic>{'type': instance.$type};
