import "package:freezed_annotation/freezed_annotation.dart";

part "omnio_interaction_request.freezed.dart";
part "omnio_interaction_request.g.dart";

/// Body of `POST /voice/omnio/interactions`. The auth server owns the rest of
/// the Omnio configuration; the phone sends only the recent chat.
@Freezed(fromJson: true, toJson: true)
sealed class OmnioInteractionRequest with _$OmnioInteractionRequest {
  const factory({
    /// The last few chat messages, oldest first, ending on an Orchestrator
    /// message. Empty when they could not be read.
    required List<OmnioPrimerMessage> primer,
  }) = _OmnioInteractionRequest;

  factory fromJson(Map<String, dynamic> json) => _$OmnioInteractionRequestFromJson(json);
}

/// One chat message of the primer, as plain text.
@Freezed(fromJson: true, toJson: true)
sealed class OmnioPrimerMessage with _$OmnioPrimerMessage {
  const factory({
    required OmnioPrimerRole role,
    required String text,
  }) = _OmnioPrimerMessage;

  factory fromJson(Map<String, dynamic> json) => _$OmnioPrimerMessageFromJson(json);
}

enum OmnioPrimerRole() {
  /// The user's own chat message.
  @JsonValue("user")
  user,

  /// The Orchestrator's reply.
  @JsonValue("assistant")
  assistant,
}
