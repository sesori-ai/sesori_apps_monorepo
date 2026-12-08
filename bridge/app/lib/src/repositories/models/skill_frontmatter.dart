import "package:freezed_annotation/freezed_annotation.dart";
import "package:sesori_shared/sesori_shared.dart" show SesoriSkillScope;

part "skill_frontmatter.freezed.dart";
part "skill_frontmatter.g.dart";

/// The YAML frontmatter of a skill's `SKILL.md`: everything but its id, which
/// is its folder's name, and its text, which follows the frontmatter.
@Freezed(fromJson: true, toJson: true, copyWith: false, equal: false)
sealed class SkillFrontmatter with _$SkillFrontmatter {
  const factory({
    required String name,
    required String description,
    required SesoriSkillScope scope,

    /// The agents the skill is attached to.
    @Default(<String>[]) List<String> agents,

    /// The agent that wrote it; absent when the orchestrator did.
    required String? learnedBy,

    /// UTC milliseconds.
    required int createdAt,
  }) = _SkillFrontmatter;

  factory fromJson(Map<String, dynamic> json) => _$SkillFrontmatterFromJson(json);
}
