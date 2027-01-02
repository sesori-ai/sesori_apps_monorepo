// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'plugin_management.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

PluginInstallProgressDownloading _$PluginInstallProgressDownloadingFromJson(
  Map json,
) => PluginInstallProgressDownloading(
  percent: (json['percent'] as num?)?.toInt(),
  receivedBytes: (json['receivedBytes'] as num?)?.toInt(),
  totalBytes: (json['totalBytes'] as num?)?.toInt(),
  $type: json['phase'] as String?,
);

Map<String, dynamic> _$PluginInstallProgressDownloadingToJson(
  PluginInstallProgressDownloading instance,
) => <String, dynamic>{
  'percent': ?instance.percent,
  'receivedBytes': ?instance.receivedBytes,
  'totalBytes': ?instance.totalBytes,
  'phase': instance.$type,
};

PluginInstallProgressVerifying _$PluginInstallProgressVerifyingFromJson(
  Map json,
) => PluginInstallProgressVerifying($type: json['phase'] as String?);

Map<String, dynamic> _$PluginInstallProgressVerifyingToJson(
  PluginInstallProgressVerifying instance,
) => <String, dynamic>{'phase': instance.$type};

PluginInstallProgressExtracting _$PluginInstallProgressExtractingFromJson(
  Map json,
) => PluginInstallProgressExtracting($type: json['phase'] as String?);

Map<String, dynamic> _$PluginInstallProgressExtractingToJson(
  PluginInstallProgressExtracting instance,
) => <String, dynamic>{'phase': instance.$type};

PluginInstallProgressFinalizing _$PluginInstallProgressFinalizingFromJson(
  Map json,
) => PluginInstallProgressFinalizing($type: json['phase'] as String?);

Map<String, dynamic> _$PluginInstallProgressFinalizingToJson(
  PluginInstallProgressFinalizing instance,
) => <String, dynamic>{'phase': instance.$type};

PluginInstallProgressUnknown _$PluginInstallProgressUnknownFromJson(Map json) =>
    PluginInstallProgressUnknown($type: json['phase'] as String?);

Map<String, dynamic> _$PluginInstallProgressUnknownToJson(
  PluginInstallProgressUnknown instance,
) => <String, dynamic>{'phase': instance.$type};

_PluginManagementMetadata _$PluginManagementMetadataFromJson(Map json) => _PluginManagementMetadata(
  setup: PluginSetupMetadata.fromJson(
    Map<String, dynamic>.from(json['setup'] as Map),
  ),
  runtimeState: $enumDecode(
    _$PluginRuntimeStateEnumMap,
    json['runtimeState'],
    unknownValue: PluginRuntimeState.unknown,
  ),
  workState: $enumDecode(
    _$PluginManagementWorkStateEnumMap,
    json['workState'],
    unknownValue: PluginManagementWorkState.unknown,
  ),
  authenticationState:
      $enumDecodeNullable(
        _$PluginAuthenticationStateEnumMap,
        json['authenticationState'],
        unknownValue: PluginAuthenticationState.unknown,
      ) ??
      PluginAuthenticationState.idle,
  installActivity: $enumDecodeNullable(
    _$PluginInstallActivityEnumMap,
    json['installActivity'],
    unknownValue: PluginInstallActivity.unknown,
  ),
  installProgress: json['installProgress'] == null
      ? null
      : PluginInstallProgress.fromJson(
          Map<String, dynamic>.from(json['installProgress'] as Map),
        ),
  idleTimeoutMins: (json['idleTimeoutMins'] as num).toInt(),
  hasIdleTimeoutOverride: json['hasIdleTimeoutOverride'] as bool,
  managementCapabilities: (json['managementCapabilities'] as List<dynamic>)
      .map(
        (e) => $enumDecode(
          _$PluginManagementCapabilityEnumMap,
          e,
          unknownValue: PluginManagementCapability.unknown,
        ),
      )
      .toSet(),
  mcpScopes: (json['mcpScopes'] as List<dynamic>?)
      ?.map(
        (e) => $enumDecode(
          _$McpScopeKindEnumMap,
          e,
          unknownValue: McpScopeKind.unknown,
        ),
      )
      .toSet(),
  actionHint: json['actionHint'] as String?,
  failureReason: json['failureReason'] as String?,
  accounts:
      (json['accounts'] as List<dynamic>?)
          ?.map(
            (e) => HarnessAccountSummary.fromJson(
              Map<String, dynamic>.from(e as Map),
            ),
          )
          .toList() ??
      const <HarnessAccountSummary>[],
  accountsSupport: $enumDecodeNullable(
    _$HarnessAccountsSupportEnumMap,
    json['accountsSupport'],
    unknownValue: HarnessAccountsSupport.unknown,
  ),
  accountDefaultName: $enumDecodeNullable(
    _$HarnessAccountDefaultNameEnumMap,
    json['accountDefaultName'],
    unknownValue: HarnessAccountDefaultName.unknown,
  ),
  accountRemovalNotice: $enumDecodeNullable(
    _$HarnessAccountRemovalNoticeEnumMap,
    json['accountRemovalNotice'],
    unknownValue: HarnessAccountRemovalNotice.unknown,
  ),
  computerAccountEmail: json['computerAccountEmail'] as String?,
);

