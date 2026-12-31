// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'sesori_state.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_SesoriState _$SesoriStateFromJson(Map json) => _SesoriState(
  profiles: (json['profiles'] as List<dynamic>)
      .map(
        (e) =>
            SesoriProfileSummary.fromJson(Map<String, dynamic>.from(e as Map)),
      )
      .toList(),
  eligibleHarnesses: (json['eligibleHarnesses'] as List<dynamic>)
      .map(
        (e) =>
            SesoriEligibleHarness.fromJson(Map<String, dynamic>.from(e as Map)),
      )
      .toList(),
  supportsOrchestratorHarness:
      json['supportsOrchestratorHarness'] as bool? ?? false,
  supportsAddedMcpServers: json['supportsAddedMcpServers'] as bool? ?? false,
  supportsAddedMcpSignIn: json['supportsAddedMcpSignIn'] as bool? ?? false,
);

Map<String, dynamic> _$SesoriStateToJson(_SesoriState instance) =>
    <String, dynamic>{
      'profiles': instance.profiles.map((e) => e.toJson()).toList(),
      'eligibleHarnesses': instance.eligibleHarnesses
          .map((e) => e.toJson())
          .toList(),
      'supportsOrchestratorHarness': instance.supportsOrchestratorHarness,
      'supportsAddedMcpServers': instance.supportsAddedMcpServers,
      'supportsAddedMcpSignIn': instance.supportsAddedMcpSignIn,
    };

_SesoriProfileSummary _$SesoriProfileSummaryFromJson(Map json) =>
    _SesoriProfileSummary(
      id: json['id'] as String,
      name: json['name'] as String,
      pluginId: json['pluginId'] as String,
      openCount: (json['openCount'] as num).toInt(),
      agentCount: (json['agentCount'] as num).toInt(),
      skillCount: (json['skillCount'] as num).toInt(),
      hasCompletedAgentWork: json['hasCompletedAgentWork'] as bool? ?? false,
      orchestrator: json['orchestrator'] == null
          ? null
          : SesoriOrchestratorSummary.fromJson(
              Map<String, dynamic>.from(json['orchestrator'] as Map),
            ),
    );

Map<String, dynamic> _$SesoriProfileSummaryToJson(
  _SesoriProfileSummary instance,
) => <String, dynamic>{
  'id': instance.id,
  'name': instance.name,
  'pluginId': instance.pluginId,
  'openCount': instance.openCount,
  'agentCount': instance.agentCount,
  'skillCount': instance.skillCount,
  'hasCompletedAgentWork': instance.hasCompletedAgentWork,
  'orchestrator': ?instance.orchestrator?.toJson(),
};

_SesoriOrchestratorSummary _$SesoriOrchestratorSummaryFromJson(Map json) =>
    _SesoriOrchestratorSummary(
      agentId: json['agentId'] as String,
      projectId: json['projectId'] as String,
      sessionId: json['sessionId'] as String,
      sessionNumber: (json['sessionNumber'] as num).toInt(),
    );

Map<String, dynamic> _$SesoriOrchestratorSummaryToJson(
  _SesoriOrchestratorSummary instance,
) => <String, dynamic>{
  'agentId': instance.agentId,
  'projectId': instance.projectId,
  'sessionId': instance.sessionId,
  'sessionNumber': instance.sessionNumber,
};

_SesoriEligibleHarness _$SesoriEligibleHarnessFromJson(Map json) =>
    _SesoriEligibleHarness(
      pluginId: json['pluginId'] as String,
      name: json['name'] as String,
      available: json['available'] as bool,
      unavailableReason: $enumDecodeNullable(
        _$SesoriHarnessUnavailableReasonEnumMap,
        json['unavailableReason'],
        unknownValue: SesoriHarnessUnavailableReason.unknown,
      ),
    );

Map<String, dynamic> _$SesoriEligibleHarnessToJson(
  _SesoriEligibleHarness instance,
) => <String, dynamic>{
  'pluginId': instance.pluginId,
  'name': instance.name,
  'available': instance.available,
  'unavailableReason':
      ?_$SesoriHarnessUnavailableReasonEnumMap[instance.unavailableReason],
};

const _$SesoriHarnessUnavailableReasonEnumMap = {
  SesoriHarnessUnavailableReason.installing: 'installing',
  SesoriHarnessUnavailableReason.notInstalled: 'notInstalled',
  SesoriHarnessUnavailableReason.outdated: 'outdated',
  SesoriHarnessUnavailableReason.signInRequired: 'signInRequired',
  SesoriHarnessUnavailableReason.unusable: 'unusable',
  SesoriHarnessUnavailableReason.failed: 'failed',
  SesoriHarnessUnavailableReason.stopping: 'stopping',
  SesoriHarnessUnavailableReason.turnedOff: 'turnedOff',
  SesoriHarnessUnavailableReason.checking: 'checking',
  SesoriHarnessUnavailableReason.setupUnknown: 'setupUnknown',
  SesoriHarnessUnavailableReason.unknown: 'unknown',
};
