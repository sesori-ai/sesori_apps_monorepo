import "dart:async";
import "dart:convert";

import "package:mocktail/mocktail.dart";
import "package:sesori_dart_core/sesori_dart_core.dart";
import "package:sesori_dart_core/testing.dart";
import "package:sesori_shared/sesori_shared.dart";
import "package:test/test.dart";

class _MockOmnioRepository() extends Mock implements OmnioRepository;

class _FakeOmnioConnection() implements OmnioConnection {
  final StreamController<String> incoming = StreamController<String>();
  final List<Map<String, dynamic>> sent = [];
  bool closed = false;

  @override
  Stream<String> get messages => incoming.stream;

  @override
  void send({required String message}) => sent.add(jsonCastMap(jsonDecode(message)));

  @override
  Future<void> close() async => closed = true;

  void receive(String text) => incoming.add(text);
}

class _MockVoiceCapture() extends Mock implements VoiceCapture;

final _interaction = OmnioInteractionResponse(
  interactionId: "i-1",
  webrtcUrl: "https://interactions-rt.soniox.com/v1/webrtc/i-1",
  iceServers: const [
    OmnioIceServer(urls: ["turn:turn.example.com:3478"], username: "user", credential: "pass"),
  ],
  tempApiKey: "temp-key",
  expiresAt: DateTime.utc(2026, 12, 20, 12),
);

const _primer = [
  OmnioPrimerMessage(role: OmnioPrimerRole.user, text: "Ship it?"),
  OmnioPrimerMessage(role: OmnioPrimerRole.assistant, text: "Shipped."),
];

