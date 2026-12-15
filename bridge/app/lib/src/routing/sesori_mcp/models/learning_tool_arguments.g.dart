// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'learning_tool_arguments.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_UpdateInstructionsArguments _$UpdateInstructionsArgumentsFromJson(Map json) =>
    $checkedCreate('_UpdateInstructionsArguments', json, ($checkedConvert) {
      $checkKeys(json, allowedKeys: const ['text']);
      final val = _UpdateInstructionsArguments(
        text: $checkedConvert('text', (v) => v as String),
      );
      return val;
    });

_SkillIdArguments _$SkillIdArgumentsFromJson(Map json) =>
    $checkedCreate('_SkillIdArguments', json, ($checkedConvert) {
      $checkKeys(json, allowedKeys: const ['skill_id']);
      final val = _SkillIdArguments(
        skillId: $checkedConvert('skill_id', (v) => v as String),
      );
      return val;
    }, fieldKeyMap: const {'skillId': 'skill_id'});

_SaveSkillArguments _$SaveSkillArgumentsFromJson(Map json) =>
    $checkedCreate('_SaveSkillArguments', json, ($checkedConvert) {
      $checkKeys(
        json,
        allowedKeys: const ['skill_id', 'name', 'description', 'text'],
      );
      final val = _SaveSkillArguments(
        skillId: $checkedConvert('skill_id', (v) => v as String?),
        name: $checkedConvert('name', (v) => v as String),
        description: $checkedConvert('description', (v) => v as String),
        text: $checkedConvert('text', (v) => v as String),
      );
      return val;
    }, fieldKeyMap: const {'skillId': 'skill_id'});

_AttachSkillArguments _$AttachSkillArgumentsFromJson(Map json) =>
    $checkedCreate('_AttachSkillArguments', json, ($checkedConvert) {
      $checkKeys(json, allowedKeys: const ['skill_id', 'agent_ids']);
      final val = _AttachSkillArguments(
        skillId: $checkedConvert('skill_id', (v) => v as String),
        agentIds: $checkedConvert(
          'agent_ids',
          (v) => (v as List<dynamic>).map((e) => e as String).toList(),
        ),
      );
      return val;
    }, fieldKeyMap: const {'skillId': 'skill_id', 'agentIds': 'agent_ids'});
