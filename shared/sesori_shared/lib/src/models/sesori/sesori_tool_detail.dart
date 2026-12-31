import "package:freezed_annotation/freezed_annotation.dart";

import "sesori_work_list.dart";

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
  /// that starts with [preview], handing it [workItem] when the message added
  /// one to the agent's work list.
  ///
  /// [messageId] is the bridge's id of the stored message, which the tool's
  /// output carries; null for calls stored before it did. The bridge reads the message's whole [text] by it when it
  /// hands the part to apps; the output never carries [text], as plugins keep
  /// only its start. [text] is null once the bridge no longer keeps the
  /// message.
  const factory messageAgent({
    required String agentId,
    required String agentName,
    required String preview,
    required SesoriWorkItemRef? workItem,

    /// Whether [preview] stops short of the message.
    // COMPATIBILITY 2026-12-13 (v2.0.0): message_agent calls stored before
    // the message sheet omit truncated and messageId; they read as an
    // untruncated preview with no message to look up.
    @Default(false) bool truncated,
    required String? messageId,
    required String? text,
  }) = SesoriToolDetailMessageAgent;

  /// Sesori's orchestrator shared the skill [name] ([skillId]) with everyone
  /// in its profile, which the user can undo.
  const factory shareSkill({required String skillId, required String name}) = SesoriToolDetailShareSkill;

  /// A Sesori session watches pull request number [pr].
  const factory watchPr({required int pr}) = SesoriToolDetailWatchPr;

  /// Sesori filed the question page [title] for the user.
  const factory filedQuestionPage({required String title}) = SesoriToolDetailFiledQuestionPage;

  /// Sesori created the duty [name].
  const factory createdDuty({required String name}) = SesoriToolDetailCreatedDuty;

  /// Sesori or an agent started the one-off task [name] on the harness
  /// [harnessName], in the session [sessionId] of the project [projectId].
  const factory startedOneOffTask({
    required String sessionId,
    required String projectId,
    required String name,
    required String harnessName,
  }) = SesoriToolDetailStartedOneOffTask;

  /// A kind this build does not know, shown as the tool call it was.
  const factory unknown() = SesoriToolDetailUnknown;

  factory fromJson(Map<String, dynamic> json) => _$SesoriToolDetailFromJson(json);
}