Map<String, dynamic> _$PluginManagementMetadataToJson(
  _PluginManagementMetadata instance,
) => <String, dynamic>{
  'setup': instance.setup.toJson(),
  'runtimeState': _$PluginRuntimeStateEnumMap[instance.runtimeState]!,
  'workState': _$PluginManagementWorkStateEnumMap[instance.workState]!,
  'authenticationState': _$PluginAuthenticationStateEnumMap[instance.authenticationState]!,
  'installActivity': ?_$PluginInstallActivityEnumMap[instance.installActivity],
  'installProgress': ?instance.installProgress?.toJson(),
  'idleTimeoutMins': instance.idleTimeoutMins,
  'hasIdleTimeoutOverride': instance.hasIdleTimeoutOverride,
  'managementCapabilities': instance.managementCapabilities
      .map((e) => _$PluginManagementCapabilityEnumMap[e]!)
      .toList(),
  'mcpScopes': ?instance.mcpScopes?.map((e) => _$McpScopeKindEnumMap[e]!).toList(),
  'actionHint': ?instance.actionHint,
  'failureReason': ?instance.failureReason,
  'accounts': instance.accounts.map((e) => e.toJson()).toList(),
  'accountsSupport': ?_$HarnessAccountsSupportEnumMap[instance.accountsSupport],
  'accountDefaultName': ?_$HarnessAccountDefaultNameEnumMap[instance.accountDefaultName],
  'accountRemovalNotice': ?_$HarnessAccountRemovalNoticeEnumMap[instance.accountRemovalNotice],
  'computerAccountEmail': ?instance.computerAccountEmail,
};

const _$PluginRuntimeStateEnumMap = {
  PluginRuntimeState.disabled: 'disabled',
  PluginRuntimeState.blocked: 'blocked',
  PluginRuntimeState.dormant: 'dormant',
  PluginRuntimeState.starting: 'starting',
  PluginRuntimeState.active: 'active',
  PluginRuntimeState.degraded: 'degraded',
  PluginRuntimeState.stopping: 'stopping',
  PluginRuntimeState.failed: 'failed',
  PluginRuntimeState.unknown: 'unknown',
};

const _$PluginManagementWorkStateEnumMap = {
  PluginManagementWorkState.idle: 'idle',
  PluginManagementWorkState.busy: 'busy',
  PluginManagementWorkState.unknown: 'unknown',
};

const _$PluginAuthenticationStateEnumMap = {
  PluginAuthenticationState.idle: 'idle',
  PluginAuthenticationState.inProgress: 'inProgress',
  PluginAuthenticationState.unknown: 'unknown',
};

const _$PluginInstallActivityEnumMap = {
  PluginInstallActivity.idle: 'idle',
  PluginInstallActivity.inProgress: 'inProgress',
  PluginInstallActivity.unknown: 'unknown',
};

const _$PluginManagementCapabilityEnumMap = {
  PluginManagementCapability.lifecycle: 'lifecycle',
  PluginManagementCapability.setupRefresh: 'setupRefresh',
  PluginManagementCapability.idleTimeout: 'idleTimeout',
  PluginManagementCapability.install: 'install',
  PluginManagementCapability.authentication: 'authentication',
  PluginManagementCapability.linkAuthentication: 'linkAuthentication',
  PluginManagementCapability.accounts: 'accounts',
  PluginManagementCapability.signInAgain: 'signInAgain',
  PluginManagementCapability.unknown: 'unknown',
};

