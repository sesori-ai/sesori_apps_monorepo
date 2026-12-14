// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'messages.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

RelayRequest _$RelayRequestFromJson(Map json) => RelayRequest(
  id: json['id'] as String,
  method: json['method'] as String,
  path: json['path'] as String,
  headers: Map<String, String>.from(json['headers'] as Map),
  body: json['body'] as String?,
  acceptsDeflatedResponse: json['acceptsDeflatedResponse'] as bool? ?? false,
  $type: json['type'] as String?,
);

Map<String, dynamic> _$RelayRequestToJson(RelayRequest instance) =>
    <String, dynamic>{
      'id': instance.id,
      'method': instance.method,
      'path': instance.path,
      'headers': instance.headers,
      'body': ?instance.body,
      'acceptsDeflatedResponse': instance.acceptsDeflatedResponse,
      'type': instance.$type,
    };

RelayResponse _$RelayResponseFromJson(Map json) => RelayResponse(
  id: json['id'] as String,
  status: (json['status'] as num).toInt(),
  headers: Map<String, String>.from(json['headers'] as Map),
  body: json['body'] as String?,
  $type: json['type'] as String?,
);

Map<String, dynamic> _$RelayResponseToJson(RelayResponse instance) =>
    <String, dynamic>{
      'id': instance.id,
      'status': instance.status,
      'headers': instance.headers,
      'body': ?instance.body,
      'type': instance.$type,
    };

RelaySseEvent _$RelaySseEventFromJson(Map json) =>
    RelaySseEvent(data: json['data'] as String, $type: json['type'] as String?);

Map<String, dynamic> _$RelaySseEventToJson(RelaySseEvent instance) =>
    <String, dynamic>{'data': instance.data, 'type': instance.$type};

RelaySseSubscribe _$RelaySseSubscribeFromJson(Map json) => RelaySseSubscribe(
  path: json['path'] as String,
  attachmentDelivery:
      $enumDecodeNullable(
        _$MessageAttachmentDeliveryEnumMap,
        json['attachmentDelivery'],
      ) ??
      MessageAttachmentDelivery.inline,
  acceptsDeflatedEvents: json['acceptsDeflatedEvents'] as bool? ?? false,
  $type: json['type'] as String?,
);

Map<String, dynamic> _$RelaySseSubscribeToJson(RelaySseSubscribe instance) =>
    <String, dynamic>{
      'path': instance.path,
      'attachmentDelivery':
          _$MessageAttachmentDeliveryEnumMap[instance.attachmentDelivery]!,
      'acceptsDeflatedEvents': instance.acceptsDeflatedEvents,
      'type': instance.$type,
    };

const _$MessageAttachmentDeliveryEnumMap = {
  MessageAttachmentDelivery.inline: 'inline',
  MessageAttachmentDelivery.storedReference: 'storedReference',
};

RelaySseUnsubscribe _$RelaySseUnsubscribeFromJson(Map json) =>
    RelaySseUnsubscribe($type: json['type'] as String?);

Map<String, dynamic> _$RelaySseUnsubscribeToJson(
  RelaySseUnsubscribe instance,
) => <String, dynamic>{'type': instance.$type};

RelaySessionView _$RelaySessionViewFromJson(Map json) => RelaySessionView(
  sessionId: json['sessionId'] as String?,
  $type: json['type'] as String?,
);

Map<String, dynamic> _$RelaySessionViewToJson(RelaySessionView instance) =>
    <String, dynamic>{'sessionId': ?instance.sessionId, 'type': instance.$type};

RelayProjectView _$RelayProjectViewFromJson(Map json) => RelayProjectView(
  projectId: json['projectId'] as String?,
  $type: json['type'] as String?,
);

Map<String, dynamic> _$RelayProjectViewToJson(RelayProjectView instance) =>
    <String, dynamic>{'projectId': ?instance.projectId, 'type': instance.$type};

RelayKeyExchange _$RelayKeyExchangeFromJson(Map json) => RelayKeyExchange(
  publicKey: json['publicKey'] as String,
  deviceKey: json['deviceKey'] as String?,
  signature: json['signature'] as String?,
  $type: json['type'] as String?,
);

