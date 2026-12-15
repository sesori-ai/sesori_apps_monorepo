// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'skill_frontmatter.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_SkillFrontmatter _$SkillFrontmatterFromJson(Map json) => _SkillFrontmatter(
  name: json['name'] as String,
  description: json['description'] as String,
  scope: $enumDecode(_$SkillScopeEnumMap, json['scope']),
  agents:
      (json['agents'] as List<dynamic>?)?.map((e) => e as String).toList() ??
      const <String>[],
  learnedBy: json['learnedBy'] as String?,
  createdAt: (json['createdAt'] as num).toInt(),
);

Map<String, dynamic> _$SkillFrontmatterToJson(_SkillFrontmatter instance) =>
    <String, dynamic>{
      'name': instance.name,
      'description': instance.description,
      'scope': _$SkillScopeEnumMap[instance.scope]!,
      'agents': instance.agents,
      'learnedBy': ?instance.learnedBy,
      'createdAt': instance.createdAt,
    };

const _$SkillScopeEnumMap = {
  SkillScope.everyone: 'everyone',
  SkillScope.sesori: 'sesori',
  SkillScope.agent: 'agent',
};
