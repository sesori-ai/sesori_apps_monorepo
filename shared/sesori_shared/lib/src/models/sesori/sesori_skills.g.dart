// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'sesori_skills.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_SesoriSkill _$SesoriSkillFromJson(Map json) => _SesoriSkill(
  id: json['id'] as String,
  name: json['name'] as String,
  description: json['description'] as String,
  scope: $enumDecode(_$SesoriSkillScopeEnumMap, json['scope']),
  agentIds: (json['agentIds'] as List<dynamic>)
      .map((e) => e as String)
      .toList(),
  learnedByAgentId: json['learnedByAgentId'] as String?,
  createdAt: (json['createdAt'] as num).toInt(),
  text: json['text'] as String,
);

Map<String, dynamic> _$SesoriSkillToJson(_SesoriSkill instance) =>
    <String, dynamic>{
      'id': instance.id,
      'name': instance.name,
      'description': instance.description,
      'scope': _$SesoriSkillScopeEnumMap[instance.scope]!,
      'agentIds': instance.agentIds,
      'learnedByAgentId': ?instance.learnedByAgentId,
      'createdAt': instance.createdAt,
      'text': instance.text,
    };

const _$SesoriSkillScopeEnumMap = {
  SesoriSkillScope.everyone: 'everyone',
  SesoriSkillScope.sesori: 'sesori',
  SesoriSkillScope.agent: 'agent',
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
