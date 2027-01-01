// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'omnio_protocol.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

OmnioInteractionReady _$OmnioInteractionReadyFromJson(Map json) =>
    OmnioInteractionReady(
      interactionId: json['interaction_id'] as String,
      $type: json['type'] as String?,
    );

OmnioInteractionEnded _$OmnioInteractionEndedFromJson(Map json) =>
    OmnioInteractionEnded(
      reason: $enumDecode(
        _$OmnioEndReasonEnumMap,
        json['reason'],
        unknownValue: OmnioEndReason.unknown,
      ),
      message: json['message'] as String?,
      $type: json['type'] as String?,
    );

const _$OmnioEndReasonEnumMap = {
  OmnioEndReason.maxDuration: 'max_duration',
  OmnioEndReason.clientStop: 'client_stop',
  OmnioEndReason.clientDisconnect: 'client_disconnect',
  OmnioEndReason.clientStalled: 'client_stalled',
  OmnioEndReason.serverError: 'server_error',
  OmnioEndReason.serverShutdown: 'server_shutdown',
  OmnioEndReason.toolSetupFailed: 'tool_setup_failed',
  OmnioEndReason.invalidRequest: 'invalid_request',
  OmnioEndReason.contextLimitExceeded: 'context_limit_exceeded',
  OmnioEndReason.unknown: 'unknown',
};

OmnioError _$OmnioErrorFromJson(Map json) => OmnioError(
  errorType: json['error_type'] as String,
  errorMessage: json['error_message'] as String,
  $type: json['type'] as String?,
);

OmnioMessageRejected _$OmnioMessageRejectedFromJson(Map json) =>
    OmnioMessageRejected(
      reason: json['reason'] as String,
      message: json['message'] as String,
      messageType: json['message_type'] as String?,
      $type: json['type'] as String?,
    );

OmnioUserHearing _$OmnioUserHearingFromJson(Map json) =>
    OmnioUserHearing($type: json['type'] as String?);

OmnioUserInput _$OmnioUserInputFromJson(Map json) => OmnioUserInput(
  text: json['text'] as String,
  typed: json['typed'] as bool,
  $type: json['type'] as String?,
);

OmnioEventRecorded _$OmnioEventRecordedFromJson(Map json) =>
    OmnioEventRecorded($type: json['type'] as String?);

OmnioUserTextRejected _$OmnioUserTextRejectedFromJson(Map json) =>
    OmnioUserTextRejected(
      reason: json['reason'] as String,
      message: json['message'] as String,
      $type: json['type'] as String?,
    );

OmnioEventRejected _$OmnioEventRejectedFromJson(Map json) => OmnioEventRejected(
  reason: json['reason'] as String,
  message: json['message'] as String,
  $type: json['type'] as String?,
);

OmnioStateRejected _$OmnioStateRejectedFromJson(Map json) => OmnioStateRejected(
  reason: json['reason'] as String,
  name: json['name'] as String,
  message: json['message'] as String,
  $type: json['type'] as String?,
);

OmnioAgentOutputStart _$OmnioAgentOutputStartFromJson(Map json) =>
    OmnioAgentOutputStart(
      outputIndex: (json['output_index'] as num).toInt(),
      $type: json['type'] as String?,
    );

OmnioAgentOutputText _$OmnioAgentOutputTextFromJson(Map json) =>
    OmnioAgentOutputText(
      outputIndex: (json['output_index'] as num).toInt(),
      text: json['text'] as String,
      $type: json['type'] as String?,
    );

OmnioAgentOutputAudio _$OmnioAgentOutputAudioFromJson(Map json) =>
    OmnioAgentOutputAudio(
      outputIndex: (json['output_index'] as num).toInt(),
      $type: json['type'] as String?,
    );

OmnioAgentOutputTextEnd _$OmnioAgentOutputTextEndFromJson(Map json) =>
    OmnioAgentOutputTextEnd(
      outputIndex: (json['output_index'] as num).toInt(),
      text: json['text'] as String,
      $type: json['type'] as String?,
    );

OmnioAgentOutputEnd _$OmnioAgentOutputEndFromJson(Map json) =>
    OmnioAgentOutputEnd(
      outputIndex: (json['output_index'] as num).toInt(),
      $type: json['type'] as String?,
    );