void main() {
  late _MockOmnioRepository repository;
  late _FakeOmnioConnection connection;
  late MockFailureReporter failureReporter;
  late _MockVoiceCapture voiceCapture;
  late List<OmnioInteractionResponse> connected;
  Object? connectFailure;

  setUpAll(() {
    registerFallbackValue(StackTrace.empty);
    registerFallbackValue(_interaction);
  });

  setUp(() {
    repository = _MockOmnioRepository();
    connection = _FakeOmnioConnection();
    failureReporter = MockFailureReporter();
    voiceCapture = _MockVoiceCapture();
    when(voiceCapture.prewarm).thenAnswer((_) async {});
    connected = [];
    connectFailure = null;
    when(() => repository.connect(interaction: any(named: "interaction"))).thenAnswer((invocation) async {
      final failure = connectFailure;
      if (failure != null) throw failure;
      connected.add(invocation.namedArguments[#interaction] as OmnioInteractionResponse);
      return OmnioSession(connection: connection, failureReporter: failureReporter, voiceCapture: voiceCapture);
    });
    when(() => repository.readPrimer(sessionId: "orchestrator")).thenAnswer((_) async => _primer);
    when(() => repository.createInteraction(primer: any(named: "primer"))).thenAnswer((_) async => _interaction);
    when(
      () => failureReporter.recordFailure(
        error: any(named: "error"),
        stackTrace: any(named: "stackTrace"),
        uniqueIdentifier: any(named: "uniqueIdentifier"),
        fatal: any(named: "fatal"),
        reason: any(named: "reason"),
        information: any(named: "information"),
      ),
    ).thenAnswer((_) async {});
  });

  OmnioVoiceCubit build({Duration stopTimeout = const Duration(seconds: 3)}) {
    final cubit = OmnioVoiceCubit(
      repository: repository,
      sessionId: "orchestrator",
      stopTimeout: stopTimeout,
    );
    addTearDown(cubit.close);
    return cubit;
  }

  Future<OmnioVoiceCubit> startLive() async {
    final cubit = build();
    await cubit.start();
    connection.receive('{"type":"interaction_ready","interaction_id":"i-1"}');
    await pumpEventQueue();
    return cubit;
  }

  String? captionOf(OmnioVoiceCubit cubit) => switch (cubit.state) {
    OmnioVoiceLive(:final caption) => caption,
    _ => fail("not live: ${cubit.state}"),
  };

  test("connects with the primer and the interaction's WebRTC details, then goes live", () async {
    final cubit = build();
    expect(cubit.state, isA<OmnioVoiceIdle>());

    final start = cubit.start();
    expect(cubit.state, isA<OmnioVoiceConnecting>());
    await start;

    verify(() => repository.createInteraction(primer: _primer)).called(1);
    expect(connected, [_interaction]);
    expect(cubit.state, isA<OmnioVoiceConnecting>());

    connection.receive('{"type":"interaction_ready","interaction_id":"i-1"}');
    await pumpEventQueue();
    expect(cubit.state, isA<OmnioVoiceLive>().having((state) => state.caption, "caption", isNull));
  });

  test("a primer that can't be read starts the interaction without one", () async {
    when(() => repository.readPrimer(sessionId: "orchestrator")).thenThrow(ApiError.emptyResponse());
    final cubit = build();

    await cubit.start();

    verify(() => repository.createInteraction(primer: const [])).called(1);
    expect(cubit.state, isA<OmnioVoiceConnecting>());
  });

  test("the caption follows Omnio's text and keeps only what the user heard of a cut-off reply", () async {
    final cubit = await startLive();

    connection
      ..receive('{"type":"agent_output_start","output_index":0}')
      ..receive('{"type":"agent_output_text","output_index":0,"text":"Thursday "}')
      ..receive('{"type":"agent_output_text","output_index":0,"text":"at ten "}');
    await pumpEventQueue();
    expect(captionOf(cubit), "Thursday at ten ");

    connection.receive('{"type":"agent_output_text_end","output_index":0,"text":"Thursday at ten works."}');
    await pumpEventQueue();
    expect(captionOf(cubit), "Thursday at ten works.");

    connection
      ..receive('{"type":"agent_output_start","output_index":1}')
      ..receive('{"type":"agent_output_text","output_index":1,"text":"Shall I book it?"}')
      ..receive('{"type":"agent_output_cancel","output_index":1,"cause":"user"}');
    await pumpEventQueue();
    expect(captionOf(cubit), "Shall I book it?");

    connection.receive('{"type":"agent_output_heard","output_index":1,"text":"Shall I"}');
    await pumpEventQueue();
    expect(captionOf(cubit), "Shall I");

    connection
      ..receive('{"type":"agent_output_start","output_index":2}')
      ..receive('{"type":"agent_output_text","output_index":2,"text":"Sorry"}')
      ..receive('{"type":"agent_output_cancel","output_index":2,"cause":"user"}')
      ..receive('{"type":"agent_output_heard","output_index":2,"text":""}');
    await pumpEventQueue();
    expect(captionOf(cubit), isNull);
  });

  test("every tool call is answered as not available yet", () async {
    await startLive();

    connection.receive('{"type":"tool_call","call_id":"c-1","name":"ask_orchestrator","arguments":"{}"}');
    await pumpEventQueue();

    expect(connection.sent, [
      {"type": "tool_result", "call_id": "c-1", "error": "This tool is not available yet."},
    ]);
  });

  test("ordinary conversation messages report nothing; an unknown type is reported", () async {
    await startLive();

    connection
      ..receive('{"type":"user_hearing","final":"Hi","nonfinal":""}')
      ..receive('{"type":"user_input","text":"Hi there","typed":false}')
      ..receive('{"type":"agent_output_audio","output_index":0,"audio":"","timestamps":null}')
      ..receive('{"type":"agent_output_end","output_index":0}')
      ..receive('{"type":"playback_position","output_index":0,"played_s":0.5,"done":true}')
      ..receive('{"type":"tool_start","call_id":"c-1","name":"x","arguments":"{}"}')
      ..receive('{"type":"tool_pending","call_id":"c-1"}')
      ..receive('{"type":"tool_cancel","call_id":"c-1"}')
      ..receive('{"type":"tool_result","call_id":"c-1","status":"cancelled","output":""}')
      ..receive('{"type":"event_recorded","source":"system","content":"x"}');
    await pumpEventQueue();
    verifyNever(
      () => failureReporter.recordFailure(
        error: any(named: "error"),
        stackTrace: any(named: "stackTrace"),
        uniqueIdentifier: any(named: "uniqueIdentifier"),
        fatal: any(named: "fatal"),
        reason: any(named: "reason"),
        information: any(named: "information"),
      ),
    );

    connection.receive('{"type":"agent_mood","mood":"cheerful"}');
    await pumpEventQueue();
    verify(
      () => failureReporter.recordFailure(
        error: any(named: "error"),
        stackTrace: any(named: "stackTrace"),
        uniqueIdentifier: "omnio_message_unknown",
        fatal: false,
        reason: any(named: "reason"),
        information: ["agent_mood"],
      ),
    ).called(1);
  });

  test("stop sends stop and ends on Omnio's interaction_ended", () async {
    final cubit = await startLive();

    cubit.stop();
    expect(connection.sent, [
      {"type": "stop"},
    ]);

    connection.receive('{"type":"interaction_ended","reason":"client_stop","message":null}');
    await pumpEventQueue();

    expect(
      cubit.state,
      isA<OmnioVoiceEnded>()
          .having(
            (state) => state.endReason,
            "endReason",
            isA<OmnioVoiceInteractionEnded>().having((reason) => reason.reason, "reason", OmnioEndReason.clientStop),
          )
          .having((state) => state.metrics.primerFetch, "primerFetch", isNotNull)
          .having((state) => state.metrics.interactionCreated, "interactionCreated", isNotNull)
          .having((state) => state.metrics.ready, "ready", isNotNull),
    );
    expect(connection.closed, isTrue);
  });

  test("a stop Omnio never confirms ends the session after the wait", () async {
    final cubit = build(stopTimeout: const Duration(milliseconds: 10));
    await cubit.start();
    connection.receive('{"type":"interaction_ready","interaction_id":"i-1"}');
    await pumpEventQueue();

    cubit.stop();
    await Future<void>.delayed(const Duration(milliseconds: 30));

    expect(
      cubit.state,
      isA<OmnioVoiceEnded>().having((state) => state.endReason, "endReason", isA<OmnioVoiceStopUnconfirmed>()),
    );
    expect(connection.closed, isTrue);
  });

  test("an error before the connection closes ends the session with that error", () async {
    final cubit = build();
    await cubit.start();

    connection.receive(
      '{"type":"error","error_code":401,"error_type":"unauthenticated","error_message":"Invalid API key.", '
      '"more_info":"x"}',
    );
    await connection.incoming.close();
    await pumpEventQueue();

    expect(
      cubit.state,
      isA<OmnioVoiceEnded>()
          .having(
            (state) => state.endReason,
            "endReason",
            isA<OmnioVoiceServerError>().having((reason) => reason.errorType, "errorType", "unauthenticated"),
          )
          .having((state) => state.metrics.ready, "ready", isNull),
    );
  });

  test("a connection that closes without a reason ends as lost", () async {
    final cubit = await startLive();

    await connection.incoming.close();
    await pumpEventQueue();

    expect(
      cubit.state,
      isA<OmnioVoiceEnded>().having((state) => state.endReason, "endReason", isA<OmnioVoiceConnectionLost>()),
    );
  });

  test("a refused interaction ends before connecting", () async {
    when(() => repository.createInteraction(primer: any(named: "primer"))).thenThrow(ApiError.notAuthenticated());
    final cubit = build();

    await cubit.start();

    expect(
      cubit.state,
      isA<OmnioVoiceEnded>()
          .having((state) => state.endReason, "endReason", isA<OmnioVoiceCreateFailed>())
          .having((state) => state.metrics.interactionCreated, "interactionCreated", isNull),
    );
    expect(connected, isEmpty);
  });

  test("a failed peer connection ends the session", () async {
    connectFailure = StateError("ICE gathering failed");
    final cubit = build();

    await cubit.start();

    expect(
      cubit.state,
      isA<OmnioVoiceEnded>().having((state) => state.endReason, "endReason", isA<OmnioVoiceConnectFailed>()),
    );
  });

  test("a retry creates a new interaction rather than reusing the single-use key", () async {
    connectFailure = StateError("Omnio refused the WebRTC offer with 503");
    final cubit = build();
    await cubit.start();
    expect(cubit.state, isA<OmnioVoiceEnded>());

    connectFailure = null;
    when(
      () => repository.createInteraction(primer: any(named: "primer")),
    ).thenAnswer((_) async => _interaction.copyWith(interactionId: "i-2", tempApiKey: "fresh-key"));
    await cubit.retry();

    verify(() => repository.createInteraction(primer: _primer)).called(2);
    expect(connected.single.tempApiKey, "fresh-key");
    connection.receive('{"type":"interaction_ready","interaction_id":"i-1"}');
    await pumpEventQueue();
    expect(cubit.state, isA<OmnioVoiceLive>());
  });

  test("stop works again after talking again", () async {
    final cubit = await startLive();
    cubit.stop();
    connection.receive('{"type":"interaction_ended","reason":"client_stop","message":null}');
    await pumpEventQueue();
    expect(cubit.state, isA<OmnioVoiceEnded>());

    connection = _FakeOmnioConnection();
    await cubit.retry();
    connection.receive('{"type":"interaction_ready","interaction_id":"i-1"}');
    await pumpEventQueue();
    cubit.stop();

    expect(connection.sent, [
      {"type": "stop"},
    ]);
  });

  test("closing the session hands the audio back to dictation", () async {
    final cubit = await startLive();

    await cubit.close();

    verify(voiceCapture.prewarm).called(1);
  });

  test("closing mid-conversation stops the interaction and closes the connection", () async {
    final cubit = await startLive();

    await cubit.close();

    expect(connection.sent, [
      {"type": "stop"},
    ]);
    expect(connection.closed, isTrue);
  });
}
