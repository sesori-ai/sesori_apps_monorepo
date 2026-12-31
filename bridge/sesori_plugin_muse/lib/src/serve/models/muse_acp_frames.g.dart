// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'muse_acp_frames.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_MuseAcpRpcError _$MuseAcpRpcErrorFromJson(Map json) => _MuseAcpRpcError(
  code: (json['code'] as num).toInt(),
  message: json['message'] as String,
);

Map<String, dynamic> _$MuseAcpRpcErrorToJson(_MuseAcpRpcError instance) =>
    <String, dynamic>{'code': instance.code, 'message': instance.message};

MuseAcpInboundRequest _$MuseAcpInboundRequestFromJson(Map json) =>
    MuseAcpInboundRequest(
      id: json['id'] as Object,
      method: json['method'] as String,
      params: (json['params'] as Map?)?.map((k, e) => MapEntry(k as String, e)),
      $type: json['runtimeType'] as String?,
    );

MuseAcpInboundNotification _$MuseAcpInboundNotificationFromJson(Map json) =>
    MuseAcpInboundNotification(
      method: json['method'] as String,
      params: (json['params'] as Map?)?.map((k, e) => MapEntry(k as String, e)),
      $type: json['runtimeType'] as String?,
    );

MuseAcpInboundError _$MuseAcpInboundErrorFromJson(Map json) =>
    MuseAcpInboundError(
      id: (json['id'] as num).toInt(),
      error: MuseAcpRpcError.fromJson(
        Map<String, dynamic>.from(json['error'] as Map),
      ),
      $type: json['runtimeType'] as String?,
    );

MuseAcpInboundResult _$MuseAcpInboundResultFromJson(Map json) =>
    MuseAcpInboundResult(
      id: (json['id'] as num).toInt(),
      result: json['result'],
      $type: json['runtimeType'] as String?,
    );

_MuseAcpClientInfo _$MuseAcpClientInfoFromJson(Map json) =>
    _MuseAcpClientInfo(version: json['version'] as String?);

_MuseAcpInitializeParams _$MuseAcpInitializeParamsFromJson(Map json) =>
    _MuseAcpInitializeParams(
      clientInfo: json['clientInfo'] == null
          ? null
          : MuseAcpClientInfo.fromJson(
              Map<String, dynamic>.from(json['clientInfo'] as Map),
            ),
    );

_MuseAcpHttpHeader _$MuseAcpHttpHeaderFromJson(Map json) => _MuseAcpHttpHeader(
  name: json['name'] as String,
  value: json['value'] as String,
);

_MuseAcpMcpServer _$MuseAcpMcpServerFromJson(Map json) => _MuseAcpMcpServer(
  name: json['name'] as String,
  url: json['url'] as String,
  headers:
      (json['headers'] as List<dynamic>?)
          ?.map(
            (e) =>
                MuseAcpHttpHeader.fromJson(Map<String, dynamic>.from(e as Map)),
          )
          .toList() ??
      const <MuseAcpHttpHeader>[],
);

_MuseAcpSessionParams _$MuseAcpSessionParamsFromJson(Map json) =>
    _MuseAcpSessionParams(
      sessionId: json['sessionId'] as String?,
      cwd: json['cwd'] as String,
      mcpServers:
          (json['mcpServers'] as List<dynamic>?)
              ?.map(
                (e) => MuseAcpMcpServer.fromJson(
                  Map<String, dynamic>.from(e as Map),
                ),
              )
              .toList() ??
          const <MuseAcpMcpServer>[],
    );

_MuseAcpListParams _$MuseAcpListParamsFromJson(Map json) => _MuseAcpListParams(
  cwd: json['cwd'] as String?,
  cursor: json['cursor'] as String?,
);

MuseAcpTextPromptBlock _$MuseAcpTextPromptBlockFromJson(Map json) =>
    MuseAcpTextPromptBlock(
      text: json['text'] as String,
      $type: json['type'] as String?,
    );

MuseAcpImagePromptBlock _$MuseAcpImagePromptBlockFromJson(Map json) =>
    MuseAcpImagePromptBlock(
      data: json['data'] as String,
      mimeType: json['mimeType'] as String,
      $type: json['type'] as String?,
    );

MuseAcpResourceLinkPromptBlock _$MuseAcpResourceLinkPromptBlockFromJson(
  Map json,
) => MuseAcpResourceLinkPromptBlock(
  uri: json['uri'] as String,
  name: json['name'] as String?,
  $type: json['type'] as String?,
);

MuseAcpUnknownPromptBlock _$MuseAcpUnknownPromptBlockFromJson(Map json) =>
    MuseAcpUnknownPromptBlock($type: json['type'] as String?);

_MuseAcpPromptParams _$MuseAcpPromptParamsFromJson(Map json) =>
    _MuseAcpPromptParams(
      sessionId: json['sessionId'] as String,
      prompt: (json['prompt'] as List<dynamic>)
          .map(
            (e) => MuseAcpPromptBlock.fromJson(
              Map<String, dynamic>.from(e as Map),
            ),
          )
          .toList(),
    );