OmnioAgentOutputCancel _$OmnioAgentOutputCancelFromJson(Map json) =>
    OmnioAgentOutputCancel(
      outputIndex: (json['output_index'] as num).toInt(),
      cause: $enumDecode(
        _$OmnioOutputCancelCauseEnumMap,
        json['cause'],
        unknownValue: OmnioOutputCancelCause.unknown,
      ),
      $type: json['type'] as String?,
    );

const _$OmnioOutputCancelCauseEnumMap = {
  OmnioOutputCancelCause.user: 'user',
  OmnioOutputCancelCause.agent: 'agent',
  OmnioOutputCancelCause.app: 'app',
  OmnioOutputCancelCause.error: 'error',
  OmnioOutputCancelCause.shutdown: 'shutdown',
  OmnioOutputCancelCause.unknown: 'unknown',
};

OmnioAgentOutputHeard _$OmnioAgentOutputHeardFromJson(Map json) =>
    OmnioAgentOutputHeard(
      outputIndex: (json['output_index'] as num).toInt(),
      text: json['text'] as String,
      $type: json['type'] as String?,
    );

OmnioPlaybackPosition _$OmnioPlaybackPositionFromJson(Map json) =>
    OmnioPlaybackPosition(
      outputIndex: (json['output_index'] as num).toInt(),
      playedS: (json['played_s'] as num).toDouble(),
      done: json['done'] as bool,
      $type: json['type'] as String?,
    );

OmnioToolStart _$OmnioToolStartFromJson(Map json) => OmnioToolStart(
  callId: json['call_id'] as String,
  name: json['name'] as String,
  $type: json['type'] as String?,
);

OmnioToolCall _$OmnioToolCallFromJson(Map json) => OmnioToolCall(
  callId: json['call_id'] as String,
  name: json['name'] as String,
  arguments: json['arguments'] as String,
  $type: json['type'] as String?,
);

OmnioToolPending _$OmnioToolPendingFromJson(Map json) => OmnioToolPending(
  callId: json['call_id'] as String,
  $type: json['type'] as String?,
);

OmnioToolCancel _$OmnioToolCancelFromJson(Map json) => OmnioToolCancel(
  callId: json['call_id'] as String,
  $type: json['type'] as String?,
);

OmnioToolOutcome _$OmnioToolOutcomeFromJson(Map json) => OmnioToolOutcome(
  callId: json['call_id'] as String,
  status: json['status'] as String,
  $type: json['type'] as String?,
);

OmnioIceRestart _$OmnioIceRestartFromJson(Map json) => OmnioIceRestart(
  reason: json['reason'] as String,
  $type: json['type'] as String?,
);

OmnioUnknownMessage _$OmnioUnknownMessageFromJson(Map json) =>
    OmnioUnknownMessage($type: json['type'] as String?);

Map<String, dynamic> _$OmnioClientToolResultToJson(
  OmnioClientToolResult instance,
) => <String, dynamic>{
  'call_id': instance.callId,
  'result': instance.result,
  'type': instance.$type,
};

Map<String, dynamic> _$OmnioClientToolErrorToJson(
  OmnioClientToolError instance,
) => <String, dynamic>{
  'call_id': instance.callId,
  'error': instance.error,
  'type': instance.$type,
};

Map<String, dynamic> _$OmnioClientStopToJson(OmnioClientStop instance) =>
    <String, dynamic>{'type': instance.$type};

Map<String, dynamic> _$OmnioClientStateToJson(OmnioClientState instance) =>
    <String, dynamic>{
      'name': instance.name,
      'content': instance.content,
      'type': instance.$type,
    };

Map<String, dynamic> _$OmnioClientEventToJson(OmnioClientEvent instance) =>
    <String, dynamic>{
      'source': _$OmnioEventSourceEnumMap[instance.source]!,
      'content': instance.content,
      'type': instance.$type,
    };

const _$OmnioEventSourceEnumMap = {
  OmnioEventSource.system: 'system',
  OmnioEventSource.user: 'user',
};

_OmnioAskOrchestratorArguments _$OmnioAskOrchestratorArgumentsFromJson(
  Map json,
) => _OmnioAskOrchestratorArguments(message: json['message'] as String);