Map<String, dynamic> _$RelayKeyExchangeToJson(RelayKeyExchange instance) =>
    <String, dynamic>{
      'publicKey': instance.publicKey,
      'deviceKey': ?instance.deviceKey,
      'signature': ?instance.signature,
      'type': instance.$type,
    };

RelayReady _$RelayReadyFromJson(Map json) => RelayReady(
  publicKey: json['publicKey'] as String,
  roomKey: json['roomKey'] as String,
  bridgeId: json['bridgeId'] as String?,
  identityKey: json['identityKey'] as String?,
  signature: json['signature'] as String?,
  $type: json['type'] as String?,
);

Map<String, dynamic> _$RelayReadyToJson(RelayReady instance) =>
    <String, dynamic>{
      'publicKey': instance.publicKey,
      'roomKey': instance.roomKey,
      'bridgeId': ?instance.bridgeId,
      'identityKey': ?instance.identityKey,
      'signature': ?instance.signature,
      'type': instance.$type,
    };

RelayKeyExchangeRejected _$RelayKeyExchangeRejectedFromJson(Map json) =>
    RelayKeyExchangeRejected(
      reason: $enumDecode(
        _$KeyExchangeRejectedReasonEnumMap,
        json['reason'],
        unknownValue: KeyExchangeRejectedReason.unknown,
      ),
      $type: json['type'] as String?,
    );

Map<String, dynamic> _$RelayKeyExchangeRejectedToJson(
  RelayKeyExchangeRejected instance,
) => <String, dynamic>{
  'reason': _$KeyExchangeRejectedReasonEnumMap[instance.reason]!,
  'type': instance.$type,
};

const _$KeyExchangeRejectedReasonEnumMap = {
  KeyExchangeRejectedReason.invalidSignature: 'invalid_signature',
  KeyExchangeRejectedReason.unknownDeviceKey: 'unknown_device_key',
  KeyExchangeRejectedReason.legacyClientRefused: 'legacy_client_refused',
  KeyExchangeRejectedReason.directoryUnavailable: 'directory_unavailable',
  KeyExchangeRejectedReason.unknown: 'unknown',
};

RelayResume _$RelayResumeFromJson(Map json) =>
    RelayResume($type: json['type'] as String?);

Map<String, dynamic> _$RelayResumeToJson(RelayResume instance) =>
    <String, dynamic>{'type': instance.$type};

RelayResumeAck _$RelayResumeAckFromJson(Map json) =>
    RelayResumeAck($type: json['type'] as String?);

Map<String, dynamic> _$RelayResumeAckToJson(RelayResumeAck instance) =>
    <String, dynamic>{'type': instance.$type};

RelayRekeyRequired _$RelayRekeyRequiredFromJson(Map json) =>
    RelayRekeyRequired($type: json['type'] as String?);

Map<String, dynamic> _$RelayRekeyRequiredToJson(RelayRekeyRequired instance) =>
    <String, dynamic>{'type': instance.$type};

RelayBridgeConnectionNotificationPolicy
_$RelayBridgeConnectionNotificationPolicyFromJson(Map json) =>
    RelayBridgeConnectionNotificationPolicy(
      policy: $enumDecode(
        _$BridgeConnectionNotificationPolicyEnumMap,
        json['policy'],
      ),
      $type: json['type'] as String?,
    );

Map<String, dynamic> _$RelayBridgeConnectionNotificationPolicyToJson(
  RelayBridgeConnectionNotificationPolicy instance,
) => <String, dynamic>{
  'policy': _$BridgeConnectionNotificationPolicyEnumMap[instance.policy]!,
  'type': instance.$type,
};

const _$BridgeConnectionNotificationPolicyEnumMap = {
  BridgeConnectionNotificationPolicy.normal: 'normal',
  BridgeConnectionNotificationPolicy.suppress: 'suppress',
  BridgeConnectionNotificationPolicy.conservative: 'conservative',
};

