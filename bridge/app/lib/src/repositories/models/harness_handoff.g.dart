// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'harness_handoff.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

HarnessHandoffSummarized _$HarnessHandoffSummarizedFromJson(Map json) =>
    HarnessHandoffSummarized(
      summary: json['summary'] as String,
      transcriptPath: json['transcriptPath'] as String,
      $type: json['kind'] as String?,
    );

Map<String, dynamic> _$HarnessHandoffSummarizedToJson(
  HarnessHandoffSummarized instance,
) => <String, dynamic>{
  'summary': instance.summary,
  'transcriptPath': instance.transcriptPath,
  'kind': instance.$type,
};

HarnessHandoffFailed _$HarnessHandoffFailedFromJson(Map json) =>
    HarnessHandoffFailed(
      transcriptPath: json['transcriptPath'] as String?,
      $type: json['kind'] as String?,
    );

Map<String, dynamic> _$HarnessHandoffFailedToJson(
  HarnessHandoffFailed instance,
) => <String, dynamic>{
  'transcriptPath': ?instance.transcriptPath,
  'kind': instance.$type,
};
