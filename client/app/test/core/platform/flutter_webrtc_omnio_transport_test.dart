import "dart:async";

import "package:fake_async/fake_async.dart";
import "package:flutter_test/flutter_test.dart";
import "package:flutter_webrtc/flutter_webrtc.dart";
import "package:http/http.dart" as http;
import "package:mocktail/mocktail.dart";
import "package:sesori_dart_core/sesori_dart_core.dart";
import "package:sesori_mobile/capabilities/voice/recorder_prewarm_client.dart";
import "package:sesori_mobile/core/platform/flutter_webrtc_omnio_transport.dart";
import "package:sesori_mobile/core/platform/web_rtc_client.dart";
import "package:sesori_shared/sesori_shared.dart" show OmnioIceServer;

class _MockWebRtcClient() extends Mock implements WebRtcClient;

class _MockAudioSession() extends Mock implements RecorderPrewarmClient;

class _MockHttpClient() extends Mock implements http.Client;

class _MockPeer() extends Mock implements RTCPeerConnection;

class _MockStream() extends Mock implements MediaStream;

class _MockTrack() extends Mock implements MediaStreamTrack;

class _MockChannel() extends Mock implements RTCDataChannel;

class _MockSender() extends Mock implements RTCRtpSender;

/// Provider text a failure must never carry.
const _marker = "MARKER-provider-text";

const _url = "https://interactions-rt.soniox.com/v1/webrtc/i-1";

/// A gathered offer: two relay candidates and one that isn't, which the count
/// must skip.
const _gatheredOffer =
    "v=0\r\n"
    "a=candidate:1 1 udp 41885439 203.0.113.7 50000 typ relay raddr 0.0.0.0 rport 0\r\n"
    "a=candidate:2 1 tcp 24108031 203.0.113.7 50001 typ relay raddr 0.0.0.0 rport 0\r\n"
    "a=candidate:3 1 udp 1686052607 198.51.100.4 40000 typ srflx raddr 10.0.0.2 rport 40000\r\n";

Matcher _failure({
  required Matcher fault,
  required OmnioIceGathering iceGathering,
  required int relayCandidates,
}) => isA<OmnioConnectException>().having(
  (error) => error.failure,
  "failure",
  isA<OmnioConnectFailure>()
      .having((failure) => failure.fault, "fault", fault)
      .having((failure) => failure.iceGathering, "iceGathering", iceGathering)
      .having((failure) => failure.relayCandidates, "relayCandidates", relayCandidates),
);

Matcher _stepFault(OmnioConnectStep step) => isA<OmnioConnectStepFault>().having((fault) => fault.step, "step", step);

