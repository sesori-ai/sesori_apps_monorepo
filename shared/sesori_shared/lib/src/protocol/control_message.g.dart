// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'control_message.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

ControlTokenRequest _$ControlTokenRequestFromJson(Map json) =>
    ControlTokenRequest(
      id: json['id'] as String,
      forceRefresh: json['forceRefresh'] as bool? ?? false,
      $type: json['type'] as String?,
    );

Map<String, dynamic> _$ControlTokenRequestToJson(
  ControlTokenRequest instance,
) => <String, dynamic>{
  'id': instance.id,
  'forceRefresh': instance.forceRefresh,
  'type': instance.$type,
};

ControlTokenResponse _$ControlTokenResponseFromJson(Map json) =>
    ControlTokenResponse(
      id: json['id'] as String,
      accessToken: json['accessToken'] as String?,
      $type: json['type'] as String?,
    );

Map<String, dynamic> _$ControlTokenResponseToJson(
  ControlTokenResponse instance,
) => <String, dynamic>{
  'id': instance.id,
  'accessToken': ?instance.accessToken,
  'type': instance.$type,
};

ControlTokenRetryLater _$ControlTokenRetryLaterFromJson(Map json) =>
    ControlTokenRetryLater(
      id: json['id'] as String,
      $type: json['type'] as String?,
    );

Map<String, dynamic> _$ControlTokenRetryLaterToJson(
  ControlTokenRetryLater instance,
) => <String, dynamic>{'id': instance.id, 'type': instance.$type};

ControlStatus _$ControlStatusFromJson(Map json) => ControlStatus(
  startup: $enumDecode(_$ControlStartupStateEnumMap, json['startup']),
  relay: $enumDecode(_$ControlRelayConnectionStateEnumMap, json['relay']),
  unhealthyPlugins: (json['unhealthyPlugins'] as List<dynamic>)
      .map(
        (e) => ControlUnhealthyPlugin.fromJson(
          Map<String, dynamic>.from(e as Map),
        ),
      )
      .toList(),
  activeSessionCount: (json['activeSessionCount'] as num?)?.toInt() ?? 0,
  $type: json['type'] as String?,
);

Map<String, dynamic> _$ControlStatusToJson(
  ControlStatus instance,
) => <String, dynamic>{
  'startup': _$ControlStartupStateEnumMap[instance.startup]!,
  'relay': _$ControlRelayConnectionStateEnumMap[instance.relay]!,
  'unhealthyPlugins': instance.unhealthyPlugins.map((e) => e.toJson()).toList(),
  'activeSessionCount': instance.activeSessionCount,
  'type': instance.$type,
};

const _$ControlStartupStateEnumMap = {
  ControlStartupState.unknown: 'unknown',
  ControlStartupState.starting: 'starting',
  ControlStartupState.waitingForServer: 'waiting_for_server',
  ControlStartupState.waitingForAuthentication: 'waiting_for_authentication',
  ControlStartupState.ready: 'ready',
};

const _$ControlRelayConnectionStateEnumMap = {
  ControlRelayConnectionState.connected: 'connected',
  ControlRelayConnectionState.connecting: 'connecting',
  ControlRelayConnectionState.disconnected: 'disconnected',
  ControlRelayConnectionState.takenOver: 'taken_over',
};

ControlPromptRequest _$ControlPromptRequestFromJson(Map json) =>
    ControlPromptRequest(
      id: json['id'] as String,
      message: json['message'] as String?,
      $type: json['type'] as String?,
    );

Map<String, dynamic> _$ControlPromptRequestToJson(
  ControlPromptRequest instance,
) => <String, dynamic>{
  'id': instance.id,
  'message': ?instance.message,
  'type': instance.$type,
};

ControlPromptResponse _$ControlPromptResponseFromJson(Map json) =>
    ControlPromptResponse(
      id: json['id'] as String,
      accepted: json['accepted'] as bool,
      $type: json['type'] as String?,
    );

Map<String, dynamic> _$ControlPromptResponseToJson(
  ControlPromptResponse instance,
) => <String, dynamic>{
  'id': instance.id,
  'accepted': instance.accepted,
  'type': instance.$type,
};

ControlShutdown _$ControlShutdownFromJson(Map json) =>
    ControlShutdown($type: json['type'] as String?);

Map<String, dynamic> _$ControlShutdownToJson(ControlShutdown instance) =>
    <String, dynamic>{'type': instance.$type};

ControlUnregisterAndExit _$ControlUnregisterAndExitFromJson(Map json) =>
    ControlUnregisterAndExit($type: json['type'] as String?);

Map<String, dynamic> _$ControlUnregisterAndExitToJson(
  ControlUnregisterAndExit instance,
) => <String, dynamic>{'type': instance.$type};

ControlRegistered _$ControlRegisteredFromJson(Map json) => ControlRegistered(
  bridgeId: json['bridgeId'] as String,
  identityKey: json['identityKey'] as String,
  $type: json['type'] as String?,
);

Map<String, dynamic> _$ControlRegisteredToJson(ControlRegistered instance) =>
    <String, dynamic>{
      'bridgeId': instance.bridgeId,
      'identityKey': instance.identityKey,
      'type': instance.$type,
    };

