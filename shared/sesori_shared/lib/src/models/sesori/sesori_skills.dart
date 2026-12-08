import "package:freezed_annotation/freezed_annotation.dart";

part "sesori_skills.freezed.dart";
part "sesori_skills.g.dart";

/// Who in a Sesori profile loads a skill.
@Freezed(unionKey: "kind", fallbackUnion: "unknown", fromJson: true, toJson: true, copyWith: false)
sealed class SesoriSkillAudience with _$SesoriSkillAudience {
  /// The orchestrator and every agent of the profile. Unsharing gives the
  /// skill back to [returnToAgentIds], or to the orchestrator when empty.
  const factory everyone({required List<String> returnToAgentIds}) = SesoriSkillAudienceEveryone;

  /// Only the profile's orchestrator.
  const factory sesori() = SesoriSkillAudienceSesori;

  /// Only the agents [agentIds], at least one.
  const factory agents({required List<String> agentIds}) = SesoriSkillAudienceAgents;

  /// An audience from a newer bridge. Such a skill is shown read-only.
  const factory unknown() = SesoriSkillAudienceUnknown;

  factory fromJson(Map<String, dynamic> json) => _$SesoriSkillAudienceFromJson(json);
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
    required SesoriSkillAudience audience,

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
