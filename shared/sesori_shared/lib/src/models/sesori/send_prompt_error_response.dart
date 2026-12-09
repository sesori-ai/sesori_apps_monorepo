import "package:freezed_annotation/freezed_annotation.dart";

part "send_prompt_error_response.freezed.dart";
part "send_prompt_error_response.g.dart";

enum SendPromptErrorCode() {
  /// The send named an agent, model, variant, or command the plugin no longer
  /// offers. The client must refresh its session options, then resend with a
  /// supported selection or surface an unavailable command.
  staleSessionOptions,

  /// The harness refused the prompt for a reason its plugin explained to the
  /// user, such as a conflict with the harness's configuration. The response's
  /// `message` is that explanation, written for the user and safe to show.
  /// Older bridges answer such refusals in plain text instead.
  refused,
  unknown,
}

/// Why the harness refused a prompt, for the refusals a client explains in its
/// own words. Sent beside [SendPromptErrorCode.refused] and its `message`, so
/// clients that predate a reason still show the plugin's sentence.
enum SendPromptRefusalReason() {
  /// Another app on the computer holds the session open for writing (such as
  /// Codex Desktop holding a Codex session). Retrying works once that app lets
  /// go of it.
  sessionOpenElsewhere,
  unknown,
}

@Freezed(fromJson: true, toJson: true)
sealed class SendPromptErrorResponse with _$SendPromptErrorResponse {
  const factory({
    @JsonKey(unknownEnumValue: SendPromptErrorCode.unknown) required SendPromptErrorCode code,
    required String? message,

    /// Set only with [SendPromptErrorCode.refused], when the refusal is one
    /// the client can explain itself. Older bridges never send it.
    @JsonKey(unknownEnumValue: SendPromptRefusalReason.unknown) required SendPromptRefusalReason? refusalReason,
  }) = _SendPromptErrorResponse;

  factory fromJson(Map<String, dynamic> json) => _$SendPromptErrorResponseFromJson(json);
}
