import "package:freezed_annotation/freezed_annotation.dart";

part "omnio_interaction_response.freezed.dart";
part "omnio_interaction_response.g.dart";

/// Response of `POST /voice/omnio/interactions`: what the phone needs to join
/// the Omnio interaction the auth server created over WebRTC.
@Freezed(fromJson: true, toJson: true)
sealed class OmnioInteractionResponse with _$OmnioInteractionResponse {
  const factory({
    required String interactionId,

    /// Where the phone posts its SDP offer.
    required String webrtcUrl,

    /// The TURN servers the peer connection must relay through.
    required List<OmnioIceServer> iceServers,

    /// Single-use key that admits one connection to this interaction only.
    required String tempApiKey,

    /// The key stops admitting a connection after this time.
    required DateTime expiresAt,
  }) = _OmnioInteractionResponse;

  factory fromJson(Map<String, dynamic> json) => _$OmnioInteractionResponseFromJson(json);
}

/// One ICE server, in the shape WebRTC's `iceServers` takes. The auth server
/// always sends [urls] as a list.
@Freezed(fromJson: true, toJson: true)
sealed class OmnioIceServer with _$OmnioIceServer {
  const factory({
    required List<String> urls,
    required String? username,
    required String? credential,
  }) = _OmnioIceServer;

  factory fromJson(Map<String, dynamic> json) => _$OmnioIceServerFromJson(json);
}