const _$McpScopeKindEnumMap = {
  McpScopeKind.harness: 'harness',
  McpScopeKind.project: 'project',
  McpScopeKind.session: 'session',
  McpScopeKind.unknown: 'unknown',
};

const _$HarnessAccountsSupportEnumMap = {
  HarnessAccountsSupport.supported: 'supported',
  HarnessAccountsSupport.unavailableOnThisPlatform: 'unavailableOnThisPlatform',
  HarnessAccountsSupport.unknown: 'unknown',
};

const _$HarnessAccountDefaultNameEnumMap = {
  HarnessAccountDefaultName.accountEmail: 'accountEmail',
  HarnessAccountDefaultName.numbered: 'numbered',
  HarnessAccountDefaultName.unknown: 'unknown',
};

const _$HarnessAccountRemovalNoticeEnumMap = {
  HarnessAccountRemovalNotice.claudeAiSignInStaysActive: 'claudeAiSignInStaysActive',
  HarnessAccountRemovalNotice.unknown: 'unknown',
};

_HarnessAccountSummary _$HarnessAccountSummaryFromJson(Map json) => _HarnessAccountSummary(
  id: json['id'] as String,
  label: json['label'] as String,
  email: json['email'] as String?,
);

Map<String, dynamic> _$HarnessAccountSummaryToJson(
  _HarnessAccountSummary instance,
) => <String, dynamic>{
  'id': instance.id,
  'label': instance.label,
  'email': ?instance.email,
};

_HarnessAccountSessionCountResponse _$HarnessAccountSessionCountResponseFromJson(Map json) =>
    _HarnessAccountSessionCountResponse(count: (json['count'] as num).toInt());

Map<String, dynamic> _$HarnessAccountSessionCountResponseToJson(
  _HarnessAccountSessionCountResponse instance,
) => <String, dynamic>{'count': instance.count};

_AddHarnessAccountRequest _$AddHarnessAccountRequestFromJson(Map json) => _AddHarnessAccountRequest(
  label: json['label'] as String?,
  acceptsBrowserReturn: json['acceptsBrowserReturn'] as bool? ?? false,
);

Map<String, dynamic> _$AddHarnessAccountRequestToJson(
  _AddHarnessAccountRequest instance,
) => <String, dynamic>{
  'label': ?instance.label,
  'acceptsBrowserReturn': instance.acceptsBrowserReturn,
};

_StartPluginAuthenticationRequest _$StartPluginAuthenticationRequestFromJson(
  Map json,
) => _StartPluginAuthenticationRequest(
  acceptsBrowserReturn: json['acceptsBrowserReturn'] as bool? ?? false,
);

Map<String, dynamic> _$StartPluginAuthenticationRequestToJson(
  _StartPluginAuthenticationRequest instance,
) => <String, dynamic>{'acceptsBrowserReturn': instance.acceptsBrowserReturn};

_RenameHarnessAccountRequest _$RenameHarnessAccountRequestFromJson(Map json) =>
    _RenameHarnessAccountRequest(label: json['label'] as String);

Map<String, dynamic> _$RenameHarnessAccountRequestToJson(
  _RenameHarnessAccountRequest instance,
) => <String, dynamic>{'label': instance.label};

PluginAuthenticationDeviceCodeChallengeResponse _$PluginAuthenticationDeviceCodeChallengeResponseFromJson(Map json) =>
    PluginAuthenticationDeviceCodeChallengeResponse(
      verificationUrl: json['verificationUrl'] as String,
      userCode: json['userCode'] as String,
      $type: json['type'] as String?,
    );

Map<String, dynamic> _$PluginAuthenticationDeviceCodeChallengeResponseToJson(
  PluginAuthenticationDeviceCodeChallengeResponse instance,
) => <String, dynamic>{
  'verificationUrl': instance.verificationUrl,
  'userCode': instance.userCode,
  'type': instance.$type,
};

PluginAuthenticationBrowserChallengeResponse _$PluginAuthenticationBrowserChallengeResponseFromJson(
  Map json,
) => PluginAuthenticationBrowserChallengeResponse(
  authorizationUrl: json['authorizationUrl'] as String,
  expectedCallbackUrl: json['expectedCallbackUrl'] as String,
  $type: json['type'] as String?,
);

