// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'muse_serve_protocol.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

Map<String, dynamic> _$MuseClientInfoToJson(_MuseClientInfo instance) =>
    <String, dynamic>{'name': instance.name, 'version': instance.version};

Map<String, dynamic> _$MuseClientCapabilitiesToJson(
  _MuseClientCapabilities instance,
) => <String, dynamic>{
  'experimentalApi': instance.experimentalApi,
  'userInputDialogs': instance.userInputDialogs,
  'requestedCapabilities': instance.requestedCapabilities
      .map((e) => _$MuseCapabilityEnumMap[e]!)
      .toList(),
};

const _$MuseCapabilityEnumMap = {
  MuseCapability.sessionMcp: 'sessionMcp',
  MuseCapability.unknown: 'unknown',
};

Map<String, dynamic> _$MuseInitializeParamsToJson(
  _MuseInitializeParams instance,
) => <String, dynamic>{
  'clientInfo': instance.clientInfo.toJson(),
  'capabilities': instance.capabilities.toJson(),
};

Map<String, dynamic> _$MuseSessionMcpServerToJson(
  _MuseSessionMcpServer instance,
) => <String, dynamic>{
  'transport': _$MuseMcpTransportEnumMap[instance.transport]!,
  'url': instance.url,
  'headers': instance.headers,
};

const _$MuseMcpTransportEnumMap = {
  MuseMcpTransport.streamableHttp: 'streamableHttp',
};

Map<String, dynamic> _$MuseSessionConfigToJson(_MuseSessionConfig instance) =>
    <String, dynamic>{
      'admitSessionMcpServers': instance.admitSessionMcpServers,
      'mcpServers': instance.mcpServers.map((k, e) => MapEntry(k, e.toJson())),
    };

Map<String, dynamic> _$MuseSessionStartParamsToJson(
  _MuseSessionStartParams instance,
) => <String, dynamic>{
  'commandId': instance.commandId,
  'workspaceRoot': instance.workspaceRoot,
  'config': ?instance.config?.toJson(),
};

Map<String, dynamic> _$MuseSessionResumeParamsToJson(
  _MuseSessionResumeParams instance,
) => <String, dynamic>{
  'commandId': instance.commandId,
  'sessionId': instance.sessionId,
  'history': _$MuseHistoryPreferenceEnumMap[instance.history]!,
  'config': ?instance.config?.toJson(),
};

const _$MuseHistoryPreferenceEnumMap = {MuseHistoryPreference.inline: 'inline'};

Map<String, dynamic> _$MuseSessionReadParamsToJson(
  _MuseSessionReadParams instance,
) => <String, dynamic>{
  'sessionId': instance.sessionId,
  'excludeItems': instance.excludeItems,
};

Map<String, dynamic> _$MuseSessionListParamsToJson(
  _MuseSessionListParams instance,
) => <String, dynamic>{
  'workspaceRoot': ?instance.workspaceRoot,
  'cursor': ?instance.cursor,
};

Map<String, dynamic> _$MuseTextInputPartToJson(MuseTextInputPart instance) =>
    <String, dynamic>{'text': instance.text, 'type': instance.$type};

Map<String, dynamic> _$MuseImageInputPartToJson(MuseImageInputPart instance) =>
    <String, dynamic>{
      'base64Data': instance.base64Data,
      'mediaType': instance.mediaType,
      'type': instance.$type,
    };

Map<String, dynamic> _$MuseTurnStartParamsToJson(
  _MuseTurnStartParams instance,
) => <String, dynamic>{
  'commandId': instance.commandId,
  'sessionId': instance.sessionId,
  'input': instance.input.map((e) => e.toJson()).toList(),
};

Map<String, dynamic> _$MuseTurnInterruptParamsToJson(
  _MuseTurnInterruptParams instance,
) => <String, dynamic>{
  'commandId': instance.commandId,
  'sessionId': instance.sessionId,
  'turnId': instance.turnId,
};

Map<String, dynamic> _$MuseSessionCompactParamsToJson(
  _MuseSessionCompactParams instance,
) => <String, dynamic>{
  'commandId': instance.commandId,
  'sessionId': instance.sessionId,
};

