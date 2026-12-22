// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'hermes_gateway_dto.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_HermesGatewayAttachDto _$HermesGatewayAttachDtoFromJson(Map json) => _HermesGatewayAttachDto(
  state: $enumDecode(
    _$HermesGatewayStateEnumMap,
    json['state'],
    unknownValue: HermesGatewayState.unrecognized,
  ),
  url: json['url'] as String?,
  protocols: (json['protocols'] as List<dynamic>?)?.map((e) => e as String).toList(),
);

Map<String, dynamic> _$HermesGatewayAttachDtoToJson(
  _HermesGatewayAttachDto instance,
) => <String, dynamic>{
  'state': _$HermesGatewayStateEnumMap[instance.state]!,
  'url': ?instance.url,
  'protocols': ?instance.protocols,
};

const _$HermesGatewayStateEnumMap = {
  HermesGatewayState.ready: 'ready',
  HermesGatewayState.incompatible: 'incompatible',
  HermesGatewayState.draining: 'draining',
  HermesGatewayState.inaccessible: 'inaccessible',
  HermesGatewayState.conflict: 'conflict',
  HermesGatewayState.starting: 'starting',
  HermesGatewayState.absent: 'absent',
  HermesGatewayState.unrecognized: 'unrecognized',
};

_HermesGatewayFrameDto _$HermesGatewayFrameDtoFromJson(Map json) => _HermesGatewayFrameDto(
  id: json['id'] as String?,
  result: (json['result'] as Map?)?.map((k, e) => MapEntry(k as String, e)),
  error: json['error'] == null
      ? null
      : HermesGatewayErrorDto.fromJson(
          Map<String, dynamic>.from(json['error'] as Map),
        ),
  params: json['params'] == null
      ? null
      : HermesGatewayEventDto.fromJson(
          Map<String, dynamic>.from(json['params'] as Map),
        ),
);

Map<String, dynamic> _$HermesGatewayFrameDtoToJson(
  _HermesGatewayFrameDto instance,
) => <String, dynamic>{
  'id': ?instance.id,
  'result': ?instance.result,
  'error': ?instance.error?.toJson(),
  'params': ?instance.params?.toJson(),
};

_HermesGatewayEventDto _$HermesGatewayEventDtoFromJson(Map json) => _HermesGatewayEventDto(
  type: $enumDecodeNullable(
    _$HermesGatewayEventTypeEnumMap,
    json['type'],
    unknownValue: HermesGatewayEventType.unrecognized,
  ),
  payload: json['payload'],
);

Map<String, dynamic> _$HermesGatewayEventDtoToJson(
  _HermesGatewayEventDto instance,
) => <String, dynamic>{
  'type': ?_$HermesGatewayEventTypeEnumMap[instance.type],
  'payload': ?instance.payload,
};

const _$HermesGatewayEventTypeEnumMap = {
  HermesGatewayEventType.sessionInfo: 'session.info',
  HermesGatewayEventType.sessionReplayGap: 'session.replay_gap',
  HermesGatewayEventType.unrecognized: 'unrecognized',
};

_HermesSessionInfoDto _$HermesSessionInfoDtoFromJson(Map json) => _HermesSessionInfoDto(
  running: json['running'] as bool?,
  executionGeneration: (json['execution_generation'] as num?)?.toInt(),
);

Map<String, dynamic> _$HermesSessionInfoDtoToJson(
  _HermesSessionInfoDto instance,
) => <String, dynamic>{
  'running': ?instance.running,
  'execution_generation': ?instance.executionGeneration,
};

_HermesActiveSessionsDto _$HermesActiveSessionsDtoFromJson(Map json) => _HermesActiveSessionsDto(
  sessions: (json['sessions'] as List<dynamic>)
      .map(
        (e) => HermesActiveSessionDto.fromJson(
          Map<String, dynamic>.from(e as Map),
        ),
      )
      .toList(),
);

Map<String, dynamic> _$HermesActiveSessionsDtoToJson(
  _HermesActiveSessionsDto instance,
) => <String, dynamic>{
  'sessions': instance.sessions.map((e) => e.toJson()).toList(),
};

_HermesActiveSessionDto _$HermesActiveSessionDtoFromJson(Map json) => _HermesActiveSessionDto(
  id: json['id'] as String,
  status: $enumDecode(
    _$HermesActiveSessionStatusEnumMap,
    json['status'],
    unknownValue: HermesActiveSessionStatus.unrecognized,
  ),
);

Map<String, dynamic> _$HermesActiveSessionDtoToJson(
  _HermesActiveSessionDto instance,
) => <String, dynamic>{
  'id': instance.id,
  'status': _$HermesActiveSessionStatusEnumMap[instance.status]!,
};

const _$HermesActiveSessionStatusEnumMap = {
  HermesActiveSessionStatus.idle: 'idle',
  HermesActiveSessionStatus.starting: 'starting',
  HermesActiveSessionStatus.working: 'working',
  HermesActiveSessionStatus.waiting: 'waiting',
  HermesActiveSessionStatus.unrecognized: 'unrecognized',
};

_HermesGatewayErrorDto _$HermesGatewayErrorDtoFromJson(Map json) => _HermesGatewayErrorDto(
  code: (json['code'] as num).toInt(),
  data: json['data'] == null
      ? null
      : HermesGatewayErrorDataDto.fromJson(
          Map<String, dynamic>.from(json['data'] as Map),
        ),
);

Map<String, dynamic> _$HermesGatewayErrorDtoToJson(
  _HermesGatewayErrorDto instance,
) => <String, dynamic>{'code': instance.code, 'data': ?instance.data?.toJson()};

_HermesGatewayErrorDataDto _$HermesGatewayErrorDataDtoFromJson(Map json) =>
    _HermesGatewayErrorDataDto(reason: json['reason'] as String?);

Map<String, dynamic> _$HermesGatewayErrorDataDtoToJson(
  _HermesGatewayErrorDataDto instance,
) => <String, dynamic>{'reason': ?instance.reason};

_HermesGatewaySessionDto _$HermesGatewaySessionDtoFromJson(Map json) => _HermesGatewaySessionDto(
  sessionId: json['session_id'] as String,
  subscriptionId: json['subscription_id'] as String,
  running: json['running'] as bool,
  executionGeneration: (json['execution_generation'] as num).toInt(),
  queueHeld: json['queue_held'] as bool?,
);

Map<String, dynamic> _$HermesGatewaySessionDtoToJson(
  _HermesGatewaySessionDto instance,
) => <String, dynamic>{
  'session_id': instance.sessionId,
  'subscription_id': instance.subscriptionId,
  'running': instance.running,
  'execution_generation': instance.executionGeneration,
  'queue_held': ?instance.queueHeld,
};

_HermesGatewayInterruptDto _$HermesGatewayInterruptDtoFromJson(Map json) => _HermesGatewayInterruptDto(
  executionState: $enumDecode(
    _$HermesExecutionStateEnumMap,
    json['execution_state'],
    unknownValue: HermesExecutionState.unrecognized,
  ),
);

Map<String, dynamic> _$HermesGatewayInterruptDtoToJson(
  _HermesGatewayInterruptDto instance,
) => <String, dynamic>{
  'execution_state': _$HermesExecutionStateEnumMap[instance.executionState]!,
};

const _$HermesExecutionStateEnumMap = {
  HermesExecutionState.idle: 'idle',
  HermesExecutionState.running: 'running',
  HermesExecutionState.waiting: 'waiting',
  HermesExecutionState.unknown: 'unknown',
  HermesExecutionState.terminal: 'terminal',
  HermesExecutionState.unrecognized: 'unrecognized',
};