void main() {
  late _MockWebRtcClient webRtc;
  late _MockAudioSession audioSession;
  late _MockHttpClient httpClient;
  late _MockPeer peer;
  late _MockStream microphone;
  late _MockTrack track;
  late _MockChannel channel;
  late FlutterWebRtcOmnioTransport transport;

  setUpAll(() {
    registerFallbackValue(AppleAudioConfiguration());
    registerFallbackValue(RTCDataChannelInit());
    registerFallbackValue(RTCSessionDescription("", ""));
    registerFallbackValue(_MockTrack());
    registerFallbackValue(_MockStream());
    registerFallbackValue(Uri());
  });

  setUp(() {
    webRtc = _MockWebRtcClient();
    audioSession = _MockAudioSession();
    httpClient = _MockHttpClient();
    peer = _MockPeer();
    microphone = _MockStream();
    track = _MockTrack();
    channel = _MockChannel();
    transport = FlutterWebRtcOmnioTransport(webRtc: webRtc, audioSession: audioSession, httpClient: httpClient);

    when(audioSession.saveAudioSession).thenAnswer((_) async {});
    when(audioSession.restoreAudioSession).thenAnswer((_) async {});
    when(() => webRtc.setAppleAudioConfiguration(configuration: any(named: "configuration"))).thenAnswer((_) async {});
    when(() => webRtc.createPeer(configuration: any(named: "configuration"))).thenAnswer((_) async => peer);
    when(webRtc.openMicrophone).thenAnswer((_) async => microphone);
    when(microphone.getAudioTracks).thenReturn([track]);
    when(microphone.getTracks).thenReturn([track]);
    when(microphone.dispose).thenAnswer((_) async {});
    when(track.stop).thenAnswer((_) async {});
    when(() => peer.addTrack(any(), any())).thenAnswer((_) async => _MockSender());
    when(() => peer.createDataChannel(any(), any())).thenAnswer((_) async => channel);
    when(() => peer.createOffer()).thenAnswer((_) async => RTCSessionDescription("v=0 offer", "offer"));
    when(() => peer.setLocalDescription(any())).thenAnswer((_) async {});
    when(() => peer.iceGatheringState).thenReturn(RTCIceGatheringState.RTCIceGatheringStateComplete);
    when(peer.getLocalDescription).thenAnswer((_) async => RTCSessionDescription(_gatheredOffer, "offer"));
    when(() => peer.setRemoteDescription(any())).thenAnswer((_) async {});
    when(peer.close).thenAnswer((_) async {});
    when(peer.dispose).thenAnswer((_) async {});
    when(channel.close).thenAnswer((_) async {});
    when(
      () => httpClient.post(
        any(),
        headers: any(named: "headers"),
        body: any(named: "body"),
      ),
    ).thenAnswer((_) async => http.Response("v=0 answer", 201));
  });

  Future<OmnioConnection> connect({OmnioConnectCancel? cancel}) => transport.connect(
    webrtcUrl: _url,
    iceServers: const [
      OmnioIceServer(urls: ["turn:turn.example.com:3478"], username: "u", credential: "c"),
    ],
    tempApiKey: "temp-key",
    cancel: cancel ?? OmnioConnectCancel(),
  );

  void verifyAllReleased() {
    verify(track.stop).called(1);
    verify(microphone.dispose).called(1);
    verify(peer.close).called(1);
    verify(peer.dispose).called(1);
    verify(audioSession.restoreAudioSession).called(1);
  }

  test("saves the audio session before switching it to voice chat, and restores it on close", () async {
    final connection = await connect();

    verifyInOrder([
      audioSession.saveAudioSession,
      () => webRtc.setAppleAudioConfiguration(configuration: any(named: "configuration")),
    ]);
    verifyNever(audioSession.restoreAudioSession);

    await connection.close();

    verify(channel.close).called(1);
    verifyAllReleased();
  });

  test("a microphone that can't be opened fails the connect without hanging, and releases everything", () async {
    when(webRtc.openMicrophone).thenThrow(StateError("permission denied"));

    await expectLater(
      connect().timeout(const Duration(seconds: 1)),
      throwsA(
        _failure(
          fault: _stepFault(OmnioConnectStep.microphone),
          iceGathering: OmnioIceGathering.notStarted,
          relayCandidates: 0,
        ),
      ),
    );

    verify(peer.dispose).called(1);
    verify(audioSession.restoreAudioSession).called(1);
  });

  test("a track that fails to stop still lets every other release run", () async {
    when(track.stop).thenThrow(StateError("track already gone"));
    final connection = await connect();

    await connection.close();

    verify(channel.close).called(1);
    verifyAllReleased();
  });

  test("a refused offer fails with its status only, never Soniox's body", () async {
    when(
      () => httpClient.post(
        any(),
        headers: any(named: "headers"),
        body: any(named: "body"),
      ),
    ).thenAnswer((_) async => http.Response(_marker, 400));

    final failure = await connect().then<Object?>((_) => null, onError: (Object error) => error);

    expect(
      failure,
      _failure(
        fault: isA<OmnioOfferRefused>().having((fault) => fault.statusCode, "statusCode", 400),
        iceGathering: OmnioIceGathering.complete,
        relayCandidates: 2,
      ),
    );
    expect(failure.toString(), isNot(contains(_marker)));
    verifyAllReleased();
  });

  test("ICE gathering that never completes fails after 10 s with the offer's relay candidates, unposted", () {
    fakeAsync((async) {
      when(() => peer.iceGatheringState).thenReturn(RTCIceGatheringState.RTCIceGatheringStateGathering);
      Object? failure;
      unawaited(connect().then<void>((_) {}, onError: (Object error) => failure = error));

      async.elapse(const Duration(seconds: 9));
      expect(failure, isNull);
      async.elapse(const Duration(seconds: 1));

      expect(
        failure,
        _failure(
          fault: _stepFault(OmnioConnectStep.iceGathering),
          iceGathering: OmnioIceGathering.timedOut,
          relayCandidates: 2,
        ),
      );
      verifyNever(
        () => httpClient.post(
          any(),
          headers: any(named: "headers"),
          body: any(named: "body"),
        ),
      );
      verifyAllReleased();
    });
  });

  test("an offer that can't be sent fails at the send step", () async {
    when(
      () => httpClient.post(
        any(),
        headers: any(named: "headers"),
        body: any(named: "body"),
      ),
    ).thenThrow(http.ClientException("connection reset"));

    await expectLater(
      connect(),
      throwsA(
        _failure(
          fault: _stepFault(OmnioConnectStep.offerSend),
          iceGathering: OmnioIceGathering.complete,
          relayCandidates: 2,
        ),
      ),
    );
    verifyAllReleased();
  });

  test("an answer that can't be applied fails at the answer step", () async {
    when(() => peer.setRemoteDescription(any())).thenThrow(StateError("bad answer"));

    await expectLater(
      connect(),
      throwsA(
        _failure(
          fault: _stepFault(OmnioConnectStep.answer),
          iceGathering: OmnioIceGathering.complete,
          relayCandidates: 2,
        ),
      ),
    );
    verifyAllReleased();
  });

  test("cancelling while ICE gathers stops at once and releases everything", () async {
    when(() => peer.iceGatheringState).thenReturn(RTCIceGatheringState.RTCIceGatheringStateGathering);
    final cancel = OmnioConnectCancel();
    final attempt = connect(cancel: cancel);
    await pumpEventQueue();

    cancel.cancel();

    await expectLater(attempt.timeout(const Duration(seconds: 1)), throwsA(isA<OmnioConnectCancelled>()));
    verifyNever(
      () => httpClient.post(
        any(),
        headers: any(named: "headers"),
        body: any(named: "body"),
      ),
    );
    verifyAllReleased();
  });

  test("cancelling while the microphone is pending releases it once it arrives", () async {
    final pendingMicrophone = Completer<MediaStream>();
    when(webRtc.openMicrophone).thenAnswer((_) => pendingMicrophone.future);
    final cancel = OmnioConnectCancel();
    final attempt = connect(cancel: cancel);
    await pumpEventQueue();

    cancel.cancel();
    pendingMicrophone.complete(microphone);

    await expectLater(attempt, throwsA(isA<OmnioConnectCancelled>()));
    verifyNever(() => peer.addTrack(any(), any()));
    verifyAllReleased();
  });

  test("cancelling while the offer is read never posts it", () async {
    final pendingOffer = Completer<RTCSessionDescription?>();
    when(peer.getLocalDescription).thenAnswer((_) => pendingOffer.future);
    final cancel = OmnioConnectCancel();
    final attempt = connect(cancel: cancel);
    await pumpEventQueue();

    cancel.cancel();

    await expectLater(attempt.timeout(const Duration(seconds: 1)), throwsA(isA<OmnioConnectCancelled>()));
    verify(track.stop).called(1);
    pendingOffer.complete(RTCSessionDescription(_gatheredOffer, "offer"));
    await pumpEventQueue();
    verifyNever(
      () => httpClient.post(
        any(),
        headers: any(named: "headers"),
        body: any(named: "body"),
      ),
    );
  });
}