Map<String, dynamic> _$MuseModelListParamsToJson(
  _MuseModelListParams instance,
) => <String, dynamic>{'sessionId': ?instance.sessionId};

Map<String, dynamic> _$MuseModelSelectionToJson(_MuseModelSelection instance) =>
    <String, dynamic>{'modelId': instance.modelId};

Map<String, dynamic> _$MuseSessionSetModelParamsToJson(
  _MuseSessionSetModelParams instance,
) => <String, dynamic>{
  'commandId': instance.commandId,
  'sessionId': instance.sessionId,
  'model': instance.model.toJson(),
};

Map<String, dynamic> _$MuseSessionSetReasoningEffortParamsToJson(
  _MuseSessionSetReasoningEffortParams instance,
) => <String, dynamic>{
  'commandId': instance.commandId,
  'sessionId': instance.sessionId,
  'reasoningEffort': _$MuseReasoningEffortEnumMap[instance.reasoningEffort]!,
};

const _$MuseReasoningEffortEnumMap = {
  MuseReasoningEffort.none: 'none',
  MuseReasoningEffort.minimal: 'minimal',
  MuseReasoningEffort.low: 'low',
  MuseReasoningEffort.medium: 'medium',
  MuseReasoningEffort.high: 'high',
  MuseReasoningEffort.xhigh: 'xhigh',
  MuseReasoningEffort.max: 'max',
  MuseReasoningEffort.ultra: 'ultra',
  MuseReasoningEffort.unknown: 'unknown',
};

_MuseApprovalRequirementRef _$MuseApprovalRequirementRefFromJson(Map json) =>
    _MuseApprovalRequirementRef(
      approvalId: json['approvalId'] as String,
      sourceIndex: (json['sourceIndex'] as num).toInt(),
    );

Map<String, dynamic> _$MuseApprovalRequirementRefToJson(
  _MuseApprovalRequirementRef instance,
) => <String, dynamic>{
  'approvalId': instance.approvalId,
  'sourceIndex': instance.sourceIndex,
};

Map<String, dynamic> _$MuseApprovalDecideParamsToJson(
  _MuseApprovalDecideParams instance,
) => <String, dynamic>{
  'commandId': instance.commandId,
  'sessionId': instance.sessionId,
  'approvalId': instance.approvalId,
  'choiceId': instance.choiceId,
  'requirementId': instance.requirementId.toJson(),
};

_MuseInitializeResult _$MuseInitializeResultFromJson(Map json) =>
    _MuseInitializeResult(
      grantedCapabilities:
          (json['grantedCapabilities'] as List<dynamic>?)
              ?.map(
                (e) => $enumDecode(
                  _$MuseCapabilityEnumMap,
                  e,
                  unknownValue: MuseCapability.unknown,
                ),
              )
              .toList() ??
          const <MuseCapability>[],
    );

_MuseSession _$MuseSessionFromJson(Map json) => _MuseSession(
  sessionId: json['sessionId'] as String,
  workspaceRoot: json['workspaceRoot'] as String?,
  modelId: json['modelId'] as String?,
  name: json['name'] as String?,
  updatedAt: json['updatedAt'] as String?,
);

_MuseSessionStartResult _$MuseSessionStartResultFromJson(Map json) =>
    _MuseSessionStartResult(
      session: MuseSession.fromJson(
        Map<String, dynamic>.from(json['session'] as Map),
      ),
      admittedSessionMcpServers:
          (json['admittedSessionMcpServers'] as List<dynamic>?)
              ?.map((e) => e as String)
              .toList() ??
          const <String>[],
    );

_MuseShellResult _$MuseShellResultFromJson(Map json) =>
    _MuseShellResult(output: json['output'] as String);

_MuseToolDisplayLabel _$MuseToolDisplayLabelFromJson(Map json) =>
    _MuseToolDisplayLabel(
      active: json['active'] as String,
      done: json['done'] as String,
      neutral: json['neutral'] as String,
    );

