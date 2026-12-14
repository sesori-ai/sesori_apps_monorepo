import "package:freezed_annotation/freezed_annotation.dart";

import "../models/sesori/message_part.dart";

part "messages.freezed.dart";
part "messages.g.dart";

enum BridgeConnectionNotificationPolicy() {
  normal,
  suppress,
  conservative,
}

/// Why a bridge refused a `key_exchange` ([RelayKeyExchangeRejected]).
@JsonEnum(fieldRename: FieldRename.snake)
enum KeyExchangeRejectedReason() {
  /// The v2 signature does not verify against the device key.
  invalidSignature,

  /// The device key is not in the account's device-key directory.
  unknownDeviceKey,

  /// The account refuses the unsigned legacy exchange.
  legacyClientRefused,

  /// The bridge could not fetch the account's device-key directory.
  directoryUnavailable,

  /// A reason a newer bridge sends that this app does not know yet.
  unknown,
}

@Freezed(unionKey: "type", unionValueCase: FreezedUnionCase.snake)
sealed class RelayMessage with _$RelayMessage {
  @FreezedUnionValue("request")
  const factory request({
    required String id,
    required String method,
    required String path,
    required Map<String, String> headers,
    required String? body,
    // COMPATIBILITY 2026-10-07 (v1.9.1): Released apps omit this field and read only plain responses, so absence means plain. Make it required once every supported app sends it.
    @Default(false) bool acceptsDeflatedResponse,
  }) = RelayRequest;

  @FreezedUnionValue("response")
  const factory response({
    required String id,
    required int status,
    required Map<String, String> headers,
    required String? body,
  }) = RelayResponse;

  @FreezedUnionValue("sse_event")
  const factory sseEvent({required String data}) = RelaySseEvent;

  @FreezedUnionValue("sse_subscribe")
  const factory sseSubscribe({
    required String path,
    // COMPATIBILITY 2026-08-10 (v1.8.0): Apps predating stored transcript images omit attachmentDelivery and require inline payloads. Remove @Default after the minimum supported app sends this field.
    @Default(MessageAttachmentDelivery.inline) MessageAttachmentDelivery attachmentDelivery,
    // COMPATIBILITY 2026-12-11 (v2.0.0): Released apps omit this field and read only plain events, so absence means plain. Make it required once every supported app sends it.
    @Default(false) bool acceptsDeflatedEvents,
  }) = RelaySseSubscribe;

  @FreezedUnionValue("sse_unsubscribe")
  const factory sseUnsubscribe() = RelaySseUnsubscribe;

  /// Connection-scoped declaration of which session the phone is currently
  /// viewing (the session detail screen). [sessionId] is null when the phone
  /// is not viewing any session. Fire-and-forget control message (no response),
  /// analogous to [RelaySseSubscribe]; the bridge tracks it per-connection and
  /// auto-releases it on disconnect.
  @FreezedUnionValue("session_view")
  const factory sessionView({required String? sessionId}) = RelaySessionView;

  /// Connection-scoped declaration of which project the phone is currently
  /// viewing. [projectId] is null when the phone is not viewing any project.
  /// This is a fire-and-forget control message with no response.
  // COMPATIBILITY 2026-10-25 (v1.10.0): Apps older than v1.10.1 still send project_view, and it no longer has any
  // effect. Remove once public apps older than v1.10.1 are unsupported.
  @FreezedUnionValue("project_view")
  const factory projectView({required String? projectId}) = RelayProjectView;

  /// Phone → bridge, plaintext. [publicKey] is the phone's ephemeral X25519
  /// key E_p (base64url, no padding). A v2 exchange adds the phone's Ed25519
  /// device key I_p as [deviceKey] and [signature] over
  /// `RelayCryptoService.phoneKeyExchangeTranscript`, both standard base64.
  @FreezedUnionValue("key_exchange")
  const factory keyExchange({
    required String publicKey,
    // COMPATIBILITY 2026-12-14 (v2.0.0): v1.16 apps send the unsigned legacy exchange and omit deviceKey and
    // signature. Make both required once the legacy handshake is removed.
    required String? deviceKey,
    required String? signature,
  }) = RelayKeyExchange;

