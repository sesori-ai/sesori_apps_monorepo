// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'sesori_agent_list.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_SesoriAgentList _$SesoriAgentListFromJson(Map json) => _SesoriAgentList(
  agents: (json['agents'] as List<dynamic>)
      .map(
        (e) => SesoriAgentSummary.fromJson(Map<String, dynamic>.from(e as Map)),
      )
      .toList(),
  supportsSetModel: json['supportsSetModel'] as bool? ?? false,
  harnesses:
      (json['harnesses'] as List<dynamic>?)
          ?.map(
            (e) => SesoriEligibleHarness.fromJson(
              Map<String, dynamic>.from(e as Map),
            ),
          )
          .toList() ??
      const <SesoriEligibleHarness>[],
  supportsSetAccount: json['supportsSetAccount'] as bool? ?? false,
  orchestratorOutage: json['orchestratorOutage'] == null
      ? null
      : SesoriAgentOutage.fromJson(
          Map<String, dynamic>.from(json['orchestratorOutage'] as Map),
        ),
);

Map<String, dynamic> _$SesoriAgentListToJson(_SesoriAgentList instance) =>
    <String, dynamic>{
      'agents': instance.agents.map((e) => e.toJson()).toList(),
      'supportsSetModel': instance.supportsSetModel,
      'harnesses': instance.harnesses.map((e) => e.toJson()).toList(),
      'supportsSetAccount': instance.supportsSetAccount,
      'orchestratorOutage': ?instance.orchestratorOutage?.toJson(),
    };

_SesoriAgentSummary _$SesoriAgentSummaryFromJson(Map json) =>
    _SesoriAgentSummary(
      id: json['id'] as String,
      name: json['name'] as String,
      label: json['label'] as String?,
      pluginId: json['pluginId'] as String,
      sessionId: json['sessionId'] as String,
      sessionNumber: (json['sessionNumber'] as num).toInt(),
      pause: json['pause'] == null
          ? null
          : SesoriAgentPauseSummary.fromJson(
              Map<String, dynamic>.from(json['pause'] as Map),
            ),
      retiredAt: (json['retiredAt'] as num?)?.toInt(),
      outage: json['outage'] == null
          ? null
          : SesoriAgentOutage.fromJson(
              Map<String, dynamic>.from(json['outage'] as Map),
            ),
    );

Map<String, dynamic> _$SesoriAgentSummaryToJson(_SesoriAgentSummary instance) =>
    <String, dynamic>{
      'id': instance.id,
      'name': instance.name,
      'label': ?instance.label,
      'pluginId': instance.pluginId,
      'sessionId': instance.sessionId,
      'sessionNumber': instance.sessionNumber,
      'pause': ?instance.pause?.toJson(),
      'retiredAt': ?instance.retiredAt,
      'outage': ?instance.outage?.toJson(),
    };

SesoriAgentOutageUsedUp _$SesoriAgentOutageUsedUpFromJson(Map json) =>
    SesoriAgentOutageUsedUp(
      resetAt: (json['resetAt'] as num?)?.toInt(),
      limitedModel: json['limitedModel'] as String?,
      $type: json['type'] as String?,
    );

Map<String, dynamic> _$SesoriAgentOutageUsedUpToJson(
  SesoriAgentOutageUsedUp instance,
) => <String, dynamic>{
  'resetAt': ?instance.resetAt,
  'limitedModel': ?instance.limitedModel,
  'type': instance.$type,
};

SesoriAgentOutageFailed _$SesoriAgentOutageFailedFromJson(Map json) =>
    SesoriAgentOutageFailed($type: json['type'] as String?);

Map<String, dynamic> _$SesoriAgentOutageFailedToJson(
  SesoriAgentOutageFailed instance,
) => <String, dynamic>{'type': instance.$type};

SesoriAgentOutageUnknown _$SesoriAgentOutageUnknownFromJson(Map json) =>
    SesoriAgentOutageUnknown($type: json['type'] as String?);

Map<String, dynamic> _$SesoriAgentOutageUnknownToJson(
  SesoriAgentOutageUnknown instance,
) => <String, dynamic>{'type': instance.$type};

_SesoriAgentPauseSummary _$SesoriAgentPauseSummaryFromJson(Map json) =>
    _SesoriAgentPauseSummary(
      pausedAt: (json['pausedAt'] as num).toInt(),
      reason: json['reason'] as String,
      pausedBy:
          $enumDecodeNullable(
            _$SesoriAgentPausedByEnumMap,
            json['pausedBy'],
            unknownValue: SesoriAgentPausedBy.unknown,
          ) ??
          SesoriAgentPausedBy.self,
    );

Map<String, dynamic> _$SesoriAgentPauseSummaryToJson(
  _SesoriAgentPauseSummary instance,
) => <String, dynamic>{
  'pausedAt': instance.pausedAt,
  'reason': instance.reason,
  'pausedBy': _$SesoriAgentPausedByEnumMap[instance.pausedBy]!,
};

const _$SesoriAgentPausedByEnumMap = {
  SesoriAgentPausedBy.user: 'user',
  SesoriAgentPausedBy.sesori: 'sesori',
  SesoriAgentPausedBy.self: 'self',
  SesoriAgentPausedBy.unknown: 'unknown',
};

_SetAgentModelRequest _$SetAgentModelRequestFromJson(Map json) =>
    _SetAgentModelRequest(
      model: AgentModel.fromJson(
        Map<String, dynamic>.from(json['model'] as Map),
      ),
    );

Map<String, dynamic> _$SetAgentModelRequestToJson(
  _SetAgentModelRequest instance,
) => <String, dynamic>{'model': instance.model.toJson()};

_SetAgentHarnessRequest _$SetAgentHarnessRequestFromJson(Map json) =>
    _SetAgentHarnessRequest(
      pluginId: json['pluginId'] as String,
      model: json['model'] == null
          ? null
          : AgentModel.fromJson(
              Map<String, dynamic>.from(json['model'] as Map),
            ),
      accountId: json['accountId'] as String?,
    );

Map<String, dynamic> _$SetAgentHarnessRequestToJson(
  _SetAgentHarnessRequest instance,
) => <String, dynamic>{
  'pluginId': instance.pluginId,
  'model': ?instance.model?.toJson(),
  'accountId': ?instance.accountId,
};

_SetAgentAccountRequest _$SetAgentAccountRequestFromJson(Map json) =>
    _SetAgentAccountRequest(accountId: json['accountId'] as String?);

Map<String, dynamic> _$SetAgentAccountRequestToJson(
  _SetAgentAccountRequest instance,
) => <String, dynamic>{'accountId': ?instance.accountId};

_SetAgentAccountRefusalResponse _$SetAgentAccountRefusalResponseFromJson(
  Map json,
) => _SetAgentAccountRefusalResponse(
  reason: $enumDecode(
    _$SetAgentAccountRefusalReasonEnumMap,
    json['reason'],
    unknownValue: SetAgentAccountRefusalReason.unknown,
  ),
);

Map<String, dynamic> _$SetAgentAccountRefusalResponseToJson(
  _SetAgentAccountRefusalResponse instance,
) => <String, dynamic>{
  'reason': _$SetAgentAccountRefusalReasonEnumMap[instance.reason]!,
};

const _$SetAgentAccountRefusalReasonEnumMap = {
  SetAgentAccountRefusalReason.turnNotStopped: 'turnNotStopped',
  SetAgentAccountRefusalReason.moveInProgress: 'moveInProgress',
  SetAgentAccountRefusalReason.processKept: 'processKept',
  SetAgentAccountRefusalReason.unknown: 'unknown',
};
