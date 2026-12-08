import "package:freezed_annotation/freezed_annotation.dart";

part "skill_frontmatter.freezed.dart";
part "skill_frontmatter.g.dart";

/// Who loads a skill, as its `SKILL.md` spells it.
enum SkillScope() {
  /// The orchestrator and every agent of the profile.
  everyone,

  /// Only the profile's orchestrator.
  sesori,

  /// Only the agents the skill lists.
  agent,
}

/// The YAML frontmatter of a skill's `SKILL.md`: everything but its id, which
/// is its folder's name, and its text, which follows the frontmatter.
@Freezed(fromJson: true, toJson: true, copyWith: false, equal: false)
sealed class SkillFrontmatter with _$SkillFrontmatter {
  const factory({
    required String name,
    required String description,
    required SkillScope scope,

    /// The agents an [SkillScope.agent] skill is attached to, at least one;
    /// for an [SkillScope.everyone] skill, the agents unsharing gives it back
    /// to.
    @Default(<String>[]) List<String> agents,

    /// The agent that wrote it; absent when the orchestrator did.
    required String? learnedBy,

    /// UTC milliseconds.
    required int createdAt,
  }) = _SkillFrontmatter;

  factory fromJson(Map<String, dynamic> json) => _$SkillFrontmatterFromJson(json);
}
