// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'added_mcp_servers.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_AddedMcpServerList _$AddedMcpServerListFromJson(Map json) =>
    _AddedMcpServerList(
      servers: (json['servers'] as List<dynamic>)
          .map(
            (e) => AddedMcpServerSummary.fromJson(
              Map<String, dynamic>.from(e as Map),
            ),
          )
          .toList(),
    );

Map<String, dynamic> _$AddedMcpServerListToJson(_AddedMcpServerList instance) =>
    <String, dynamic>{
      'servers': instance.servers.map((e) => e.toJson()).toList(),
    };

_AddedMcpServerSummary _$AddedMcpServerSummaryFromJson(Map json) =>
    _AddedMcpServerSummary(
      id: json['id'] as String,
      name: json['name'] as String,
      signIn: $enumDecode(
        _$AddedMcpServerSignInEnumMap,
        json['signIn'],
        unknownValue: AddedMcpServerSignIn.unknown,
      ),
      status: $enumDecode(
        _$AddedMcpServerStatusEnumMap,
        json['status'],
        unknownValue: AddedMcpServerStatus.unknown,
      ),
      users: $enumDecode(
        _$AddedMcpServerUsersEnumMap,
        json['users'],
        unknownValue: AddedMcpServerUsers.unknown,
      ),
      toolCount: (json['toolCount'] as num?)?.toInt(),
    );

Map<String, dynamic> _$AddedMcpServerSummaryToJson(
  _AddedMcpServerSummary instance,
) => <String, dynamic>{
  'id': instance.id,
  'name': instance.name,
  'signIn': _$AddedMcpServerSignInEnumMap[instance.signIn]!,
  'status': _$AddedMcpServerStatusEnumMap[instance.status]!,
  'users': _$AddedMcpServerUsersEnumMap[instance.users]!,
  'toolCount': ?instance.toolCount,
};

const _$AddedMcpServerSignInEnumMap = {
  AddedMcpServerSignIn.none: 'none',
  AddedMcpServerSignIn.key: 'key',
  AddedMcpServerSignIn.browser: 'browser',
  AddedMcpServerSignIn.unknown: 'unknown',
};

const _$AddedMcpServerStatusEnumMap = {
  AddedMcpServerStatus.ready: 'ready',
  AddedMcpServerStatus.signInNeeded: 'signInNeeded',
  AddedMcpServerStatus.unknown: 'unknown',
};

const _$AddedMcpServerUsersEnumMap = {
  AddedMcpServerUsers.all: 'all',
  AddedMcpServerUsers.some: 'some',
  AddedMcpServerUsers.none: 'none',
  AddedMcpServerUsers.unknown: 'unknown',
};

_AddAddedMcpServerRequest _$AddAddedMcpServerRequestFromJson(Map json) =>
    _AddAddedMcpServerRequest(
      attemptId: json['attemptId'] as String,
      profileId: json['profileId'] as String,
      name: json['name'] as String,
      address: json['address'] as String,
      key: json['key'] as String?,
    );

Map<String, dynamic> _$AddAddedMcpServerRequestToJson(
  _AddAddedMcpServerRequest instance,
) => <String, dynamic>{
  'attemptId': instance.attemptId,
  'profileId': instance.profileId,
  'name': instance.name,
  'address': instance.address,
  'key': ?instance.key,
};

AddAddedMcpServerUnknown _$AddAddedMcpServerUnknownFromJson(Map json) =>
    AddAddedMcpServerUnknown($type: json['type'] as String?);

Map<String, dynamic> _$AddAddedMcpServerUnknownToJson(
  AddAddedMcpServerUnknown instance,
) => <String, dynamic>{'type': instance.$type};

AddAddedMcpServerAdded _$AddAddedMcpServerAddedFromJson(Map json) =>
    AddAddedMcpServerAdded(
      server: AddedMcpServerSummary.fromJson(
        Map<String, dynamic>.from(json['server'] as Map),
      ),
      $type: json['type'] as String?,
    );

Map<String, dynamic> _$AddAddedMcpServerAddedToJson(
  AddAddedMcpServerAdded instance,
) => <String, dynamic>{
  'server': instance.server.toJson(),
  'type': instance.$type,
};

AddAddedMcpServerNotAdded _$AddAddedMcpServerNotAddedFromJson(Map json) =>
    AddAddedMcpServerNotAdded(
      problem: $enumDecode(
        _$AddedMcpServerProblemEnumMap,
        json['problem'],
        unknownValue: AddedMcpServerProblem.unknown,
      ),
      $type: json['type'] as String?,
    );

Map<String, dynamic> _$AddAddedMcpServerNotAddedToJson(
  AddAddedMcpServerNotAdded instance,
) => <String, dynamic>{
  'problem': _$AddedMcpServerProblemEnumMap[instance.problem]!,
  'type': instance.$type,
};