Map<String, dynamic> _$PluginAuthenticationBrowserChallengeResponseToJson(
  PluginAuthenticationBrowserChallengeResponse instance,
) => <String, dynamic>{
  'authorizationUrl': instance.authorizationUrl,
  'expectedCallbackUrl': instance.expectedCallbackUrl,
  'type': instance.$type,
};

PluginAuthenticationPastedCodeChallengeResponse _$PluginAuthenticationPastedCodeChallengeResponseFromJson(Map json) =>
    PluginAuthenticationPastedCodeChallengeResponse(
      authorizationUrl: json['authorizationUrl'] as String,
      $type: json['type'] as String?,
    );

Map<String, dynamic> _$PluginAuthenticationPastedCodeChallengeResponseToJson(
  PluginAuthenticationPastedCodeChallengeResponse instance,
) => <String, dynamic>{
  'authorizationUrl': instance.authorizationUrl,
  'type': instance.$type,
};

PluginAuthenticationLinkChallengeResponse _$PluginAuthenticationLinkChallengeResponseFromJson(
  Map json,
) => PluginAuthenticationLinkChallengeResponse(
  authorizationUrl: json['authorizationUrl'] as String,
  matchingCode: json['matchingCode'] as String?,
  showsHost: json['showsHost'] as bool,
  $type: json['type'] as String?,
);

Map<String, dynamic> _$PluginAuthenticationLinkChallengeResponseToJson(
  PluginAuthenticationLinkChallengeResponse instance,
) => <String, dynamic>{
  'authorizationUrl': instance.authorizationUrl,
  'matchingCode': ?instance.matchingCode,
  'showsHost': instance.showsHost,
  'type': instance.$type,
};

PluginAuthenticationUnknownChallengeResponse _$PluginAuthenticationUnknownChallengeResponseFromJson(
  Map json,
) => PluginAuthenticationUnknownChallengeResponse(
  $type: json['type'] as String?,
);

Map<String, dynamic> _$PluginAuthenticationUnknownChallengeResponseToJson(
  PluginAuthenticationUnknownChallengeResponse instance,
) => <String, dynamic>{'type': instance.$type};

_PluginAuthenticationRedirectRequest _$PluginAuthenticationRedirectRequestFromJson(Map json) =>
    _PluginAuthenticationRedirectRequest(
      redirectUrl: json['redirectUrl'] as String,
    );

Map<String, dynamic> _$PluginAuthenticationRedirectRequestToJson(
  _PluginAuthenticationRedirectRequest instance,
) => <String, dynamic>{'redirectUrl': instance.redirectUrl};

_PluginAuthenticationCodeRequest _$PluginAuthenticationCodeRequestFromJson(
  Map json,
) => _PluginAuthenticationCodeRequest(code: json['code'] as String);

Map<String, dynamic> _$PluginAuthenticationCodeRequestToJson(
  _PluginAuthenticationCodeRequest instance,
) => <String, dynamic>{'code': instance.code};

PluginAuthenticationCompletedProgress _$PluginAuthenticationCompletedProgressFromJson(Map json) =>
    PluginAuthenticationCompletedProgress(
      appliesAfterRestart: json['appliesAfterRestart'] as bool? ?? false,
      $type: json['type'] as String?,
    );

Map<String, dynamic> _$PluginAuthenticationCompletedProgressToJson(
  PluginAuthenticationCompletedProgress instance,
) => <String, dynamic>{
  'appliesAfterRestart': instance.appliesAfterRestart,
  'type': instance.$type,
};

PluginAuthenticationFailedProgress _$PluginAuthenticationFailedProgressFromJson(
  Map json,
) => PluginAuthenticationFailedProgress(
  message: json['message'] as String,
  $type: json['type'] as String?,
);

Map<String, dynamic> _$PluginAuthenticationFailedProgressToJson(
  PluginAuthenticationFailedProgress instance,
) => <String, dynamic>{'message': instance.message, 'type': instance.$type};

PluginAuthenticationCancelledProgress _$PluginAuthenticationCancelledProgressFromJson(Map json) =>
    PluginAuthenticationCancelledProgress($type: json['type'] as String?);

Map<String, dynamic> _$PluginAuthenticationCancelledProgressToJson(
  PluginAuthenticationCancelledProgress instance,
) => <String, dynamic>{'type': instance.$type};

PluginAuthenticationUnknownProgress _$PluginAuthenticationUnknownProgressFromJson(Map json) =>
    PluginAuthenticationUnknownProgress($type: json['type'] as String?);