_MuseAcpSessionRef _$MuseAcpSessionRefFromJson(Map json) =>
    _MuseAcpSessionRef(sessionId: json['sessionId'] as String);

_MuseAcpSetConfigOptionParams _$MuseAcpSetConfigOptionParamsFromJson(
  Map json,
) => _MuseAcpSetConfigOptionParams(
  sessionId: json['sessionId'] as String,
  configId: json['configId'] as String,
  value: json['value'] as String,
);

_MuseAcpPermissionOutcome _$MuseAcpPermissionOutcomeFromJson(Map json) =>
    _MuseAcpPermissionOutcome(
      outcome: $enumDecode(
        _$MuseAcpPermissionOutcomeKindEnumMap,
        json['outcome'],
        unknownValue: MuseAcpPermissionOutcomeKind.unknown,
      ),
      optionId: json['optionId'] as String?,
    );

const _$MuseAcpPermissionOutcomeKindEnumMap = {
  MuseAcpPermissionOutcomeKind.selected: 'selected',
  MuseAcpPermissionOutcomeKind.cancelled: 'cancelled',
  MuseAcpPermissionOutcomeKind.unknown: 'unknown',
};

_MuseAcpPermissionResult _$MuseAcpPermissionResultFromJson(Map json) =>
    _MuseAcpPermissionResult(
      outcome: MuseAcpPermissionOutcome.fromJson(
        Map<String, dynamic>.from(json['outcome'] as Map),
      ),
    );

Map<String, dynamic> _$MuseAcpPromptCapabilitiesToJson(
  _MuseAcpPromptCapabilities instance,
) => <String, dynamic>{
  'image': instance.image,
  'embeddedContext': instance.embeddedContext,
};

Map<String, dynamic> _$MuseAcpSessionCapabilitiesToJson(
  _MuseAcpSessionCapabilities instance,
) => <String, dynamic>{'list': instance.list};

Map<String, dynamic> _$MuseAcpAgentCapabilitiesToJson(
  _MuseAcpAgentCapabilities instance,
) => <String, dynamic>{
  'loadSession': instance.loadSession,
  'promptCapabilities': instance.promptCapabilities.toJson(),
  'sessionCapabilities': instance.sessionCapabilities.toJson(),
};

Map<String, dynamic> _$MuseAcpInitializeResultToJson(
  _MuseAcpInitializeResult instance,
) => <String, dynamic>{
  'protocolVersion': instance.protocolVersion,
  'agentCapabilities': instance.agentCapabilities.toJson(),
};

Map<String, dynamic> _$MuseAcpConfigValueToJson(_MuseAcpConfigValue instance) =>
    <String, dynamic>{'value': instance.value, 'name': instance.name};

Map<String, dynamic> _$MuseAcpConfigOptionToJson(
  _MuseAcpConfigOption instance,
) => <String, dynamic>{
  'id': instance.id,
  'name': instance.name,
  'category': instance.category,
  'type': _$MuseAcpConfigOptionTypeEnumMap[instance.type]!,
  'currentValue': ?instance.currentValue,
  'options': instance.options.map((e) => e.toJson()).toList(),
};

const _$MuseAcpConfigOptionTypeEnumMap = {
  MuseAcpConfigOptionType.select: 'select',
};

Map<String, dynamic> _$MuseAcpSessionResultToJson(
  _MuseAcpSessionResult instance,
) => <String, dynamic>{
  'sessionId': ?instance.sessionId,
  'configOptions': instance.configOptions.map((e) => e.toJson()).toList(),
};

Map<String, dynamic> _$MuseAcpPromptResultToJson(
  _MuseAcpPromptResult instance,
) => <String, dynamic>{
  'stopReason': _$MuseAcpStopReasonEnumMap[instance.stopReason]!,
};

const _$MuseAcpStopReasonEnumMap = {
  MuseAcpStopReason.endTurn: 'end_turn',
  MuseAcpStopReason.cancelled: 'cancelled',
};

Map<String, dynamic> _$MuseAcpTextContentToJson(MuseAcpTextContent instance) =>
    <String, dynamic>{
      'text': instance.text,
      'type': _$MuseAcpContentTypeEnumMap[instance.type]!,
    };

const _$MuseAcpContentTypeEnumMap = {
  MuseAcpContentType.text: 'text',
  MuseAcpContentType.content: 'content',
};

Map<String, dynamic> _$MuseAcpToolTextContentToJson(
  MuseAcpToolTextContent instance,
) => <String, dynamic>{
  'content': instance.content.toJson(),
  'type': _$MuseAcpContentTypeEnumMap[instance.type]!,
};

_MuseAcpToolMeta _$MuseAcpToolMetaFromJson(Map json) =>
    _MuseAcpToolMeta(museTool: json['museTool'] as String?);

