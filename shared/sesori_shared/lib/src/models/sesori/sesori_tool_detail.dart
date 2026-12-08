import "package:freezed_annotation/freezed_annotation.dart";

part "sesori_tool_detail.freezed.dart";

part "sesori_tool_detail.g.dart";

/// What a call to one of Sesori's own tools did, so apps can show the call as
/// that rather than as a tool. Each kind carries everything it needs to
/// display.
///
/// Only ever add optional or defaulted fields to an existing kind; never
/// remove, rename or retype one.
@Freezed(unionKey: "kind", fallbackUnion: "unknown", fromJson: true, toJson: true)
sealed class SesoriToolDetail with _$SesoriToolDetail {
  /// Sesori's orchestrator sent its agent [agentName] ([agentId]) a message
  /// that starts with [preview].
  const factory messageAgent({required String agentId, required String agentName, required String preview}) =
      SesoriToolDetailMessageAgent;

  /// Sesori's orchestrator shared the skill [name] ([skillId]) with everyone
  /// in its profile, which the user can undo.
  const factory shareSkill({required String skillId, required String name}) = SesoriToolDetailShareSkill;

  /// A kind this build does not know, shown as the tool call it was.
  const factory unknown() = SesoriToolDetailUnknown;

  factory fromJson(Map<String, dynamic> json) => _$SesoriToolDetailFromJson(json);
}
