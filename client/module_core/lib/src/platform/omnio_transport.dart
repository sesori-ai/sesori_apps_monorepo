import "package:sesori_shared/sesori_shared.dart" show OmnioIceServer;

/// Joins a Soniox Omnio interaction over WebRTC: the microphone and Omnio's
/// speech travel on audio tracks, and the interaction's JSON messages on the
/// `interactions` data channel.
///
/// Only the phone shell implements it; the desktop app registers none.
abstract interface class OmnioTransport() {
  /// Opens the peer connection, posts its offer to [webrtcUrl] with
  /// [tempApiKey], and returns once the answer is set. Throws when the peer
  /// connection or the offer fails.
  Future<OmnioConnection> connect({
    required Uri webrtcUrl,
    required List<OmnioIceServer> iceServers,
    required String tempApiKey,
  });
}

/// One open Omnio peer connection.
abstract interface class OmnioConnection() {
  /// The data channel's text messages. It closes when the peer connection
  /// closes, from either side.
  Stream<String> get messages;

  /// Sends one text message on the data channel.
  void send({required String message});

  /// Closes the peer connection and releases the microphone and the audio
  /// session.
  Future<void> close();
}
