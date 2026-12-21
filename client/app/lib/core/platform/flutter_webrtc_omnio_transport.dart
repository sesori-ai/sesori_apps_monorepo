import "dart:async";

import "package:flutter_webrtc/flutter_webrtc.dart";
import "package:http/http.dart" as http;
import "package:injectable/injectable.dart";
import "package:sesori_dart_core/sesori_dart_core.dart";
import "package:sesori_shared/sesori_shared.dart" show OmnioIceServer;

import "../../capabilities/voice/recorder_prewarm_client.dart";
import "web_rtc_client.dart";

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
  required final WebRtcClient _webRtc,
  required final RecorderPrewarmClient _audioSession,
  required final http.Client _httpClient,
}) implements OmnioTransport {
  @override
  Future<OmnioConnection> connect({
    required Uri webrtcUrl,
    required List<OmnioIceServer> iceServers,
    required String tempApiKey,
    required OmnioConnectCancel cancel,
  }) async {
    // Saved before the switch to voice chat, so closing can put it back.
    await _audioSession.saveAudioSession();
    final connection = _WebRtcOmnioConnection(audioSession: _audioSession);
    try {
      await _webRtc.setAppleAudioConfiguration(configuration: _voiceChatAudio);
      final peer = await _webRtc.createPeer(
        configuration: {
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
        },
      );
      connection.peer = peer;
      cancel.throwIfCancelled();
      // The permission prompt can't be cancelled: a late microphone is held
      // here first, so closing releases it.
      final microphone = await _webRtc.openMicrophone();
      connection.microphone = microphone;
      cancel.throwIfCancelled();
      for (final track in microphone.getAudioTracks()) {
        await peer.addTrack(track, microphone);
      }
      connection.listen(channel: await peer.createDataChannel(_dataChannelLabel, RTCDataChannelInit()));

      await peer.setLocalDescription(await peer.createOffer());
      await cancel.race(future: _iceGatheringComplete(peer: peer));
      final offer = await cancel.race(future: peer.getLocalDescription());
      final sdp = offer?.sdp;
      if (sdp == null) throw StateError("The peer connection has no local offer");
      cancel.throwIfCancelled();

      final response = await cancel.race(
        future: _httpClient
            .post(
              webrtcUrl,
              headers: {"Authorization": "Bearer $tempApiKey", "Content-Type": "application/sdp"},
              body: sdp,
            )
            .timeout(_offerTimeout),
      );
      if (response.statusCode != _offerAccepted) throw OmnioOfferRefused(statusCode: response.statusCode);
      await peer.setRemoteDescription(RTCSessionDescription(response.body, "answer"));
      cancel.throwIfCancelled();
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
}

class _WebRtcOmnioConnection({required final RecorderPrewarmClient _audioSession}) implements OmnioConnection {
  final StreamController<String> _messages = StreamController<String>();
  RTCPeerConnection? peer;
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
    peer?.onConnectionState = (state) {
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

  /// Runs every release step, even after one fails, so the microphone, the
  /// peer and the audio session are never left held.
  @override
  Future<void> close() async {
    if (_closed) return;
    _closed = true;
    final microphone = this.microphone;
    if (microphone != null) {
      for (final track in microphone.getTracks()) {
        await _release(step: "stopping a microphone track", action: track.stop);
      }
      await _release(step: "releasing the microphone", action: microphone.dispose);
    }
    final channel = _channel;
    if (channel != null) await _release(step: "closing the data channel", action: channel.close);
    final peer = this.peer;
    if (peer != null) {
      await _release(step: "closing the peer connection", action: peer.close);
      await _release(step: "disposing the peer connection", action: peer.dispose);
    }
    await _release(step: "restoring the audio session", action: _audioSession.restoreAudioSession);
    // Not awaited: before the session listens, as when setup fails, a
    // single-subscription stream's close waits for a listener forever.
    unawaited(_messages.close());
  }

  static Future<void> _release({required String step, required Future<void> Function() action}) async {
    try {
      await action();
    } on Object catch (error, stackTrace) {
      logw("Omnio voice: $step failed", error, stackTrace);
    }
  }
}
