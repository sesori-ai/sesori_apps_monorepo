// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'omnio_interaction_response.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_OmnioInteractionResponse _$OmnioInteractionResponseFromJson(Map json) =>
    _OmnioInteractionResponse(
      interactionId: json['interactionId'] as String,
      webrtcUrl: json['webrtcUrl'] as String,
      iceServers: (json['iceServers'] as List<dynamic>)
          .map(
            (e) => OmnioIceServer.fromJson(Map<String, dynamic>.from(e as Map)),
          )
          .toList(),
      tempApiKey: json['tempApiKey'] as String,
      expiresAt: DateTime.parse(json['expiresAt'] as String),
    );

Map<String, dynamic> _$OmnioInteractionResponseToJson(
  _OmnioInteractionResponse instance,
) => <String, dynamic>{
  'interactionId': instance.interactionId,
  'webrtcUrl': instance.webrtcUrl,
  'iceServers': instance.iceServers.map((e) => e.toJson()).toList(),
  'tempApiKey': instance.tempApiKey,
  'expiresAt': instance.expiresAt.toIso8601String(),
};

_OmnioIceServer _$OmnioIceServerFromJson(Map json) => _OmnioIceServer(
  urls: (json['urls'] as List<dynamic>).map((e) => e as String).toList(),
  username: json['username'] as String?,
  credential: json['credential'] as String?,
);

Map<String, dynamic> _$OmnioIceServerToJson(_OmnioIceServer instance) =>
    <String, dynamic>{
      'urls': instance.urls,
      'username': ?instance.username,
      'credential': ?instance.credential,
    };