_MuseItem _$MuseItemFromJson(Map json) => _MuseItem(
  itemId: json['itemId'] as String,
  kind: $enumDecode(
    _$MuseItemKindEnumMap,
    json['kind'],
    unknownValue: MuseItemKind.unknown,
  ),
  status: $enumDecode(
    _$MuseItemStatusEnumMap,
    json['status'],
    unknownValue: MuseItemStatus.unknown,
  ),
  turnId: json['turnId'] as String?,
  text: json['text'] as String?,
  summary: (json['summary'] as List<dynamic>?)
      ?.map((e) => e as String)
      .toList(),
  tool: json['tool'] as String?,
  args: json['args'] as String?,
  callId: json['callId'] as String?,
  visibleOutput: json['visibleOutput'] as String?,
  failureReason: json['failureReason'] as String?,
  displayLabel: json['displayLabel'] == null
      ? null
      : MuseToolDisplayLabel.fromJson(
          Map<String, dynamic>.from(json['displayLabel'] as Map),
        ),
  outcome: $enumDecodeNullable(
    _$MuseCompactionOutcomeEnumMap,
    json['outcome'],
    unknownValue: MuseCompactionOutcome.unknown,
  ),
  reason: json['reason'] as String?,
);

const _$MuseItemKindEnumMap = {
  MuseItemKind.userMessage: 'userMessage',
  MuseItemKind.agentMessage: 'agentMessage',
  MuseItemKind.reasoning: 'reasoning',
  MuseItemKind.toolCall: 'toolCall',
  MuseItemKind.compaction: 'compaction',
  MuseItemKind.unknown: 'unknown',
};

const _$MuseItemStatusEnumMap = {
  MuseItemStatus.inProgress: 'inProgress',
  MuseItemStatus.completed: 'completed',
  MuseItemStatus.failed: 'failed',
  MuseItemStatus.cancelled: 'cancelled',
  MuseItemStatus.rejected: 'rejected',
  MuseItemStatus.timedOut: 'timedOut',
  MuseItemStatus.unknown: 'unknown',
};

const _$MuseCompactionOutcomeEnumMap = {
  MuseCompactionOutcome.compacted: 'compacted',
  MuseCompactionOutcome.noop: 'noop',
  MuseCompactionOutcome.failed: 'failed',
  MuseCompactionOutcome.cancelled: 'cancelled',
  MuseCompactionOutcome.unknown: 'unknown',
};

_MuseSessionHistory _$MuseSessionHistoryFromJson(Map json) =>
    _MuseSessionHistory(
      mode: $enumDecode(
        _$MuseHistoryModeEnumMap,
        json['mode'],
        unknownValue: MuseHistoryMode.unknown,
      ),
      items: (json['items'] as List<dynamic>?)
          ?.map((e) => MuseItem.fromJson(Map<String, dynamic>.from(e as Map)))
          .toList(),
    );

const _$MuseHistoryModeEnumMap = {
  MuseHistoryMode.anchoredSnapshot: 'anchoredSnapshot',
  MuseHistoryMode.inline: 'inline',
  MuseHistoryMode.snapshot: 'snapshot',
  MuseHistoryMode.none: 'none',
  MuseHistoryMode.unknown: 'unknown',
};

_MuseSessionResumeResult _$MuseSessionResumeResultFromJson(Map json) =>
    _MuseSessionResumeResult(
      session: MuseSession.fromJson(
        Map<String, dynamic>.from(json['session'] as Map),
      ),
      history: MuseSessionHistory.fromJson(
        Map<String, dynamic>.from(json['history'] as Map),
      ),
      admittedSessionMcpServers:
          (json['admittedSessionMcpServers'] as List<dynamic>?)
              ?.map((e) => e as String)
              .toList() ??
          const <String>[],
    );

_MuseSessionReadResult _$MuseSessionReadResultFromJson(Map json) =>
    _MuseSessionReadResult(
      session: MuseSession.fromJson(
        Map<String, dynamic>.from(json['session'] as Map),
      ),
      history: MuseSessionHistory.fromJson(
        Map<String, dynamic>.from(json['history'] as Map),
      ),
    );

