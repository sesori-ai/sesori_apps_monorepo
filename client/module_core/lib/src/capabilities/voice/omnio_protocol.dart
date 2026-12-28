import "dart:convert";

import "package:freezed_annotation/freezed_annotation.dart";
import "package:sesori_shared/sesori_shared.dart" show jsonCastMap;

part "omnio_protocol.freezed.dart";
part "omnio_protocol.g.dart";

/// A message Soniox Omnio sends on the WebRTC data channel. Every type the
/// Omnio WebSocket API documents (checked 2026-12-20) has its own variant, so
/// ordinary speech never lands in [OmnioUnknownMessage]; that variant holds
/// only types Soniox added since.
@Freezed(unionKey: "type", fallbackUnion: "unknown", fromJson: true, toJson: false)
sealed class OmnioServerMessage with _$OmnioServerMessage {
  // The interaction.

  @FreezedUnionValue("interaction_ready")
  const factory interactionReady({@JsonKey(name: "interaction_id") required String interactionId}) =
      OmnioInteractionReady;

  @FreezedUnionValue("interaction_ended")
  const factory interactionEnded({
    @JsonKey(unknownEnumValue: OmnioEndReason.unknown) required OmnioEndReason reason,
    required String? message,
  }) = OmnioInteractionEnded;

  @FreezedUnionValue("error")
  const factory error({
    @JsonKey(name: "error_type") required String errorType,
    @JsonKey(name: "error_message") required String errorMessage,
  }) = OmnioError;

  @FreezedUnionValue("message_rejected")
  const factory messageRejected({
    required String reason,
    required String message,
    @JsonKey(name: "message_type") required String? messageType,
  }) = OmnioMessageRejected;

  // The user.

  @FreezedUnionValue("user_hearing")
  const factory userHearing() = OmnioUserHearing;

  @FreezedUnionValue("user_input")
  const factory userInput({required String text, required bool typed}) = OmnioUserInput;

  @FreezedUnionValue("event_recorded")
  const factory eventRecorded() = OmnioEventRecorded;

  @FreezedUnionValue("user_text_rejected")
  const factory userTextRejected({required String reason, required String message}) = OmnioUserTextRejected;

  @FreezedUnionValue("event_rejected")
  const factory eventRejected({required String reason, required String message}) = OmnioEventRejected;

  @FreezedUnionValue("state_rejected")
  const factory stateRejected({
    required String reason,
    required String name,
    required String message,
  }) = OmnioStateRejected;

  // Omnio's speech. Each output is numbered by its index on this connection.

  @FreezedUnionValue("agent_output_start")
  const factory agentOutputStart({@JsonKey(name: "output_index") required int outputIndex}) = OmnioAgentOutputStart;

  @FreezedUnionValue("agent_output_text")
  const factory agentOutputText({@JsonKey(name: "output_index") required int outputIndex, required String text}) =
      OmnioAgentOutputText;

  /// Audio travels on the WebRTC track; over WebRTC this message carries only
  /// word timings, which this client does not ask for.
  @FreezedUnionValue("agent_output_audio")
  const factory agentOutputAudio({@JsonKey(name: "output_index") required int outputIndex}) = OmnioAgentOutputAudio;

  /// The whole text of an output, which replaces its text chunks.
  @FreezedUnionValue("agent_output_text_end")
  const factory agentOutputTextEnd({@JsonKey(name: "output_index") required int outputIndex, required String text}) =
      OmnioAgentOutputTextEnd;

  @FreezedUnionValue("agent_output_end")
  const factory agentOutputEnd({@JsonKey(name: "output_index") required int outputIndex}) = OmnioAgentOutputEnd;

  @FreezedUnionValue("agent_output_cancel")
  const factory agentOutputCancel({
    @JsonKey(name: "output_index") required int outputIndex,
    @JsonKey(unknownEnumValue: OmnioOutputCancelCause.unknown) required OmnioOutputCancelCause cause,
  }) = OmnioAgentOutputCancel;

  /// The part of a cancelled output the user heard, which replaces its text.
  @FreezedUnionValue("agent_output_heard")
  const factory agentOutputHeard({@JsonKey(name: "output_index") required int outputIndex, required String text}) =
      OmnioAgentOutputHeard;

  /// How much of an output the user has heard, by Soniox's estimate.
  @FreezedUnionValue("playback_position")
  const factory playbackPosition({
    @JsonKey(name: "output_index") required int outputIndex,
    @JsonKey(name: "played_s") required double playedS,
    required bool done,
  }) = OmnioPlaybackPosition;

  // Tools.

  @FreezedUnionValue("tool_start")
  const factory toolStart({@JsonKey(name: "call_id") required String callId, required String name}) = OmnioToolStart;

  /// A call to a function tool, which this client must answer.
  @FreezedUnionValue("tool_call")
  const factory toolCall({
    @JsonKey(name: "call_id") required String callId,
    required String name,

    /// The arguments, as JSON text.
    required String arguments,
  }) = OmnioToolCall;

