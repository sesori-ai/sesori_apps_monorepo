import "package:freezed_annotation/freezed_annotation.dart";

part "generate_voice_summary_response.freezed.dart";
part "generate_voice_summary_response.g.dart";

/// The auth server's answer to `POST /sessions/voice-summary`.
@Freezed(fromJson: true, toJson: true)
sealed class GenerateVoiceSummaryResponse with _$GenerateVoiceSummaryResponse {
  const factory({
    required String summary,

    /// How long the model took to write [summary], in milliseconds.
    required int generationMs,
  }) = _GenerateVoiceSummaryResponse;

  factory fromJson(Map<String, dynamic> json) => _$GenerateVoiceSummaryResponseFromJson(json);
}
