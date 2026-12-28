import "dart:convert";

import "package:sesori_shared/sesori_shared.dart"
    show
        SesoriSkill,
        SesoriSkillAudienceAgents,
        SesoriSkillAudienceEveryone,
        SesoriSkillAudienceSesori,
        SesoriSkillAudienceUnknown,
        SesoriToolDetail;
import "package:sesori_tool_interface/sesori_tool_interface.dart";

import "../../../../repositories/learning_repository.dart";
import "../../../../repositories/mappers/plugin_to_shared_mapping.dart";
import "../../../../repositories/models/sesori_tool_group_ids.dart";
import "../../../../services/learning_service.dart";
import "../../models/learning_tool_arguments.dart";
import "learning_tool.dart";

/// What Sesori's orchestrators and agents learn: their own instructions and
/// the skills of their profile.
class LearningToolGroup({required final LearningService _learning}) implements SesoriToolGroup {
  static const SesoriToolArgumentParser _arguments = SesoriToolArgumentParser(nestedPlaces: {}, kindFields: {});

  @override
  SesoriToolGroupId get id => SesoriToolGroupIds.learning;

  @override
  String get title => "Learning";

  @override
  String get summary => "Sesori and its agents keep what they learn as instructions and skills.";

  @override
  String get instructions =>
      "Your brief (get_brief) lists the skills you load. Read one with read_skill before work it helps with. When "
      "you learn something that will help again, save it with save_skill rather than relying on your memory, which "
      "compaction drops. Skills hold only lasting how-to and facts: status and open items go in your work list "
      "(the work tools), where they stay current and never hit the skill size limit.";

  @override
  List<SesoriToolDefinition> get tools => [for (final tool in LearningTool.values) tool.definition];

  /// None: the tool descriptions say enough.
  @override
  SesoriToolGuide? get guide => null;

  @override
  Future<void> start() async {}

  @override
  Future<void> dispose() async {}

  @override
  Future<SesoriToolResult> call({
    required String tool,
    required SesoriToolCaller caller,
    required Map<String, Object?> arguments,
  }) async {
    try {
      return SesoriToolSuccess(
        text: await _call(tool: tool, caller: caller, arguments: arguments),
      );
    } on LearningRefusedException catch (error) {
      return SesoriToolFailure(text: _refusal(reason: error.reason));
    }
  }

  Future<String> _call({
    required String tool,
    required SesoriToolCaller caller,
    required Map<String, Object?> arguments,
  }) async {
    switch (LearningTool.values.firstWhere((candidate) => candidate.wireName == tool)) {
      case LearningTool.updateInstructions:
        final args = _arguments.parse(json: arguments, fromJson: UpdateInstructionsArguments.fromJson);
        await _learning.updateInstructions(
          caller: caller,
          text: requiredToolText(value: args.text, field: "text"),
        );
        return "Saved your instructions. get_brief returns them from now on.";
      case LearningTool.readSkill:
        final args = _arguments.parse(json: arguments, fromJson: SkillIdArguments.fromJson);
        final skill = await _learning.readSkill(caller: caller, skillId: args.skillId);
        return "# ${skill.name}\n\n${skill.description}\n\n${skill.text}";
      case LearningTool.saveSkill:
        final args = _arguments.parse(json: arguments, fromJson: SaveSkillArguments.fromJson);
        final saved = await _learning.saveSkill(
          caller: caller,
          skillId: optionalToolText(value: args.skillId),
          name: requiredToolText(value: args.name, field: "name"),
          description: requiredToolText(value: args.description, field: "description"),
          text: requiredToolText(value: args.text, field: "text"),
        );
        final skill = saved.skill;
        final size = "It uses ${utf8.encode(skill.text).length} of ${LearningRepository.maxSkillBytes} bytes.";
        return saved.created
            ? "Saved the new skill “${skill.name}” (id: ${skill.id}), ${_audience(skill: skill)}. $size"
            : "Saved your changes to “${skill.name}” (id: ${skill.id}). $size";
      case LearningTool.attachSkill:
        final args = _arguments.parse(json: arguments, fromJson: AttachSkillArguments.fromJson);
        if (args.agentIds.isEmpty) throw const InvalidToolArguments(reason: "agent_ids needs at least one agent id.");
        final skill = await _learning.attachSkill(caller: caller, skillId: args.skillId, agentIds: args.agentIds);
        return switch (skill.audience) {
          SesoriSkillAudienceAgents(:final agentIds) => "“${skill.name}” is now attached to ${agentIds.length} agents.",
          SesoriSkillAudienceEveryone() ||
          SesoriSkillAudienceSesori() ||
          SesoriSkillAudienceUnknown() => "Attached “${skill.name}”.",
        };
      case LearningTool.shareSkill:
        final args = _arguments.parse(json: arguments, fromJson: SkillIdArguments.fromJson);
        final skill = await _learning.shareSkill(caller: caller, skillId: args.skillId);
        return SesoriToolDetail.shareSkill(skillId: skill.id, name: skill.name).leading(
          text: "Shared “${skill.name}” with everyone in your profile. The user can undo it.",
        );
    }
  }

  String _audience({required SesoriSkill skill}) => switch (skill.audience) {
    SesoriSkillAudienceEveryone() => "which everyone in your profile loads",
    SesoriSkillAudienceSesori() => "which only you load",
    SesoriSkillAudienceAgents() => "which only you load. Sesori and the user are told",
    SesoriSkillAudienceUnknown() => "which only you load",
  };

  String _refusal({required LearningRefusal reason}) {
    return switch (reason) {
      LearningRefusal.notSesori => "Only Sesori and its agents use these tools.",
      LearningRefusal.orchestratorOnly => "Only Sesori, the orchestrator, can do this.",
      LearningRefusal.blankInstructions => "text is empty.",
      LearningRefusal.instructionsTooLong =>
        "text is longer than ${LearningRepository.maxInstructionsBytes} bytes. Move what is not about who you are "
            "and how you work into skills.",
      LearningRefusal.unknownSkill => "You load no skill of that id. Your brief (get_brief) lists your skills.",
      LearningRefusal.agentSkill =>
        "That skill is an agent's, and Sesori sees only its name. Ask an agent that has it with message_agent.",
      LearningRefusal.notYours => "You may not change that skill. Save a new one of your own instead.",
      LearningRefusal.blankName => "name is empty.",
      LearningRefusal.nameTooLong => "name is longer than ${LearningService.maxNameLength} characters.",
      LearningRefusal.blankDescription => "description is empty.",
      LearningRefusal.descriptionTooLong =>
        "description is longer than ${LearningService.maxDescriptionLength} characters.",
      LearningRefusal.blankText => "text is empty.",
      LearningRefusal.textTooLong =>
        "text is longer than ${LearningRepository.maxSkillBytes} bytes, so nothing was saved. Merge rules or split it "
            "into smaller skills.",
      LearningRefusal.noticeMarker => "name and description cannot hold Sesori's notice markers.",
      LearningRefusal.unknownAgent => "Your profile has no agent of that id. Find ids with list_agents.",
      LearningRefusal.notAttachable => "Only an agent's own skill can be attached to more agents.",
      LearningRefusal.alreadyShared => "Everyone in your profile already loads that skill.",
    };
  }
}