  @FreezedUnionValue("tool_pending")
  const factory toolPending({@JsonKey(name: "call_id") required String callId}) = OmnioToolPending;

  @FreezedUnionValue("tool_cancel")
  const factory toolCancel({@JsonKey(name: "call_id") required String callId}) = OmnioToolCancel;

  /// The outcome Omnio recorded for a call; distinct from the client's own
  /// tool result.
  @FreezedUnionValue("tool_result")
  const factory toolOutcome({@JsonKey(name: "call_id") required String callId, required String status}) =
      OmnioToolOutcome;

  /// Soniox asks for an ICE restart. Phase 1 does not restart ICE: the
  /// interaction ends if the path breaks, and the user starts again.
  @FreezedUnionValue("ice_restart")
  const factory iceRestart({required String reason}) = OmnioIceRestart;

  /// A type this client does not know. Its generated `$type` holds the type
  /// Soniox sent.
  const factory unknown() = OmnioUnknownMessage;

  factory fromJson(Map<String, dynamic> json) => _$OmnioServerMessageFromJson(json);

  /// Parses one data-channel message. Throws [FormatException] when [text] is
  /// not a JSON object, or a known type lacks a field it needs.
  static OmnioServerMessage parse({required String text}) {
    try {
      return OmnioServerMessage.fromJson(jsonCastMap(jsonDecode(text)));
    } on FormatException {
      rethrow;
    } on Object catch (error) {
      throw FormatException("Malformed Omnio message: ${error.toString()}");
    }
  }
}

/// Why an interaction ended (`interaction_ended.reason`).
enum OmnioEndReason() {
  @JsonValue("max_duration")
  maxDuration,
  @JsonValue("client_stop")
  clientStop,
  @JsonValue("client_disconnect")
  clientDisconnect,
  @JsonValue("client_stalled")
  clientStalled,
  @JsonValue("server_error")
  serverError,
  @JsonValue("server_shutdown")
  serverShutdown,
  @JsonValue("tool_setup_failed")
  toolSetupFailed,
  @JsonValue("invalid_request")
  invalidRequest,
  @JsonValue("context_limit_exceeded")
  contextLimitExceeded,
  unknown,
}

/// What stopped one of Omnio's outputs (`agent_output_cancel.cause`).
enum OmnioOutputCancelCause() {
  @JsonValue("user")
  user,
  @JsonValue("agent")
  agent,
  @JsonValue("app")
  app,
  @JsonValue("error")
  error,
  @JsonValue("shutdown")
  shutdown,
  unknown,
}

/// A message this client sends on the data channel.
@Freezed(unionKey: "type", fromJson: false, toJson: true)
sealed class OmnioClientMessage with _$OmnioClientMessage {
  /// Answers a tool call with its result.
  @FreezedUnionValue("tool_result")
  const factory toolResult({@JsonKey(name: "call_id") required String callId, required String result}) =
      OmnioClientToolResult;

  /// Answers a tool call with the reason it failed.
  @FreezedUnionValue("tool_result")
  const factory toolError({@JsonKey(name: "call_id") required String callId, required String error}) =
      OmnioClientToolError;

  /// Ends the interaction.
  @FreezedUnionValue("stop")
  const factory stop() = OmnioClientStop;

  /// Sets the named state entry [name] to [content]. It never makes Omnio
  /// speak; a rejected one comes back as `state_rejected`.
  @FreezedUnionValue("state")
  const factory state({required String name, required String content}) = OmnioClientState;

  /// Tells Omnio about something that happened, from [source].
  @FreezedUnionValue("event")
  const factory event({required OmnioEventSource source, required String content}) = OmnioClientEvent;
}

/// Who an `event` comes from.
enum OmnioEventSource() {
  @JsonValue("system")
  system,
  @JsonValue("user")
  user,
}

/// The function tools the auth server gives Omnio (sesori_auth_server
/// `OmnioToolName`).
enum OmnioToolName() {
  getConversationSummary,
  askOrchestrator,
  unknown;

  static OmnioToolName parse({required String name}) => switch (name) {
    "get_conversation_summary" => OmnioToolName.getConversationSummary,
    "ask_orchestrator" => OmnioToolName.askOrchestrator,
    _ => OmnioToolName.unknown,
  };
}

/// The arguments of an `ask_orchestrator` call.
@Freezed(fromJson: true, toJson: false)
sealed class OmnioAskOrchestratorArguments with _$OmnioAskOrchestratorArguments {
  const factory({required String message}) = _OmnioAskOrchestratorArguments;

  factory fromJson(Map<String, dynamic> json) => _$OmnioAskOrchestratorArgumentsFromJson(json);

  /// Parses a tool call's arguments. Throws [FormatException] when they are
  /// not a JSON object with a `message`.
  static OmnioAskOrchestratorArguments parse({required String text}) {
    try {
      return OmnioAskOrchestratorArguments.fromJson(jsonCastMap(jsonDecode(text)));
    } on Object {
      // The arguments are conversation text: the error stays without them.
      throw const FormatException("Malformed ask_orchestrator arguments");
    }
  }
}
