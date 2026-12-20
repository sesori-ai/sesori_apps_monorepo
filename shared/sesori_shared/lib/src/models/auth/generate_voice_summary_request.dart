import "package:freezed_annotation/freezed_annotation.dart";

part "generate_voice_summary_request.freezed.dart";
part "generate_voice_summary_request.g.dart";

/// Asks the auth server (`POST /sessions/voice-summary`) to summarize a
/// conversation for a voice session.
@Freezed(fromJson: true, toJson: true)
sealed class GenerateVoiceSummaryRequest with _$GenerateVoiceSummaryRequest {
  const factory({
    /// The conversation as Markdown, newest part kept when it is clipped.
    required String transcript,
  }) = _GenerateVoiceSummaryRequest;

  factory fromJson(Map<String, dynamic> json) => _$GenerateVoiceSummaryRequestFromJson(json);
}