Map<String, dynamic> _$MuseAcpToolMetaToJson(_MuseAcpToolMeta instance) =>
    <String, dynamic>{'museTool': ?instance.museTool};

_MuseAcpShellInput _$MuseAcpShellInputFromJson(Map json) =>
    _MuseAcpShellInput(command: json['command'] as String?);

Map<String, dynamic> _$MuseAcpCommandToJson(_MuseAcpCommand instance) =>
    <String, dynamic>{
      'name': instance.name,
      'description': instance.description,
    };

Map<String, dynamic> _$MuseAcpAgentMessageChunkToJson(
  MuseAcpAgentMessageChunk instance,
) => <String, dynamic>{
  'content': instance.content.toJson(),
  'messageId': instance.messageId,
  'sessionUpdate': instance.$type,
};

Map<String, dynamic> _$MuseAcpAgentThoughtChunkToJson(
  MuseAcpAgentThoughtChunk instance,
) => <String, dynamic>{
  'content': instance.content.toJson(),
  'messageId': instance.messageId,
  'sessionUpdate': instance.$type,
};

Map<String, dynamic> _$MuseAcpUserMessageChunkToJson(
  MuseAcpUserMessageChunk instance,
) => <String, dynamic>{
  'content': instance.content.toJson(),
  'messageId': instance.messageId,
  'sessionUpdate': instance.$type,
};

Map<String, dynamic> _$MuseAcpToolCallToJson(MuseAcpToolCall instance) =>
    <String, dynamic>{
      'toolCallId': instance.toolCallId,
      'title': instance.title,
      'status': _$MuseAcpToolStatusEnumMap[instance.status]!,
      'rawInput': ?instance.rawInput,
      'content': instance.content.map((e) => e.toJson()).toList(),
      '_meta': instance.meta.toJson(),
      'sessionUpdate': instance.$type,
    };

const _$MuseAcpToolStatusEnumMap = {
  MuseAcpToolStatus.pending: 'pending',
  MuseAcpToolStatus.inProgress: 'in_progress',
  MuseAcpToolStatus.completed: 'completed',
  MuseAcpToolStatus.failed: 'failed',
};

Map<String, dynamic> _$MuseAcpToolCallUpdateToJson(
  MuseAcpToolCallUpdate instance,
) => <String, dynamic>{
  'toolCallId': instance.toolCallId,
  'title': ?instance.title,
  'status': _$MuseAcpToolStatusEnumMap[instance.status]!,
  'rawInput': ?instance.rawInput,
  'content': ?instance.content?.map((e) => e.toJson()).toList(),
  '_meta': instance.meta.toJson(),
  'sessionUpdate': instance.$type,
};

Map<String, dynamic> _$MuseAcpSessionInfoUpdateToJson(
  MuseAcpSessionInfoUpdate instance,
) => <String, dynamic>{
  'title': instance.title,
  'sessionUpdate': instance.$type,
};

Map<String, dynamic> _$MuseAcpAvailableCommandsUpdateToJson(
  MuseAcpAvailableCommandsUpdate instance,
) => <String, dynamic>{
  'availableCommands': instance.availableCommands
      .map((e) => e.toJson())
      .toList(),
  'sessionUpdate': instance.$type,
};

Map<String, dynamic> _$MuseAcpSessionNotificationToJson(
  _MuseAcpSessionNotification instance,
) => <String, dynamic>{
  'sessionId': instance.sessionId,
  'update': instance.update.toJson(),
};

Map<String, dynamic> _$MuseAcpPermissionOptionToJson(
  _MuseAcpPermissionOption instance,
) => <String, dynamic>{
  'optionId': instance.optionId,
  'name': instance.name,
  'kind': _$MuseAcpPermissionOptionKindEnumMap[instance.kind]!,
};

const _$MuseAcpPermissionOptionKindEnumMap = {
  MuseAcpPermissionOptionKind.allowOnce: 'allow_once',
  MuseAcpPermissionOptionKind.allowAlways: 'allow_always',
  MuseAcpPermissionOptionKind.rejectOnce: 'reject_once',
};

Map<String, dynamic> _$MuseAcpPermissionToolCallToJson(
  _MuseAcpPermissionToolCall instance,
) => <String, dynamic>{
  'toolCallId': instance.toolCallId,
  'title': instance.title,
  'kind': instance.kind,
};

Map<String, dynamic> _$MuseAcpPermissionRequestToJson(
  _MuseAcpPermissionRequest instance,
) => <String, dynamic>{
  'sessionId': instance.sessionId,
  'toolCall': instance.toolCall.toJson(),
  'options': instance.options.map((e) => e.toJson()).toList(),
};

Map<String, dynamic> _$MuseAcpCancelRequestToJson(
  _MuseAcpCancelRequest instance,
) => <String, dynamic>{'requestId': instance.requestId};
