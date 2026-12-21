import "package:flutter_webrtc/flutter_webrtc.dart";
import "package:injectable/injectable.dart";

/// The `flutter_webrtc` plugin calls the Omnio transport makes, so it can be
/// tested without the native plugin.
@lazySingleton
class WebRtcClient() {
  /// Must run before any other call: the plugin takes its options only once.
  /// Loopback is left out of ICE gathering because no TURN server answers
  /// there, and Android would retry it for about 40 s.
  Future<void> initialize() => WebRTC.initialize(
    options: {
      "networkIgnoreMask": [AdapterType.adapterTypeLoopback.name],
    },
  );

  Future<void> setAppleAudioConfiguration({required AppleAudioConfiguration configuration}) =>
      Helper.setAppleAudioConfiguration(configuration);

  Future<RTCPeerConnection> createPeer({required Map<String, dynamic> configuration}) =>
      createPeerConnection(configuration);

  Future<MediaStream> openMicrophone() => navigator.mediaDevices.getUserMedia({"audio": true, "video": false});
}