const _$AddedMcpServerProblemEnumMap = {
  AddedMcpServerProblem.invalidName: 'invalidName',
  AddedMcpServerProblem.nameTaken: 'nameTaken',
  AddedMcpServerProblem.invalidAddress: 'invalidAddress',
  AddedMcpServerProblem.invalidKey: 'invalidKey',
  AddedMcpServerProblem.keyTooLong: 'keyTooLong',
  AddedMcpServerProblem.noSecretStore: 'noSecretStore',
  AddedMcpServerProblem.keyRefused: 'keyRefused',
  AddedMcpServerProblem.keyNeeded: 'keyNeeded',
  AddedMcpServerProblem.accessRefused: 'accessRefused',
  AddedMcpServerProblem.unreachable: 'unreachable',
  AddedMcpServerProblem.timeout: 'timeout',
  AddedMcpServerProblem.redirect: 'redirect',
  AddedMcpServerProblem.notAnMcpServer: 'notAnMcpServer',
  AddedMcpServerProblem.serverError: 'serverError',
  AddedMcpServerProblem.tooLarge: 'tooLarge',
  AddedMcpServerProblem.compressed: 'compressed',
  AddedMcpServerProblem.cancelled: 'cancelled',
  AddedMcpServerProblem.browserSignInUnavailable: 'browserSignInUnavailable',
  AddedMcpServerProblem.signInAddressRefused: 'signInAddressRefused',
  AddedMcpServerProblem.signInDeclined: 'signInDeclined',
  AddedMcpServerProblem.signInExpired: 'signInExpired',
  AddedMcpServerProblem.signInReturnRefused: 'signInReturnRefused',
  AddedMcpServerProblem.signInRefused: 'signInRefused',
  AddedMcpServerProblem.signInTooLong: 'signInTooLong',
  AddedMcpServerProblem.serverChanged: 'serverChanged',
  AddedMcpServerProblem.setupClosed: 'setupClosed',
  AddedMcpServerProblem.unknown: 'unknown',
};

_CancelAddedMcpServerAddRequest _$CancelAddedMcpServerAddRequestFromJson(
  Map json,
) => _CancelAddedMcpServerAddRequest(attemptId: json['attemptId'] as String);

Map<String, dynamic> _$CancelAddedMcpServerAddRequestToJson(
  _CancelAddedMcpServerAddRequest instance,
) => <String, dynamic>{'attemptId': instance.attemptId};

_RemoveAddedMcpServerRequest _$RemoveAddedMcpServerRequestFromJson(Map json) =>
    _RemoveAddedMcpServerRequest(serverId: json['serverId'] as String);

Map<String, dynamic> _$RemoveAddedMcpServerRequestToJson(
  _RemoveAddedMcpServerRequest instance,
) => <String, dynamic>{'serverId': instance.serverId};

_StartAddedMcpSignInRequest _$StartAddedMcpSignInRequestFromJson(Map json) =>
    _StartAddedMcpSignInRequest(
      attemptId: json['attemptId'] as String,
      target: AddedMcpSignInTarget.fromJson(
        Map<String, dynamic>.from(json['target'] as Map),
      ),
    );

Map<String, dynamic> _$StartAddedMcpSignInRequestToJson(
  _StartAddedMcpSignInRequest instance,
) => <String, dynamic>{
  'attemptId': instance.attemptId,
  'target': instance.target.toJson(),
};

AddedMcpSignInTargetUnknown _$AddedMcpSignInTargetUnknownFromJson(Map json) =>
    AddedMcpSignInTargetUnknown($type: json['type'] as String?);

Map<String, dynamic> _$AddedMcpSignInTargetUnknownToJson(
  AddedMcpSignInTargetUnknown instance,
) => <String, dynamic>{'type': instance.$type};

AddedMcpSignInNewServer _$AddedMcpSignInNewServerFromJson(Map json) =>
    AddedMcpSignInNewServer(
      profileId: json['profileId'] as String,
      name: json['name'] as String,
      address: json['address'] as String,
      $type: json['type'] as String?,
    );

Map<String, dynamic> _$AddedMcpSignInNewServerToJson(
  AddedMcpSignInNewServer instance,
) => <String, dynamic>{
  'profileId': instance.profileId,
  'name': instance.name,
  'address': instance.address,
  'type': instance.$type,
};

AddedMcpSignInAddedServer _$AddedMcpSignInAddedServerFromJson(Map json) =>
    AddedMcpSignInAddedServer(
      serverId: json['serverId'] as String,
      $type: json['type'] as String?,
    );

Map<String, dynamic> _$AddedMcpSignInAddedServerToJson(
  AddedMcpSignInAddedServer instance,
) => <String, dynamic>{'serverId': instance.serverId, 'type': instance.$type};

