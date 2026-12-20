import "dart:async";

import "package:flutter_webrtc/flutter_webrtc.dart";
import "package:http/http.dart" as http;
import "package:injectable/injectable.dart";
import "package:sesori_dart_core/sesori_dart_core.dart";
import "package:sesori_shared/sesori_shared.dart" show OmnioIceServer;

/// Soniox's label for the data channel that carries the interaction's messages.
const String _dataChannelLabel = "interactions";

/// Soniox takes one offer with every candidate, so gathering must finish first.
const Duration _iceGatheringTimeout = Duration(seconds: 10);
const Duration _offerTimeout = Duration(seconds: 15);

/// Soniox answers an accepted offer with 201 and the SDP answer.
const int _offerAccepted = 201;

/// While a conversation runs the audio session is set for a call: echo
/// cancellation and the loudspeaker.
final AppleAudioConfiguration _voiceChatAudio = AppleAudioConfiguration(
  appleAudioCategory: AppleAudioCategory.playAndRecord,
  appleAudioCategoryOptions: const {
    AppleAudioCategoryOption.defaultToSpeaker,
    AppleAudioCategoryOption.allowBluetooth,
  },
  appleAudioMode: AppleAudioMode.voiceChat,
);

/// Joins an Omnio interaction with `flutter_webrtc`. Soniox plays Omnio's
/// speech on the remote audio track, which the platform plays on its own, and
/// WebRTC cancels its echo from the microphone.
@LazySingleton(as: OmnioTransport)
class FlutterWebRtcOmnioTransport({
  required final http.Client _httpClient,
  required final VoiceCapture _voiceCapture,
}) implements OmnioTransport {
  @override
  Future<OmnioConnection> connect({
    required Uri webrtcUrl,
    required List<OmnioIceServer> iceServers,
    required String tempApiKey,
  }) async {
    await Helper.setAppleAudioConfiguration(_voiceChatAudio);
    final peer = await createPeerConnection({
      "iceServers": [
        for (final server in iceServers)
          {
            "urls": server.urls,
            "username": ?server.username,
            "credential": ?server.credential,
          },
      ],
      // Soniox accepts only relay candidates of its own TURN servers.
      "iceTransportPolicy": "relay",
    });
    final connection = _WebRtcOmnioConnection(peer: peer, onClosed: _restoreAudio);
    try {
      final microphone = await navigator.mediaDevices.getUserMedia({"audio": true, "video": false});
      connection.microphone = microphone;
      for (final track in microphone.getAudioTracks()) {
        await peer.addTrack(track, microphone);
      }
      connection.listen(channel: await peer.createDataChannel(_dataChannelLabel, RTCDataChannelInit()));

      await peer.setLocalDescription(await peer.createOffer());
      await _iceGatheringComplete(peer: peer);
      final offer = await peer.getLocalDescription();
      final sdp = offer?.sdp;
      if (sdp == null) throw StateError("The peer connection has no local offer");

      final response = await _httpClient
          .post(
            webrtcUrl,
            headers: {"Authorization": "Bearer $tempApiKey", "Content-Type": "application/sdp"},
            body: sdp,
          )
          .timeout(_offerTimeout);
      if (response.statusCode != _offerAccepted) {
        throw StateError("Omnio refused the WebRTC offer with ${response.statusCode}: ${response.body}");
      }
      await peer.setRemoteDescription(RTCSessionDescription(response.body, "answer"));
      return connection;
    } on Object {
      await connection.close();
      rethrow;
    }
  }

  Future<void> _iceGatheringComplete({required RTCPeerConnection peer}) {
    if (peer.iceGatheringState == RTCIceGatheringState.RTCIceGatheringStateComplete) return Future<void>.value();
    final complete = Completer<void>();
    peer.onIceGatheringState = (state) {
      if (state == RTCIceGatheringState.RTCIceGatheringStateComplete && !complete.isCompleted) complete.complete();
    };
    return complete.future.timeout(_iceGatheringTimeout);
  }

  /// Hands the audio session back to dictation's recorder setup.
  Future<void> _restoreAudio() async {
    try {
      await _voiceCapture.prewarm();
    } on Object catch (error, stackTrace) {
      logw("Omnio voice: restoring the dictation audio session failed", error, stackTrace);
    }
  }
}

class _WebRtcOmnioConnection({
  required final RTCPeerConnection _peer,
  required final Future<void> Function() _onClosed,
}) implements OmnioConnection {
  final StreamController<String> _messages = StreamController<String>();
  MediaStream? microphone;
  RTCDataChannel? _channel;
  bool _closed = false;

  @override
  Stream<String> get messages => _messages.stream;

  void listen({required RTCDataChannel channel}) {
    _channel = channel;
    channel
      ..onMessage = (message) {
        if (!message.isBinary) _messages.add(message.text);
      }
      ..onDataChannelState = (state) {
        if (state == RTCDataChannelState.RTCDataChannelClosed) unawaited(close());
      };
    _peer.onConnectionState = (state) {
      switch (state) {
        case RTCPeerConnectionState.RTCPeerConnectionStateFailed || RTCPeerConnectionState.RTCPeerConnectionStateClosed:
          unawaited(close());
        case RTCPeerConnectionState.RTCPeerConnectionStateNew ||
            RTCPeerConnectionState.RTCPeerConnectionStateConnecting ||
            RTCPeerConnectionState.RTCPeerConnectionStateConnected ||
            RTCPeerConnectionState.RTCPeerConnectionStateDisconnected:
          break;
      }
    };
  }

  @override
  void send({required String message}) {
    final channel = _channel;
    if (channel == null) throw StateError("The Omnio data channel is not open");
    unawaited(
      channel.send(RTCDataChannelMessage(message)).catchError((Object error, StackTrace stackTrace) {
        logw("Omnio voice: sending on the data channel failed", error, stackTrace);
      }),
    );
  }

  @override
  Future<void> close() async {
    if (_closed) return;
    _closed = true;
    try {
      final microphone = this.microphone;
      if (microphone != null) {
        for (final track in microphone.getTracks()) {
          await track.stop();
        }
        await microphone.dispose();
      }
      await _channel?.close();
      await _peer.close();
      await _peer.dispose();
    } on Object catch (error, stackTrace) {
      logw("Omnio voice: closing the peer connection failed", error, stackTrace);
    }
    await _messages.close();
    await _onClosed();
  }
}
