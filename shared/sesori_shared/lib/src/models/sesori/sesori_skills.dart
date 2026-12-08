import "package:freezed_annotation/freezed_annotation.dart";

part "sesori_skills.freezed.dart";
part "sesori_skills.g.dart";

/// Who in a Sesori profile loads a skill.
enum SesoriSkillScope() {
  /// The orchestrator and every agent of the profile.
  @JsonValue("everyone")
  everyone,

  /// Only the profile's orchestrator.
  @JsonValue("sesori")
  sesori,

  /// Only the agents the skill is attached to.
  @JsonValue("agent")
  agent,
}

/// One skill of a Sesori profile: something its orchestrator or an agent
/// learned, kept as a `SKILL.md` file.
@Freezed(fromJson: true, toJson: true)
sealed class SesoriSkill with _$SesoriSkill {
  const factory({
    /// Unique in its profile.
    required String id,
    required String name,

    /// One line on when the skill helps.
    required String description,
    required SesoriSkillScope scope,

    /// The agents it is attached to. An [SesoriSkillScope.agent] skill has at
    /// least one; a shared skill keeps them, so unsharing gives it back.
    required List<String> agentIds,

    /// The agent that wrote it; null when the orchestrator did.
    required String? learnedByAgentId,

    /// UTC milliseconds.
    required int createdAt,

    /// The skill itself, in Markdown.
    required String text,
  }) = _SesoriSkill;

  factory fromJson(Map<String, dynamic> json) => _$SesoriSkillFromJson(json);
}

/// `GET /skills?profile=`: every skill of one Sesori profile.
@Freezed(fromJson: true, toJson: true)
sealed class SesoriSkillList with _$SesoriSkillList {
  const factory({
    /// Oldest first.
    required List<SesoriSkill> skills,
  }) = _SesoriSkillList;

  factory fromJson(Map<String, dynamic> json) => _$SesoriSkillListFromJson(json);
}

/// `GET /agents/:id/skills`: what one agent or orchestrator knows.
@Freezed(fromJson: true, toJson: true)
sealed class SesoriAgentSkills with _$SesoriAgentSkills {
  const factory({
    /// Its instructions; null while it has none.
    required String? instructions,

    /// Its own skills, oldest first: an agent's attached skills, or the
    /// orchestrator's Sesori-only skills.
    required List<SesoriSkill> own,

    /// The skills everyone in the profile loads, oldest first.
    required List<SesoriSkill> shared,
  }) = _SesoriAgentSkills;

  factory fromJson(Map<String, dynamic> json) => _$SesoriAgentSkillsFromJson(json);
}
