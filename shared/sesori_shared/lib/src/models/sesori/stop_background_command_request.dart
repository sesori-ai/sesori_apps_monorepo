import "package:freezed_annotation/freezed_annotation.dart";

part "stop_background_command_request.freezed.dart";
part "stop_background_command_request.g.dart";

/// Request body for `POST /session/background-command/stop`, which stops one
/// background command of a root session and leaves its turn and other
/// background work alone.
@Freezed(fromJson: true, toJson: true)
sealed class StopBackgroundCommandRequest with _$StopBackgroundCommandRequest {
  const factory({
    /// The root session the command belongs to.
    required String sessionId,

    /// An [ActiveSessionBackgroundCommand.id].
    required String commandId,
  }) = _StopBackgroundCommandRequest;

  factory fromJson(Map<String, dynamic> json) => _$StopBackgroundCommandRequestFromJson(json);
}

/// How `POST /session/background-command/stop` ended.
@Freezed(unionKey: "kind", fallbackUnion: "unknown", copyWith: false, fromJson: true, toJson: true)
sealed class StopBackgroundCommandResponse with _$StopBackgroundCommandResponse {
  /// The command stopped, or had already ended.
  const factory stopped() = StopBackgroundCommandStopped;

  /// The harness kept the command running.
  const factory refused({
    /// Why, as a sentence for the user: the harness plugin's, or the
    /// bridge's when the harness cannot stop a command at all.
    required String reason,
  }) = StopBackgroundCommandRefused;

  const factory unknown() = StopBackgroundCommandUnknown;

  factory fromJson(Map<String, dynamic> json) => _$StopBackgroundCommandResponseFromJson(json);
}
