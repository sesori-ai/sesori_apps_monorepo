// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'sesori_tool_detail.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

SesoriToolDetailMessageAgent _$SesoriToolDetailMessageAgentFromJson(Map json) =>
    SesoriToolDetailMessageAgent(
      agentId: json['agentId'] as String,
      agentName: json['agentName'] as String,
      preview: json['preview'] as String,
      $type: json['kind'] as String?,
    );

Map<String, dynamic> _$SesoriToolDetailMessageAgentToJson(
  SesoriToolDetailMessageAgent instance,
) => <String, dynamic>{
  'agentId': instance.agentId,
  'agentName': instance.agentName,
  'preview': instance.preview,
  'kind': instance.$type,
};

SesoriToolDetailShareSkill _$SesoriToolDetailShareSkillFromJson(Map json) =>
    SesoriToolDetailShareSkill(
      skillId: json['skillId'] as String,
      name: json['name'] as String,
      $type: json['kind'] as String?,
    );

Map<String, dynamic> _$SesoriToolDetailShareSkillToJson(
  SesoriToolDetailShareSkill instance,
) => <String, dynamic>{
  'skillId': instance.skillId,
  'name': instance.name,
  'kind': instance.$type,
};

SesoriToolDetailUnknown _$SesoriToolDetailUnknownFromJson(Map json) =>
    SesoriToolDetailUnknown($type: json['kind'] as String?);

Map<String, dynamic> _$SesoriToolDetailUnknownToJson(
  SesoriToolDetailUnknown instance,
) => <String, dynamic>{'kind': instance.$type};