RelayBridgeConnectionObserved _$RelayBridgeConnectionObservedFromJson(
  Map json,
) => RelayBridgeConnectionObserved(
  deviceId: json['deviceId'] as String,
  $type: json['type'] as String?,
);

Map<String, dynamic> _$RelayBridgeConnectionObservedToJson(
  RelayBridgeConnectionObserved instance,
) => <String, dynamic>{'deviceId': instance.deviceId, 'type': instance.$type};

AuthRelayMessage _$AuthRelayMessageFromJson(Map json) => AuthRelayMessage(
  token: json['token'] as String,
  role: json['role'] as String,
  bridgeId: json['bridgeId'] as String?,
  connectionNotificationPolicy: $enumDecodeNullable(
    _$BridgeConnectionNotificationPolicyEnumMap,
    json['connectionNotificationPolicy'],
  ),
  $type: json['type'] as String?,
);

Map<String, dynamic> _$AuthRelayMessageToJson(AuthRelayMessage instance) =>
    <String, dynamic>{
      'token': instance.token,
      'role': instance.role,
      'bridgeId': ?instance.bridgeId,
      'connectionNotificationPolicy':
          ?_$BridgeConnectionNotificationPolicyEnumMap[instance
              .connectionNotificationPolicy],
      'type': instance.$type,
    };

BridgeConnectedMessage _$BridgeConnectedMessageFromJson(Map json) =>
    BridgeConnectedMessage(
      bridgeId: json['bridgeId'] as String?,
      $type: json['type'] as String?,
    );

Map<String, dynamic> _$BridgeConnectedMessageToJson(
  BridgeConnectedMessage instance,
) => <String, dynamic>{'bridgeId': ?instance.bridgeId, 'type': instance.$type};

BridgeDisconnectedMessage _$BridgeDisconnectedMessageFromJson(Map json) =>
    BridgeDisconnectedMessage(
      bridgeId: json['bridgeId'] as String?,
      $type: json['type'] as String?,
    );

Map<String, dynamic> _$BridgeDisconnectedMessageToJson(
  BridgeDisconnectedMessage instance,
) => <String, dynamic>{'bridgeId': ?instance.bridgeId, 'type': instance.$type};

BridgePresenceMessage _$BridgePresenceMessageFromJson(Map json) =>
    BridgePresenceMessage(
      bridgeId: json['bridgeId'] as String,
      online: json['online'] as bool,
      $type: json['type'] as String?,
    );

Map<String, dynamic> _$BridgePresenceMessageToJson(
  BridgePresenceMessage instance,
) => <String, dynamic>{
  'bridgeId': instance.bridgeId,
  'online': instance.online,
  'type': instance.$type,
};

UnknownRelayNoticeMessage _$UnknownRelayNoticeMessageFromJson(Map json) =>
    UnknownRelayNoticeMessage($type: json['type'] as String?);

Map<String, dynamic> _$UnknownRelayNoticeMessageToJson(
  UnknownRelayNoticeMessage instance,
) => <String, dynamic>{'type': instance.$type};

PhoneConnectedMessage _$PhoneConnectedMessageFromJson(Map json) =>
    PhoneConnectedMessage(
      connId: (json['connId'] as num).toInt(),
      $type: json['type'] as String?,
    );

Map<String, dynamic> _$PhoneConnectedMessageToJson(
  PhoneConnectedMessage instance,
) => <String, dynamic>{'connId': instance.connId, 'type': instance.$type};

PhoneDisconnectedMessage _$PhoneDisconnectedMessageFromJson(Map json) =>
    PhoneDisconnectedMessage(
      connId: (json['connId'] as num).toInt(),
      $type: json['type'] as String?,
    );

Map<String, dynamic> _$PhoneDisconnectedMessageToJson(
  PhoneDisconnectedMessage instance,
) => <String, dynamic>{'connId': instance.connId, 'type': instance.$type};

UnknownRelayControlMessage _$UnknownRelayControlMessageFromJson(Map json) =>
    UnknownRelayControlMessage($type: json['type'] as String?);

Map<String, dynamic> _$UnknownRelayControlMessageToJson(
  UnknownRelayControlMessage instance,
) => <String, dynamic>{'type': instance.$type};