  /// Bridge → phone, encrypted to the exchange key. [publicKey] is the bridge's
  /// ephemeral X25519 key E_b and [roomKey] the run's room key. A v2 reply adds
  /// [bridgeId], the bridge's Ed25519 identity key I_b as [identityKey], and
  /// [signature] over `RelayCryptoService.bridgeReadyTranscript`, the last two
  /// as standard base64.
  @FreezedUnionValue("ready")
  const factory ready({
    required String publicKey,
    required String roomKey,
    // COMPATIBILITY 2026-12-14 (v2.0.0): v1.16 bridges send an unsigned ready and omit bridgeId, identityKey and
    // signature. Make all three required once the legacy handshake is removed.
    required String? bridgeId,
    required String? identityKey,
    required String? signature,
  }) = RelayReady;

  /// Bridge → phone, plaintext: the bridge refused a `key_exchange` and sent
  /// no room key.
  @FreezedUnionValue("key_exchange_rejected")
  const factory keyExchangeRejected({
    @JsonKey(unknownEnumValue: KeyExchangeRejectedReason.unknown) required KeyExchangeRejectedReason reason,
  }) = RelayKeyExchangeRejected;

  @FreezedUnionValue("resume")
  const factory resume() = RelayResume;

  @FreezedUnionValue("resume_ack")
  const factory resumeAck() = RelayResumeAck;

  @FreezedUnionValue("rekey_required")
  const factory rekeyRequired() = RelayRekeyRequired;

  @FreezedUnionValue("bridge_connection_notification_policy")
  const factory bridgeConnectionNotificationPolicy({
    required BridgeConnectionNotificationPolicy policy,
  }) = RelayBridgeConnectionNotificationPolicy;

  @FreezedUnionValue("bridge_connection_observed")
  const factory bridgeConnectionObserved({required String deviceId}) = RelayBridgeConnectionObserved;

  @FreezedUnionValue("auth")
  const factory auth({
    required String token,
    required String role,
    required String? bridgeId,
    // COMPATIBILITY 2026-09-12 (v1.8.4): Released peers omit this advisory field; omission keeps conservative notification debounce. Remove nullability after every supported peer sends it.
    required BridgeConnectionNotificationPolicy? connectionNotificationPolicy,
  }) = AuthRelayMessage;

  factory fromJson(Map<String, dynamic> json) => _$RelayMessageFromJson(json);
}

/// Plaintext control notices the relay itself sends to a phone as text frames.
/// Unlike [RelayMessage] they are not end-to-end encrypted.
@Freezed(unionKey: "type", unionValueCase: FreezedUnionCase.snake, fallbackUnion: "unknown")
sealed class RelayNoticeMessage with _$RelayNoticeMessage {
  /// The phone's target bridge came online, or the phone moved to another
  /// bridge. Older relays omit [bridgeId].
  @FreezedUnionValue("bridge_connected")
  const factory bridgeConnected({required String? bridgeId}) = BridgeConnectedMessage;

  /// The phone has no target bridge. [bridgeId] names the bridge it lost when
  /// the relay knows one; older relays omit it.
  @FreezedUnionValue("bridge_disconnected")
  const factory bridgeDisconnected({required String? bridgeId}) = BridgeDisconnectedMessage;

  /// One of the account's bridges connected or disconnected, whatever the
  /// phone's own target.
  @FreezedUnionValue("bridge_presence")
  const factory bridgePresence({required String bridgeId, required bool online}) = BridgePresenceMessage;

  /// A notice type this client does not know yet.
  const factory unknown() = UnknownRelayNoticeMessage;

  factory fromJson(Map<String, dynamic> json) => _$RelayNoticeMessageFromJson(json);
}

/// Plaintext control frames the relay itself sends to a bridge as text frames.
/// Unlike [RelayMessage] they are not end-to-end encrypted. [connId] is the
/// relay's 16-bit id for the phone connection, the same id that prefixes that
/// phone's binary frames.
@Freezed(unionKey: "type", unionValueCase: FreezedUnionCase.snake, fallbackUnion: "unknown")
sealed class RelayControlMessage with _$RelayControlMessage {
  /// A phone joined this bridge, or moved to it from another bridge.
  @FreezedUnionValue("phone_connected")
  const factory phoneConnected({required int connId}) = PhoneConnectedMessage;

  /// A phone left this bridge, or moved to another bridge.
  @FreezedUnionValue("phone_disconnected")
  const factory phoneDisconnected({required int connId}) = PhoneDisconnectedMessage;

  /// A control type this bridge does not know yet. The relay deploys on its
  /// own schedule, so a newer relay can send types an older bridge ignores.
  const factory unknown() = UnknownRelayControlMessage;

  factory fromJson(Map<String, dynamic> json) => _$RelayControlMessageFromJson(json);
}
