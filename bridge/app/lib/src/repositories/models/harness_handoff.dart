import "package:freezed_annotation/freezed_annotation.dart";

part "harness_handoff.freezed.dart";
part "harness_handoff.g.dart";

/// What the new session of a member that moved to another harness gets of
/// its earlier conversation.
@Freezed(unionKey: "kind", fromJson: true, toJson: true, copyWith: false)
sealed class HarnessHandoff with _$HarnessHandoff {
  /// The old session summarised itself, as a side question; its full
  /// transcript is saved at [transcriptPath].
  const factory summarized({required String summary, required String transcriptPath}) = HarnessHandoffSummarized;

  /// The old session gave no summary, as when its harness answers no side
  /// questions or failed. Its transcript is saved at [transcriptPath], or null
  /// when it could not be read or saved.
  const factory failed({required String? transcriptPath}) = HarnessHandoffFailed;

  factory fromJson(Map<String, dynamic> json) => _$HarnessHandoffFromJson(json);
}
