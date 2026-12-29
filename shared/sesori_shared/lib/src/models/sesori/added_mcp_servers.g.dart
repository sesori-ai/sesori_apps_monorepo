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
