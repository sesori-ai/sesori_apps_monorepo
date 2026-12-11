// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'sesori_skills.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

SesoriSkillAudienceEveryone _$SesoriSkillAudienceEveryoneFromJson(Map json) =>
    SesoriSkillAudienceEveryone(
      returnToAgentIds: (json['returnToAgentIds'] as List<dynamic>)
          .map((e) => e as String)
          .toList(),
      $type: json['kind'] as String?,
    );

Map<String, dynamic> _$SesoriSkillAudienceEveryoneToJson(
  SesoriSkillAudienceEveryone instance,
) => <String, dynamic>{
  'returnToAgentIds': instance.returnToAgentIds,
  'kind': instance.$type,
};

SesoriSkillAudienceSesori _$SesoriSkillAudienceSesoriFromJson(Map json) =>
    SesoriSkillAudienceSesori($type: json['kind'] as String?);

Map<String, dynamic> _$SesoriSkillAudienceSesoriToJson(
  SesoriSkillAudienceSesori instance,
) => <String, dynamic>{'kind': instance.$type};

SesoriSkillAudienceAgents _$SesoriSkillAudienceAgentsFromJson(Map json) =>
    SesoriSkillAudienceAgents(
      agentIds: (json['agentIds'] as List<dynamic>)
          .map((e) => e as String)
          .toList(),
      $type: json['kind'] as String?,
    );

Map<String, dynamic> _$SesoriSkillAudienceAgentsToJson(
  SesoriSkillAudienceAgents instance,
) => <String, dynamic>{'agentIds': instance.agentIds, 'kind': instance.$type};

SesoriSkillAudienceUnknown _$SesoriSkillAudienceUnknownFromJson(Map json) =>
    SesoriSkillAudienceUnknown($type: json['kind'] as String?);

Map<String, dynamic> _$SesoriSkillAudienceUnknownToJson(
  SesoriSkillAudienceUnknown instance,
) => <String, dynamic>{'kind': instance.$type};

_SesoriSkill _$SesoriSkillFromJson(Map json) => _SesoriSkill(
  id: json['id'] as String,
  name: json['name'] as String,
  description: json['description'] as String,
  audience: SesoriSkillAudience.fromJson(
    Map<String, dynamic>.from(json['audience'] as Map),
  ),
  learnedByAgentId: json['learnedByAgentId'] as String?,
  createdAt: (json['createdAt'] as num).toInt(),
  text: json['text'] as String,
);

Map<String, dynamic> _$SesoriSkillToJson(_SesoriSkill instance) =>
    <String, dynamic>{
      'id': instance.id,
      'name': instance.name,
      'description': instance.description,
      'audience': instance.audience.toJson(),
      'learnedByAgentId': ?instance.learnedByAgentId,
      'createdAt': instance.createdAt,
      'text': instance.text,
    };

_SesoriSkillList _$SesoriSkillListFromJson(Map json) => _SesoriSkillList(
  skills: (json['skills'] as List<dynamic>)
      .map((e) => SesoriSkill.fromJson(Map<String, dynamic>.from(e as Map)))
      .toList(),
);

Map<String, dynamic> _$SesoriSkillListToJson(_SesoriSkillList instance) =>
    <String, dynamic>{
      'skills': instance.skills.map((e) => e.toJson()).toList(),
    };

_SesoriAgentSkills _$SesoriAgentSkillsFromJson(Map json) => _SesoriAgentSkills(
  instructions: json['instructions'] as String?,
  own: (json['own'] as List<dynamic>)
      .map((e) => SesoriSkill.fromJson(Map<String, dynamic>.from(e as Map)))
      .toList(),
  shared: (json['shared'] as List<dynamic>)
      .map((e) => SesoriSkill.fromJson(Map<String, dynamic>.from(e as Map)))
      .toList(),
);

Map<String, dynamic> _$SesoriAgentSkillsToJson(_SesoriAgentSkills instance) =>
    <String, dynamic>{
      'instructions': ?instance.instructions,
      'own': instance.own.map((e) => e.toJson()).toList(),
      'shared': instance.shared.map((e) => e.toJson()).toList(),
    };
