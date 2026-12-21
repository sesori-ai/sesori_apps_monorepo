import "dart:async";

import "package:sesori_shared/sesori_shared.dart" show OmnioIceServer;

/// Joins a Soniox Omnio interaction over WebRTC: the microphone and Omnio's
/// speech travel on audio tracks, and the interaction's JSON messages on the
/// `interactions` data channel.
///
/// Only the phone shell implements it; the desktop app registers none.
abstract interface class OmnioTransport() {
  /// Opens the peer connection, posts its offer to [webrtcUrl] with
  /// [tempApiKey], and returns once the answer is set. Throws when the peer
  /// connection or the offer fails, and [OmnioConnectCancelled] once [cancel]
  /// fires; either way it first releases what it already acquired.
  Future<OmnioConnection> connect({
    required Uri webrtcUrl,
    required List<OmnioIceServer> iceServers,
    required String tempApiKey,
    required OmnioConnectCancel cancel,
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

/// Lets the owner of a connection attempt abandon it, as when the sheet
/// closes or the app leaves the screen during setup.
class OmnioConnectCancel() {
  final Completer<void> _cancelled = Completer<void>();

  bool get isCancelled => _cancelled.isCompleted;

  void cancel() {
    if (!_cancelled.isCompleted) _cancelled.complete();
  }

  void throwIfCancelled() {
    if (isCancelled) throw const OmnioConnectCancelled();
  }

  /// [future]'s result, or [OmnioConnectCancelled] as soon as the attempt is
  /// cancelled. Only for waits that hold no resource of their own.
  Future<T> race<T>({required Future<T> future}) => Future.any([
    future,
    _cancelled.future.then<T>((_) => throw const OmnioConnectCancelled()),
  ]);
}

/// The connection attempt was cancelled.
class const OmnioConnectCancelled() implements Exception;

/// Soniox refused the WebRTC offer. Only the status is kept: the body is
/// provider text, which stays out of logs.
class const OmnioOfferRefused({required final int statusCode}) implements Exception {
  @override
  String toString() => "OmnioOfferRefused(statusCode: $statusCode)";
}