AddedMcpSignInSetupRequest _$AddedMcpSignInSetupRequestFromJson(Map json) =>
    AddedMcpSignInSetupRequest(
      todoId: json['todoId'] as String,
      note: json['note'] as String?,
      $type: json['type'] as String?,
    );

Map<String, dynamic> _$AddedMcpSignInSetupRequestToJson(
  AddedMcpSignInSetupRequest instance,
) => <String, dynamic>{
  'todoId': instance.todoId,
  'note': ?instance.note,
  'type': instance.$type,
};

StartAddedMcpSignInUnknown _$StartAddedMcpSignInUnknownFromJson(Map json) =>
    StartAddedMcpSignInUnknown($type: json['type'] as String?);

Map<String, dynamic> _$StartAddedMcpSignInUnknownToJson(
  StartAddedMcpSignInUnknown instance,
) => <String, dynamic>{'type': instance.$type};

StartAddedMcpSignInStarted _$StartAddedMcpSignInStartedFromJson(Map json) =>
    StartAddedMcpSignInStarted(
      serverHost: json['serverHost'] as String,
      authorizationUrl: json['authorizationUrl'] as String,
      expectedCallbackUrl: json['expectedCallbackUrl'] as String,
      $type: json['type'] as String?,
    );

Map<String, dynamic> _$StartAddedMcpSignInStartedToJson(
  StartAddedMcpSignInStarted instance,
) => <String, dynamic>{
  'serverHost': instance.serverHost,
  'authorizationUrl': instance.authorizationUrl,
  'expectedCallbackUrl': instance.expectedCallbackUrl,
  'type': instance.$type,
};

StartAddedMcpSignInNotStarted _$StartAddedMcpSignInNotStartedFromJson(
  Map json,
) => StartAddedMcpSignInNotStarted(
  problem: $enumDecode(
    _$AddedMcpServerProblemEnumMap,
    json['problem'],
    unknownValue: AddedMcpServerProblem.unknown,
  ),
  $type: json['type'] as String?,
);

Map<String, dynamic> _$StartAddedMcpSignInNotStartedToJson(
  StartAddedMcpSignInNotStarted instance,
) => <String, dynamic>{
  'problem': _$AddedMcpServerProblemEnumMap[instance.problem]!,
  'type': instance.$type,
};

_FinishAddedMcpSignInRequest _$FinishAddedMcpSignInRequestFromJson(Map json) =>
    _FinishAddedMcpSignInRequest(
      attemptId: json['attemptId'] as String,
      callbackUrl: json['callbackUrl'] as String,
    );

Map<String, dynamic> _$FinishAddedMcpSignInRequestToJson(
  _FinishAddedMcpSignInRequest instance,
) => <String, dynamic>{
  'attemptId': instance.attemptId,
  'callbackUrl': instance.callbackUrl,
};

FinishAddedMcpSignInUnknown _$FinishAddedMcpSignInUnknownFromJson(Map json) =>
    FinishAddedMcpSignInUnknown($type: json['type'] as String?);

Map<String, dynamic> _$FinishAddedMcpSignInUnknownToJson(
  FinishAddedMcpSignInUnknown instance,
) => <String, dynamic>{'type': instance.$type};

FinishAddedMcpSignInSignedIn _$FinishAddedMcpSignInSignedInFromJson(Map json) =>
    FinishAddedMcpSignInSignedIn(
      server: AddedMcpServerSummary.fromJson(
        Map<String, dynamic>.from(json['server'] as Map),
      ),
      $type: json['type'] as String?,
    );

Map<String, dynamic> _$FinishAddedMcpSignInSignedInToJson(
  FinishAddedMcpSignInSignedIn instance,
) => <String, dynamic>{
  'server': instance.server.toJson(),
  'type': instance.$type,
};

FinishAddedMcpSignInNotSignedIn _$FinishAddedMcpSignInNotSignedInFromJson(
  Map json,
) => FinishAddedMcpSignInNotSignedIn(
  problem: $enumDecode(
    _$AddedMcpServerProblemEnumMap,
    json['problem'],
    unknownValue: AddedMcpServerProblem.unknown,
  ),
  $type: json['type'] as String?,
);

Map<String, dynamic> _$FinishAddedMcpSignInNotSignedInToJson(
  FinishAddedMcpSignInNotSignedIn instance,
) => <String, dynamic>{
  'problem': _$AddedMcpServerProblemEnumMap[instance.problem]!,
  'type': instance.$type,
};

_CancelAddedMcpSignInRequest _$CancelAddedMcpSignInRequestFromJson(Map json) =>
    _CancelAddedMcpSignInRequest(attemptId: json['attemptId'] as String);

Map<String, dynamic> _$CancelAddedMcpSignInRequestToJson(
  _CancelAddedMcpSignInRequest instance,
) => <String, dynamic>{'attemptId': instance.attemptId};