_MuseSessionListResult _$MuseSessionListResultFromJson(Map json) =>
    _MuseSessionListResult(
      sessions: (json['sessions'] as List<dynamic>)
          .map((e) => MuseSession.fromJson(Map<String, dynamic>.from(e as Map)))
          .toList(),
      nextCursor: json['nextCursor'] as String?,
    );

_MuseTurnStartResult _$MuseTurnStartResultFromJson(Map json) =>
    _MuseTurnStartResult(turnId: json['turnId'] as String);

_MuseSessionCompactResult _$MuseSessionCompactResultFromJson(Map json) =>
    _MuseSessionCompactResult(
      status: $enumDecode(
        _$MuseCompactStatusEnumMap,
        json['status'],
        unknownValue: MuseCompactStatus.unknown,
      ),
      reason: json['reason'] as String?,
    );

const _$MuseCompactStatusEnumMap = {
  MuseCompactStatus.accepted: 'accepted',
  MuseCompactStatus.queued: 'queued',
  MuseCompactStatus.noop: 'noop',
  MuseCompactStatus.steered: 'steered',
  MuseCompactStatus.unknown: 'unknown',
};

_MuseModelInfo _$MuseModelInfoFromJson(Map json) => _MuseModelInfo(
  modelId: json['modelId'] as String,
  displayLabel: json['displayLabel'] as String?,
  isActive: json['isActive'] as bool? ?? false,
  isDefault: json['isDefault'] as bool? ?? false,
  defaultReasoningEffort: $enumDecodeNullable(
    _$MuseReasoningEffortEnumMap,
    json['defaultReasoningEffort'],
    unknownValue: MuseReasoningEffort.unknown,
  ),
  variants: json['variants'] == null
      ? const <MuseReasoningEffort>[]
      : _effortVariantsFromJson(json['variants']),
);

_MuseModelListResult _$MuseModelListResultFromJson(Map json) =>
    _MuseModelListResult(
      models: (json['models'] as List<dynamic>)
          .map(
            (e) => MuseModelInfo.fromJson(Map<String, dynamic>.from(e as Map)),
          )
          .toList(),
    );

_MuseSessionScopedParams _$MuseSessionScopedParamsFromJson(Map json) =>
    _MuseSessionScopedParams(sessionId: json['sessionId'] as String?);

_MuseItemEventParams _$MuseItemEventParamsFromJson(Map json) =>
    _MuseItemEventParams(
      sessionId: json['sessionId'] as String,
      item: MuseItem.fromJson(Map<String, dynamic>.from(json['item'] as Map)),
    );

_MuseItemDeltaParams _$MuseItemDeltaParamsFromJson(Map json) =>
    _MuseItemDeltaParams(
      sessionId: json['sessionId'] as String,
      itemId: json['itemId'] as String,
      delta: json['delta'] as String,
      field: json['field'] as String?,
    );

_MuseTurnError _$MuseTurnErrorFromJson(Map json) => _MuseTurnError(
  kind: $enumDecode(
    _$MuseTurnErrorKindEnumMap,
    json['kind'],
    unknownValue: MuseTurnErrorKind.unknown,
  ),
  message: json['message'] as String,
);

const _$MuseTurnErrorKindEnumMap = {
  MuseTurnErrorKind.stepLimit: 'stepLimit',
  MuseTurnErrorKind.configError: 'configError',
  MuseTurnErrorKind.projectionError: 'projectionError',
  MuseTurnErrorKind.logError: 'logError',
  MuseTurnErrorKind.workflowLaunchError: 'workflowLaunchError',
  MuseTurnErrorKind.environmentError: 'environmentError',
  MuseTurnErrorKind.modelError: 'modelError',
  MuseTurnErrorKind.launchError: 'launchError',
  MuseTurnErrorKind.authRequired: 'authRequired',
  MuseTurnErrorKind.mcpLinkError: 'mcpLinkError',
  MuseTurnErrorKind.reasoningReplayRefused: 'reasoningReplayRefused',
  MuseTurnErrorKind.contextOverflow: 'contextOverflow',
  MuseTurnErrorKind.unknown: 'unknown',
};

