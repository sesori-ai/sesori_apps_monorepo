import "package:freezed_annotation/freezed_annotation.dart";

import "command_invocation.dart";
import "message_handoff.dart";
import "sesori_notice.dart";

part "message.freezed.dart";

part "message.g.dart";

/// Identifies who authored a non-user message.
///
/// [unknown] is forward-compatible and must be presented as non-agent output.
@JsonEnum()
enum MessageSender() {
  agent,

  /// Session automation of the harness, such as a background task's report.
  system,

  /// Sesori itself, such as the outcome of a request an agent made. Apps that
  /// predate it decode it as [unknown] and show it as automation.
  sesori,
  unknown,
}

/// Why a [MessageError] ended its turn.
///
/// Unknown values decode as [failure], the meaning every older error row had.
@JsonEnum()
enum MessageErrorKind() {
  /// The turn failed.
  failure,

  /// The user stopped the turn.
  stopped,

  /// The turn ended because the user did not allow a step.
  permissionRefused,
}

// COMPATIBILITY 2026-12-31 (v2.0.2): Older apps decode an unknown kind as a failure, so a refused step travels as
// `stopped` plus `permissionRefused: true`, which they show as the plain stopped line. Send the kind itself once the
// minimum supported app knows it, then remove both functions and [Message.permissionRefused].
// ignore: no_slop_linter/prefer_required_named_parameters, no_slop_linter/prefer_specific_type, json_serializable readValue signature
Object? _readErrorKind(Map<dynamic, dynamic> json, String key) =>
    json["permissionRefused"] == true ? MessageErrorKind.permissionRefused.name : json[key];

String _errorKindToJson(MessageErrorKind kind) => switch (kind) {
  MessageErrorKind.failure => MessageErrorKind.failure.name,
  MessageErrorKind.stopped || MessageErrorKind.permissionRefused => MessageErrorKind.stopped.name,
};

/// Sealed class representing a message in a session.
///
/// Three variants:
/// - [MessageUser]: a message sent by the user
/// - [MessageAssistant]: a non-user message with explicit sender attribution
/// - [MessageError]: an assistant message that failed with an error
///
/// The JSON serialization uses `"role"` as the union key. Each variant
/// serializes with its corresponding role value:
/// - `MessageUser`: `"user"`
/// - `MessageAssistant`: `"assistant"` (including compatibility-safe system messages)
/// - `MessageError`: `"error"`
///
/// The bridge layer is responsible for flattening backend-specific error
/// shapes (e.g., a nested `error.data.message`) into `errorName` and
/// `errorMessage`. Backend-provided text is preserved verbatim; a harness may
/// synthesize a fallback only when its backend supplied no error text.
@Freezed(unionKey: "role", fromJson: true, toJson: true)
sealed class const Message._() with _$Message {
  const factory user({
    required String id,
    required String sessionID,
    required String? agent,
    required MessageTime? time,

    /// The `SendPromptRequest.promptId` this message fulfilled, when known.
    ///
    /// Attached on the live event that consumes a bridge-queued prompt so
    /// clients can swap the queued bubble for this message atomically.
    /// History reads that cannot reconstruct it carry null.
    required String? promptId,

    /// The command, skill or MCP prompt this turn ran, when the bridge knows.
    ///
    /// Null for an ordinary prompt and wherever the bridge cannot name the
    /// invocation; clients then render the message's text as typed. The text
    /// parts keep their own content for clients that predate this field.
    required CommandInvocation? invocation,

    /// Marks a message Sesori wrote to send one session into another; null
    /// for every other message. Clients that predate it ignore the key.
    required MessageHandoff? handoff,
  }) = MessageUser;

  const factory assistant({
    required String id,
    required String sessionID,
    required String? agent,
    required String? modelID,
    required String? providerID,

    /// Whether this envelope was authored by the agent or by session automation.
    // COMPATIBILITY 2026-08-27 (v1.8.2): Older bridges omit sender because assistant envelopes did not
    // distinguish automation. Default to agent until the minimum supported bridge always sends sender, then remove
    // @Default.
    @JsonKey(unknownEnumValue: MessageSender.unknown) @Default(MessageSender.agent) MessageSender sender,
    required MessageTime? time,

    /// What a message Sesori sent is about; null for every other message and
    /// for a Sesori message whose notice carried no detail. A detail this
    /// build cannot read decodes as [SesoriNotice.unknown], which also shows
    /// as only the summary line. Clients that predate it ignore the key.
    required SesoriNotice? notice,
  }) = MessageAssistant;

  const factory error({
    required String id,
    required String sessionID,
    required String? agent,
    required String? modelID,
    required String? providerID,
    required String errorName,

    /// The backend-provided error text, unchanged when the backend supplied it.
    required String errorMessage,

    /// Why the turn ended.
    // COMPATIBILITY 2026-11-15 (v1.14.0): Older bridges omit kind because every error row they sent was a failure.
    // Default to failure until the minimum supported bridge always sends kind, then remove @Default.
    @JsonKey(readValue: _readErrorKind, toJson: _errorKindToJson, unknownEnumValue: MessageErrorKind.failure)
    @Default(MessageErrorKind.failure)
    MessageErrorKind kind,
    required MessageTime? time,
  }) = MessageError;

  factory fromJson(Map<String, dynamic> json) => _$MessageFromJson(json);

  /// The second wire key of [MessageErrorKind.permissionRefused], omitted for
  /// everything else. Read [MessageError.kind] instead.
  @protected
  @JsonKey(includeToJson: true, includeFromJson: false)
  bool? get permissionRefused => switch (this) {
    MessageError(kind: MessageErrorKind.permissionRefused) => true,
    MessageUser() || MessageAssistant() || MessageError() => null,
  };
}

/// Lifecycle timestamps for a [Message], in milliseconds since the Unix
/// epoch (matching [SessionTime] and the backend wire format).
///
/// - [created]: when the message was created (user send time / assistant
///   generation start).
/// - [completed]: when the message finished (assistant streaming ended);
///   `null` for user messages and in-flight assistant messages.
@Freezed(fromJson: true, toJson: true)
sealed class MessageTime with _$MessageTime {
  const factory({
    required int created,
    required int? completed,
  }) = _MessageTime;

  factory fromJson(Map<String, dynamic> json) => _$MessageTimeFromJson(json);
}
