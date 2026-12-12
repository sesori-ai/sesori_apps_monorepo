import "package:freezed_annotation/freezed_annotation.dart";

part "start_session_process_response.freezed.dart";
part "start_session_process_response.g.dart";

/// Response body for `POST /session/process/start`, which starts an idle
/// session's harness process without running a turn.
@Freezed(unionKey: "type", fallbackUnion: "unknown", copyWith: false, fromJson: true, toJson: true)
sealed class StartSessionProcessResponse with _$StartSessionProcessResponse {
  /// The session is live, so reads that need a live session, such as its MCP
  /// servers, answer. No turn ran.
  const factory started() = StartSessionProcessStarted;

  /// The harness cannot resume the session. [message], when the plugin gave
  /// one, is the reason written for the user and safe to show, such as a
  /// deleted session folder.
  const factory refused({required String? message}) = StartSessionProcessRefused;

  /// A response kind from a newer bridge.
  const factory unknown() = StartSessionProcessUnknown;

  factory fromJson(Map<String, dynamic> json) => _$StartSessionProcessResponseFromJson(json);
}