_MuseTurnCompletedParams _$MuseTurnCompletedParamsFromJson(Map json) =>
    _MuseTurnCompletedParams(
      sessionId: json['sessionId'] as String,
      turnId: json['turnId'] as String,
      terminal: $enumDecode(
        _$MuseTurnTerminalEnumMap,
        json['terminal'],
        unknownValue: MuseTurnTerminal.unknown,
      ),
      error: json['error'] == null
          ? null
          : MuseTurnError.fromJson(
              Map<String, dynamic>.from(json['error'] as Map),
            ),
    );

const _$MuseTurnTerminalEnumMap = {
  MuseTurnTerminal.completed: 'completed',
  MuseTurnTerminal.failed: 'failed',
  MuseTurnTerminal.cancelled: 'cancelled',
  MuseTurnTerminal.unknown: 'unknown',
};

_MuseSessionNameChangedParams _$MuseSessionNameChangedParamsFromJson(
  Map json,
) => _MuseSessionNameChangedParams(
  sessionId: json['sessionId'] as String,
  name: json['name'] as String,
);

_MuseApprovalChoice _$MuseApprovalChoiceFromJson(Map json) =>
    _MuseApprovalChoice(
      choiceId: json['choiceId'] as String,
      decision: $enumDecode(
        _$MuseApprovalDecisionEnumMap,
        json['decision'],
        unknownValue: MuseApprovalDecision.unknown,
      ),
      label: json['label'] as String,
    );

const _$MuseApprovalDecisionEnumMap = {
  MuseApprovalDecision.approved: 'approved',
  MuseApprovalDecision.approvedForSession: 'approvedForSession',
  MuseApprovalDecision.approvedPolicyAmendment: 'approvedPolicyAmendment',
  MuseApprovalDecision.denied: 'denied',
  MuseApprovalDecision.deniedPolicyAmendment: 'deniedPolicyAmendment',
  MuseApprovalDecision.timedOut: 'timedOut',
  MuseApprovalDecision.abort: 'abort',
  MuseApprovalDecision.unknown: 'unknown',
};

_MuseApprovalSubject _$MuseApprovalSubjectFromJson(Map json) =>
    _MuseApprovalSubject(
      kind: json['kind'] as String,
      command: json['command'] as String?,
      path: json['path'] as String?,
      target: json['target'] as String?,
      stages: (json['stages'] as List<dynamic>?)
          ?.map(
            (e) =>
                MuseApprovalStage.fromJson(Map<String, dynamic>.from(e as Map)),
          )
          .toList(),
    );

_MuseApprovalStage _$MuseApprovalStageFromJson(Map json) => _MuseApprovalStage(
  requirementId: MuseApprovalRequirementRef.fromJson(
    Map<String, dynamic>.from(json['requirementId'] as Map),
  ),
  position: (json['position'] as num?)?.toInt(),
  totalStages: (json['totalStages'] as num?)?.toInt(),
);

_MuseApprovalRequestParams _$MuseApprovalRequestParamsFromJson(Map json) =>
    _MuseApprovalRequestParams(
      approvalId: json['approvalId'] as String,
      sessionId: json['sessionId'] as String,
      turnId: json['turnId'] as String,
      toolCallId: json['toolCallId'] as String,
      toolName: json['toolName'] as String,
      rawArgs: json['rawArgs'] as String,
      availableChoices: (json['availableChoices'] as List<dynamic>)
          .map(
            (e) => MuseApprovalChoice.fromJson(
              Map<String, dynamic>.from(e as Map),
            ),
          )
          .toList(),
      currentRequirementId: MuseApprovalRequirementRef.fromJson(
        Map<String, dynamic>.from(json['currentRequirementId'] as Map),
      ),
      subject: MuseApprovalSubject.fromJson(
        Map<String, dynamic>.from(json['subject'] as Map),
      ),
    );

_MuseApprovalResolvedParams _$MuseApprovalResolvedParamsFromJson(Map json) =>
    _MuseApprovalResolvedParams(
      sessionId: json['sessionId'] as String,
      approvalId: json['approvalId'] as String,
    );
