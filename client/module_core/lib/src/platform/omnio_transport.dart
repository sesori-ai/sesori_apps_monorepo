import "dart:async";

import "package:sesori_shared/sesori_shared.dart" show OmnioIceServer;

/// Joins a Soniox Omnio interaction over WebRTC: the microphone and Omnio's
/// speech travel on audio tracks, and the interaction's JSON messages on the
/// `interactions` data channel.
///
/// Only the phone shell implements it; the desktop app registers none.
abstract interface class OmnioTransport() {
  /// Opens the peer connection, posts its offer to [webrtcUrl] with
  /// [tempApiKey], and returns once the answer is set. Throws an
  /// [OmnioConnectException] naming the step that failed, and
  /// [OmnioConnectCancelled] once [cancel] fires; either way it first releases
  /// what it already acquired.
  Future<OmnioConnection> connect({
    required String webrtcUrl,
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

/// The steps of joining an Omnio interaction, in order.
enum OmnioConnectStep() {
  /// Saving the audio session and switching it to voice chat.
  audioSession,

  /// Creating the peer connection with Soniox's TURN servers.
  peerConnection,

  /// Opening the microphone.
  microphone,

  /// Adding the microphone track and the data channel, and creating the offer.
  offer,

  /// Waiting for ICE gathering to complete and reading the final offer.
  iceGathering,

  /// Posting the offer to Soniox.
  offerSend,

  /// Applying Soniox's SDP answer.
  answer,
}

/// What stopped a connect attempt.
sealed class const OmnioConnectFault();

/// [step] threw or timed out.
final class const OmnioConnectStepFault({required final OmnioConnectStep step}) extends OmnioConnectFault;

/// Soniox answered the offer with [statusCode] instead of 201. Only the status
/// is kept: the body is provider text, which stays out of logs.
final class const OmnioOfferRefused({required final int statusCode}) extends OmnioConnectFault;

/// How far ICE gathering got.
enum OmnioIceGathering() {
  /// The attempt failed before gathering started.
  notStarted,

  /// Gathering completed.
  complete,

  /// The offer had a relay candidate and didn't wait for gathering to complete.
  relayReady,

  /// No relay candidate was found in time.
  timedOut,
}

/// A failed connect attempt: the [fault], and the ICE state that tells a
/// gathering problem from a refusal. [relayCandidates] counts the relay
/// candidates in the offer as it stood, 0 before there was one.
final class const OmnioConnectFailure({
  required final OmnioConnectFault fault,
  required final OmnioIceGathering iceGathering,
  required final int relayCandidates,
});

/// The connect attempt failed with [failure]. [cause] is the error that
/// stopped it, absent for a refused offer. Never log [cause] itself: its text
/// can quote the temporary key or the SDP, so [toString] names only its type.
class const OmnioConnectException({required final OmnioConnectFailure failure, required final Object? cause})
    implements Exception {
  @override
  String toString() {
    final fault = switch (failure.fault) {
      OmnioConnectStepFault(:final step) => "${step.name} failed (${cause.runtimeType.toString()})",
      OmnioOfferRefused(:final statusCode) => "offer refused with HTTP $statusCode",
    };
    return "OmnioConnectException($fault, ICE gathering ${failure.iceGathering.name}, "
        "${failure.relayCandidates} relay candidates)";
  }
}