Map<String, dynamic> _$PluginAuthenticationUnknownProgressToJson(
  PluginAuthenticationUnknownProgress instance,
) => <String, dynamic>{'type': instance.$type};

_PluginManagementResponse _$PluginManagementResponseFromJson(Map json) => _PluginManagementResponse(
  snapshotToken: json['snapshotToken'] as String,
  bridgeId: json['bridgeId'] as String,
  defaultPluginId: json['defaultPluginId'] as String?,
  defaultIdleTimeoutMins: (json['defaultIdleTimeoutMins'] as num).toInt(),
  plugins: (json['plugins'] as List<dynamic>)
      .map(
        (e) => PluginManagementMetadata.fromJson(
          Map<String, dynamic>.from(e as Map),
        ),
      )
      .toList(),
);

Map<String, dynamic> _$PluginManagementResponseToJson(
  _PluginManagementResponse instance,
) => <String, dynamic>{
  'snapshotToken': instance.snapshotToken,
  'bridgeId': instance.bridgeId,
  'defaultPluginId': ?instance.defaultPluginId,
  'defaultIdleTimeoutMins': instance.defaultIdleTimeoutMins,
  'plugins': instance.plugins.map((e) => e.toJson()).toList(),
};

PluginLifecycleEnableRequest _$PluginLifecycleEnableRequestFromJson(Map json) =>
    PluginLifecycleEnableRequest($type: json['type'] as String?);

Map<String, dynamic> _$PluginLifecycleEnableRequestToJson(
  PluginLifecycleEnableRequest instance,
) => <String, dynamic>{'type': instance.$type};

PluginLifecycleDisableRequest _$PluginLifecycleDisableRequestFromJson(
  Map json,
) => PluginLifecycleDisableRequest(
  mode: $enumDecode(_$PluginStopModeEnumMap, json['mode']),
  $type: json['type'] as String?,
);

Map<String, dynamic> _$PluginLifecycleDisableRequestToJson(
  PluginLifecycleDisableRequest instance,
) => <String, dynamic>{
  'mode': _$PluginStopModeEnumMap[instance.mode]!,
  'type': instance.$type,
};

const _$PluginStopModeEnumMap = {
  PluginStopMode.safe: 'safe',
  PluginStopMode.force: 'force',
};

PluginLifecycleRestartRequest _$PluginLifecycleRestartRequestFromJson(
  Map json,
) => PluginLifecycleRestartRequest(
  mode: $enumDecode(_$PluginStopModeEnumMap, json['mode']),
  $type: json['type'] as String?,
);

Map<String, dynamic> _$PluginLifecycleRestartRequestToJson(
  PluginLifecycleRestartRequest instance,
) => <String, dynamic>{
  'mode': _$PluginStopModeEnumMap[instance.mode]!,
  'type': instance.$type,
};

PluginLifecycleRefreshRequest _$PluginLifecycleRefreshRequestFromJson(
  Map json,
) => PluginLifecycleRefreshRequest($type: json['type'] as String?);

Map<String, dynamic> _$PluginLifecycleRefreshRequestToJson(
  PluginLifecycleRefreshRequest instance,
) => <String, dynamic>{'type': instance.$type};

PluginLifecycleInstallRequest _$PluginLifecycleInstallRequestFromJson(
  Map json,
) => PluginLifecycleInstallRequest($type: json['type'] as String?);

Map<String, dynamic> _$PluginLifecycleInstallRequestToJson(
  PluginLifecycleInstallRequest instance,
) => <String, dynamic>{'type': instance.$type};

PluginIdleTimeoutApplyAllRequest _$PluginIdleTimeoutApplyAllRequestFromJson(
  Map json,
) => PluginIdleTimeoutApplyAllRequest(
  idleTimeoutMins: strictIntJsonConverter.fromJson(json['idleTimeoutMins']),
  $type: json['type'] as String?,
);

Map<String, dynamic> _$PluginIdleTimeoutApplyAllRequestToJson(
  PluginIdleTimeoutApplyAllRequest instance,
) => <String, dynamic>{
  'idleTimeoutMins': ?strictIntJsonConverter.toJson(instance.idleTimeoutMins),
  'type': instance.$type,
};