ControlUpdateAvailability _$ControlUpdateAvailabilityFromJson(Map json) =>
    ControlUpdateAvailability(
      ready: json['ready'] == null
          ? null
          : DesktopUpdateVersion.fromJson(
              Map<String, dynamic>.from(json['ready'] as Map),
            ),
      $type: json['type'] as String?,
    );

Map<String, dynamic> _$ControlUpdateAvailabilityToJson(
  ControlUpdateAvailability instance,
) => <String, dynamic>{
  'ready': ?instance.ready?.toJson(),
  'type': instance.$type,
};

ControlCheckForUpdates _$ControlCheckForUpdatesFromJson(Map json) =>
    ControlCheckForUpdates($type: json['type'] as String?);

Map<String, dynamic> _$ControlCheckForUpdatesToJson(
  ControlCheckForUpdates instance,
) => <String, dynamic>{'type': instance.$type};

ControlUpdateCheckFinished _$ControlUpdateCheckFinishedFromJson(Map json) =>
    ControlUpdateCheckFinished(
      result: $enumDecode(_$DesktopUpdateCheckResultEnumMap, json['result']),
      $type: json['type'] as String?,
    );

Map<String, dynamic> _$ControlUpdateCheckFinishedToJson(
  ControlUpdateCheckFinished instance,
) => <String, dynamic>{
  'result': _$DesktopUpdateCheckResultEnumMap[instance.result]!,
  'type': instance.$type,
};

const _$DesktopUpdateCheckResultEnumMap = {
  DesktopUpdateCheckResult.ready: 'ready',
  DesktopUpdateCheckResult.upToDate: 'up_to_date',
  DesktopUpdateCheckResult.systemManaged: 'system_managed',
  DesktopUpdateCheckResult.developmentBuild: 'development_build',
  DesktopUpdateCheckResult.needsAuthorization: 'needs_authorization',
  DesktopUpdateCheckResult.failed: 'failed',
};

ControlRestartToUpdate _$ControlRestartToUpdateFromJson(Map json) =>
    ControlRestartToUpdate($type: json['type'] as String?);

Map<String, dynamic> _$ControlRestartToUpdateToJson(
  ControlRestartToUpdate instance,
) => <String, dynamic>{'type': instance.$type};

ControlRestartImpactRequest _$ControlRestartImpactRequestFromJson(Map json) =>
    ControlRestartImpactRequest(
      id: json['id'] as String,
      $type: json['type'] as String?,
    );

Map<String, dynamic> _$ControlRestartImpactRequestToJson(
  ControlRestartImpactRequest instance,
) => <String, dynamic>{'id': instance.id, 'type': instance.$type};

ControlRestartImpactResponse _$ControlRestartImpactResponseFromJson(Map json) =>
    ControlRestartImpactResponse(
      id: json['id'] as String,
      impact: json['impact'] == null
          ? null
          : RestartImpact.fromJson(
              Map<String, dynamic>.from(json['impact'] as Map),
            ),
      $type: json['type'] as String?,
    );

Map<String, dynamic> _$ControlRestartImpactResponseToJson(
  ControlRestartImpactResponse instance,
) => <String, dynamic>{
  'id': instance.id,
  'impact': ?instance.impact?.toJson(),
  'type': instance.$type,
};

ControlRestartWhenIdle _$ControlRestartWhenIdleFromJson(Map json) =>
    ControlRestartWhenIdle($type: json['type'] as String?);

Map<String, dynamic> _$ControlRestartWhenIdleToJson(
  ControlRestartWhenIdle instance,
) => <String, dynamic>{'type': instance.$type};

ControlCancelScheduledRestart _$ControlCancelScheduledRestartFromJson(
  Map json,
) => ControlCancelScheduledRestart($type: json['type'] as String?);

Map<String, dynamic> _$ControlCancelScheduledRestartToJson(
  ControlCancelScheduledRestart instance,
) => <String, dynamic>{'type': instance.$type};

ControlUpdateOffer _$ControlUpdateOfferFromJson(Map json) => ControlUpdateOffer(
  offer: DesktopUpdateOffer.fromJson(
    Map<String, dynamic>.from(json['offer'] as Map),
  ),
  $type: json['type'] as String?,
);

Map<String, dynamic> _$ControlUpdateOfferToJson(ControlUpdateOffer instance) =>
    <String, dynamic>{'offer': instance.offer.toJson(), 'type': instance.$type};

_ControlUnhealthyPlugin _$ControlUnhealthyPluginFromJson(Map json) =>
    _ControlUnhealthyPlugin(
      displayName: json['displayName'] as String,
      state: $enumDecode(_$ControlUnhealthyPluginStateEnumMap, json['state']),
      actionHint: json['actionHint'] as String?,
    );

Map<String, dynamic> _$ControlUnhealthyPluginToJson(
  _ControlUnhealthyPlugin instance,
) => <String, dynamic>{
  'displayName': instance.displayName,
  'state': _$ControlUnhealthyPluginStateEnumMap[instance.state]!,
  'actionHint': ?instance.actionHint,
};

const _$ControlUnhealthyPluginStateEnumMap = {
  ControlUnhealthyPluginState.degraded: 'degraded',
  ControlUnhealthyPluginState.failed: 'failed',
};
