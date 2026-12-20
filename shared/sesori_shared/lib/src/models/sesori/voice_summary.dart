import "package:freezed_annotation/freezed_annotation.dart";

part "voice_summary.freezed.dart";
part "voice_summary.g.dart";

/// Asks the bridge (`POST /voice/summary`) for a summary of session
/// [sessionId], for a voice session to read.
@Freezed(fromJson: true, toJson: true)
sealed class VoiceSummaryRequest with _$VoiceSummaryRequest {
  const factory({required String sessionId}) = _VoiceSummaryRequest;

  factory fromJson(Map<String, dynamic> json) => _$VoiceSummaryRequestFromJson(json);
}

/// The bridge's answer to `POST /voice/summary`. Both variants are sent with
/// HTTP 200, so a 404 means the bridge has no such route.
@Freezed(unionKey: "type", fromJson: true, toJson: true)
sealed class VoiceSummaryResponse with _$VoiceSummaryResponse {
  /// The summary, and how long the model took to write it, in milliseconds.
  /// A cached summary keeps the time it took when it was written.
  @FreezedUnionValue("ready")
  const factory ready({
    required String summary,
    required int generationMs,
  }) = VoiceSummaryReady;

  /// No summary: the session has no messages, or writing one failed. The
  /// bridge log has the cause.
  @FreezedUnionValue("unavailable")
  const factory unavailable() = VoiceSummaryUnavailable;

  factory fromJson(Map<String, dynamic> json) => _$VoiceSummaryResponseFromJson(json);
}