PluginIdleTimeoutSetOverrideRequest _$PluginIdleTimeoutSetOverrideRequestFromJson(Map json) =>
    PluginIdleTimeoutSetOverrideRequest(
      pluginId: json['pluginId'] as String,
      idleTimeoutMins: strictIntJsonConverter.fromJson(json['idleTimeoutMins']),
      $type: json['type'] as String?,
    );

Map<String, dynamic> _$PluginIdleTimeoutSetOverrideRequestToJson(
  PluginIdleTimeoutSetOverrideRequest instance,
) => <String, dynamic>{
  'pluginId': instance.pluginId,
  'idleTimeoutMins': ?strictIntJsonConverter.toJson(instance.idleTimeoutMins),
  'type': instance.$type,
};

PluginIdleTimeoutClearOverrideRequest _$PluginIdleTimeoutClearOverrideRequestFromJson(Map json) =>
    PluginIdleTimeoutClearOverrideRequest(
      pluginId: json['pluginId'] as String,
      $type: json['type'] as String?,
    );

Map<String, dynamic> _$PluginIdleTimeoutClearOverrideRequestToJson(
  PluginIdleTimeoutClearOverrideRequest instance,
) => <String, dynamic>{'pluginId': instance.pluginId, 'type': instance.$type};

_PluginLifecycleConflict _$PluginLifecycleConflictFromJson(Map json) => _PluginLifecycleConflict(
  pluginId: json['pluginId'] as String,
  reasons: (json['reasons'] as List<dynamic>)
      .map(
        (e) => $enumDecode(
          _$PluginLifecycleConflictReasonEnumMap,
          e,
          unknownValue: PluginLifecycleConflictReason.unknown,
        ),
      )
      .toList(),
  current: PluginManagementMetadata.fromJson(
    Map<String, dynamic>.from(json['current'] as Map),
  ),
);

Map<String, dynamic> _$PluginLifecycleConflictToJson(
  _PluginLifecycleConflict instance,
) => <String, dynamic>{
  'pluginId': instance.pluginId,
  'reasons': instance.reasons.map((e) => _$PluginLifecycleConflictReasonEnumMap[e]!).toList(),
  'current': instance.current.toJson(),
};

const _$PluginLifecycleConflictReasonEnumMap = {
  PluginLifecycleConflictReason.inFlight: 'inFlight',
  PluginLifecycleConflictReason.busy: 'busy',
  PluginLifecycleConflictReason.workStateUnknown: 'workStateUnknown',
  PluginLifecycleConflictReason.transitioning: 'transitioning',
  PluginLifecycleConflictReason.updating: 'updating',
  PluginLifecycleConflictReason.notEnabled: 'notEnabled',
  PluginLifecycleConflictReason.unsupported: 'unsupported',
  PluginLifecycleConflictReason.unknown: 'unknown',
};

_PluginAuthenticationConflict _$PluginAuthenticationConflictFromJson(
  Map json,
) => _PluginAuthenticationConflict(
  pluginId: json['pluginId'] as String,
  reasons: (json['reasons'] as List<dynamic>)
      .map(
        (e) => $enumDecode(
          _$PluginAuthenticationConflictReasonEnumMap,
          e,
          unknownValue: PluginAuthenticationConflictReason.unknown,
        ),
      )
      .toList(),
  current: PluginManagementMetadata.fromJson(
    Map<String, dynamic>.from(json['current'] as Map),
  ),
);

Map<String, dynamic> _$PluginAuthenticationConflictToJson(
  _PluginAuthenticationConflict instance,
) => <String, dynamic>{
  'pluginId': instance.pluginId,
  'reasons': instance.reasons.map((e) => _$PluginAuthenticationConflictReasonEnumMap[e]!).toList(),
  'current': instance.current.toJson(),
};

const _$PluginAuthenticationConflictReasonEnumMap = {
  PluginAuthenticationConflictReason.inFlight: 'inFlight',
  PluginAuthenticationConflictReason.updating: 'updating',
  PluginAuthenticationConflictReason.setupNotRequired: 'setupNotRequired',
  PluginAuthenticationConflictReason.unsupported: 'unsupported',
  PluginAuthenticationConflictReason.noActive: 'noActive',
  PluginAuthenticationConflictReason.wrongKind: 'wrongKind',
  PluginAuthenticationConflictReason.alreadySubmitted: 'alreadySubmitted',
  PluginAuthenticationConflictReason.setupNotReady: 'setupNotReady',
  PluginAuthenticationConflictReason.unknown: 'unknown',
};
