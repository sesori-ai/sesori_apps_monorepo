import "dart:async";
import "dart:convert";

import "package:mocktail/mocktail.dart";
import "package:rxdart/rxdart.dart";
import "package:sesori_dart_core/sesori_dart_core.dart";
import "package:sesori_dart_core/testing.dart";
import "package:sesori_shared/sesori_shared.dart";
import "package:test/test.dart";

OmnioConnectException _offerRefused({required int statusCode}) => OmnioConnectException(
  failure: OmnioConnectFailure(
    fault: OmnioOfferRefused(statusCode: statusCode),
    iceGathering: OmnioIceGathering.complete,
    relayCandidates: 2,
  ),
  cause: null,
);

class _MockOmnioRepository() extends Mock implements OmnioRepository;

class _MockVoiceSummaryRepository() extends Mock implements VoiceSummaryRepository;

class _MockOmnioOrchestratorService() extends Mock implements OmnioOrchestratorService;

class _FakeOmnioConnection() implements OmnioConnection {
  final StreamController<String> incoming = StreamController<String>();
  final List<Map<String, dynamic>> sent = [];
  bool closed = false;

  /// Holds [close] open until completed.
  Completer<void>? closeGate;

  @override
  Stream<String> get messages => incoming.stream;

  @override
  void send({required String message}) => sent.add(jsonCastMap(jsonDecode(message)));

  @override
  Future<void> close() async {
    await closeGate?.future;
    closed = true;
  }

  void receive(String text) => incoming.add(text);
}

class _FakeLifecycleSource() implements LifecycleSource {
  final BehaviorSubject<LifecycleState> states = BehaviorSubject.seeded(LifecycleState.resumed);

  @override
  ValueStream<LifecycleState> get lifecycleStateStream => states;
}

class _RecordingSink() implements LogSink {
  final List<LogRecord> records = [];

  @override
  void write({required LogRecord record}) => records.add(record);

  @override
  Future<void> flush() async {}

  String get text => records.map((record) => "${record.message} ${record.diagnosticError}").join("\n");
}

/// Provider text a log must never carry.
const _marker = "MARKER-provider-text";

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
  late _FakeLifecycleSource lifecycle;
  late _MockVoiceSummaryRepository summaries;
  late _MockOmnioOrchestratorService orchestrator;
  late List<OmnioInteractionResponse> connected;
  late List<OmnioConnectCancel> cancels;
  Object? connectFailure;
  Completer<void>? connectGate;

  setUpAll(() {
    registerFallbackValue(StackTrace.empty);
    registerFallbackValue(_interaction);
    registerFallbackValue(OmnioConnectCancel());
  });

  setUp(() {
    repository = _MockOmnioRepository();
    connection = _FakeOmnioConnection();
    failureReporter = MockFailureReporter();
    lifecycle = _FakeLifecycleSource();
    summaries = _MockVoiceSummaryRepository();
    orchestrator = _MockOmnioOrchestratorService();
    when(
      () => summaries.summarize(
        computer: const OnlyComputer(bridgeId: "bridge-a"),
        sessionId: "orchestrator",
      ),
    ).thenAnswer((_) async => const VoiceSummaryResponse.unavailable());
    connected = [];
    cancels = [];
    connectFailure = null;
    connectGate = null;
    when(
      () => repository.connect(
        interaction: any(named: "interaction"),
        cancel: any(named: "cancel"),
      ),
    ).thenAnswer((invocation) async {
      cancels.add(invocation.namedArguments[#cancel] as OmnioConnectCancel);
      await connectGate?.future;
      final failure = connectFailure;
      if (failure != null) throw failure;
      connected.add(invocation.namedArguments[#interaction] as OmnioInteractionResponse);
      return OmnioSession(connection: connection, failureReporter: failureReporter);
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

  OmnioVoiceCubit build({
    Duration stopTimeout = const Duration(seconds: 3),
    Duration readyTimeout = const Duration(seconds: 15),
    Duration inactiveGrace = const Duration(seconds: 30),
    Duration summaryToolTimeout = const Duration(seconds: 8),
  }) {
    final cubit = OmnioVoiceCubit(
      repository: repository,
      summaryRepository: summaries,
      orchestratorService: orchestrator,
      lifecycleSource: lifecycle,
      computer: const OnlyComputer(bridgeId: "bridge-a"),
      sessionId: "orchestrator",
      stopTimeout: stopTimeout,
      readyTimeout: readyTimeout,
      inactiveGrace: inactiveGrace,
      summaryToolTimeout: summaryToolTimeout,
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

  test("a tool this client doesn't know, or bad arguments, is answered with an error", () async {
    await startLive();

    connection
      ..receive('{"type":"tool_call","call_id":"c-1","name":"book_flight","arguments":"{}"}')
      ..receive('{"type":"tool_call","call_id":"c-2","name":"ask_orchestrator","arguments":"{}"}');
    await pumpEventQueue();

    expect(connection.sent, [
      {"type": "tool_result", "call_id": "c-1", "error": "Unknown tool."},
      {"type": "tool_result", "call_id": "c-2", "error": "The tool arguments were not valid."},
    ]);
    verifyNever(
      () => orchestrator.ask(
        sessionId: any(named: "sessionId"),
        message: any(named: "message"),
        cancel: any(named: "cancel"),
      ),
    );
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

  test("a failed peer connection ends the session with the failing step", () async {
    const failure = OmnioConnectFailure(
      fault: OmnioConnectStepFault(step: OmnioConnectStep.iceGathering),
      iceGathering: OmnioIceGathering.timedOut,
      relayCandidates: 0,
    );
    connectFailure = OmnioConnectException(failure: failure, cause: TimeoutException("ICE gathering"));
    final cubit = build();

    await cubit.start();

    expect(
      cubit.state,
      isA<OmnioVoiceEnded>().having(
        (state) => state.endReason,
        "endReason",
        isA<OmnioVoiceConnectFailed>().having((reason) => reason.failure, "failure", same(failure)),
      ),
    );
  });

  test("a retry creates a new interaction rather than reusing the single-use key", () async {
    connectFailure = _offerRefused(statusCode: 503);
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

  test("closing mid-conversation stops the interaction and closes the connection", () async {
    final cubit = await startLive();

    await cubit.close();

    expect(connection.sent, [
      {"type": "stop"},
    ]);
    expect(connection.closed, isTrue);
  });

  test("going to the background ends a live call with its own reason; a passing inactive keeps it", () async {
    final cubit = await startLive();

    lifecycle.states.add(LifecycleState.inactive);
    await pumpEventQueue();
    expect(cubit.state, isA<OmnioVoiceLive>());

    lifecycle.states.add(LifecycleState.hidden);
    await pumpEventQueue();

    expect(
      cubit.state,
      isA<OmnioVoiceEnded>().having((state) => state.endReason, "endReason", isA<OmnioVoiceBackgrounded>()),
    );
    expect(connection.sent, [
      {"type": "stop"},
    ]);
    expect(connection.closed, isTrue);
  });

  test("going to the background during setup cancels the attempt and closes what it opened late", () async {
    connectGate = Completer<void>();
    final cubit = build();
    final start = cubit.start();
    await pumpEventQueue();
    expect(cancels.single.isCancelled, isFalse);

    lifecycle.states.add(LifecycleState.paused);
    await pumpEventQueue();

    expect(cancels.single.isCancelled, isTrue);
    expect(
      cubit.state,
      isA<OmnioVoiceEnded>().having((state) => state.endReason, "endReason", isA<OmnioVoiceBackgrounded>()),
    );
    connectGate?.complete();
    await start;
    await pumpEventQueue();
    expect(connection.closed, isTrue);
    expect(cubit.state, isA<OmnioVoiceEnded>());
  });

  test("closing during setup cancels the attempt and closes what it opened late", () async {
    connectGate = Completer<void>();
    final cubit = build();
    final start = cubit.start();
    await pumpEventQueue();

    await cubit.close();
    expect(cancels.single.isCancelled, isTrue);

    connectGate?.complete();
    await start;
    await pumpEventQueue();
    expect(connection.closed, isTrue);
  });

  test("a connection that never gets ready ends after the ready timeout", () async {
    final cubit = build(readyTimeout: const Duration(milliseconds: 20));
    await cubit.start();
    expect(cubit.state, isA<OmnioVoiceConnecting>());

    await Future<void>.delayed(const Duration(milliseconds: 60));

    expect(
      cubit.state,
      isA<OmnioVoiceEnded>().having((state) => state.endReason, "endReason", isA<OmnioVoiceReadyTimeout>()),
    );
    expect(connection.closed, isTrue);
  });

  test("the ready timeout no longer applies once Omnio is ready", () async {
    final cubit = build(readyTimeout: const Duration(milliseconds: 20));
    await cubit.start();
    connection.receive('{"type":"interaction_ready","interaction_id":"i-1"}');
    await pumpEventQueue();

    await Future<void>.delayed(const Duration(milliseconds: 60));

    expect(cubit.state, isA<OmnioVoiceLive>());
  });

  group("logs", () {
    late _RecordingSink sink;

    setUp(() {
      sink = _RecordingSink();
      setLogSink(sink: sink);
      addTearDown(() => setLogSink(sink: const StdoutLogSink()));
    });

    test("keep Omnio's free text out of error, rejection and end messages", () async {
      await startLive();

      connection
        ..receive(
          '{"type":"message_rejected","reason":"invalid_message","message":"$_marker","message_type":"state"}',
        )
        ..receive('{"type":"error","error_code":500,"error_type":"internal","error_message":"$_marker"}')
        ..receive('{"type":"interaction_ended","reason":"error","message":"$_marker"}');
      await pumpEventQueue();

      expect(sink.text, contains("internal"));
      expect(sink.text, isNot(contains(_marker)));
    });

    test("keep a refused request's body out and log its status", () async {
      when(
        () => repository.createInteraction(primer: any(named: "primer")),
      ).thenThrow(ApiError.nonSuccessCode(errorCode: 403, rawErrorString: _marker));
      final cubit = build();

      await cubit.start();

      expect(cubit.state, isA<OmnioVoiceEnded>());
      expect(sink.text, contains("403"));
      expect(sink.text, isNot(contains(_marker)));
    });

    test("log a failed connect's step, status and ICE diagnostics", () async {
      connectFailure = _offerRefused(statusCode: 400);
      final cubit = build();

      await cubit.start();

      expect(cubit.state, isA<OmnioVoiceEnded>());
      expect(sink.text, contains("offer refused with HTTP 400"));
      expect(sink.text, contains("ICE gathering complete"));
      expect(sink.text, contains("2 relay candidates"));
    });

    test("keep a failed connect's cause out, and send no failure report", () async {
      connectFailure = const OmnioConnectException(
        failure: OmnioConnectFailure(
          fault: OmnioConnectStepFault(step: OmnioConnectStep.offerSend),
          iceGathering: OmnioIceGathering.complete,
          relayCandidates: 2,
        ),
        cause: FormatException("Bearer MARKER-key, a=candidate:MARKER-sdp"),
      );
      final cubit = build();

      await cubit.start();

      final formatted = sink.records.map((record) => record.formatted).join("\n");
      expect(formatted, isNot(contains("MARKER-key")));
      expect(formatted, isNot(contains("MARKER-sdp")));
      expect(
        formatted,
        contains("offerSend failed (FormatException), ICE gathering complete, 2 relay candidates"),
      );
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
    });

    test("and failure reports keep a malformed message's text out", () async {
      await startLive();

      connection.receive('{"type":"user_input","text":"$_marker"');
      await pumpEventQueue();

      final reported = verify(
        () => failureReporter.recordFailure(
          error: captureAny(named: "error"),
          stackTrace: any(named: "stackTrace"),
          uniqueIdentifier: "omnio_message_malformed",
          fatal: false,
          reason: any(named: "reason"),
          information: any(named: "information"),
        ),
      ).captured;
      expect(reported.single.toString(), isNot(contains(_marker)));
      expect(sink.text, isNot(contains(_marker)));
    });
  });

  test("a brief inactive keeps the call; a long one ends it", () async {
    final cubit = build(inactiveGrace: const Duration(milliseconds: 20));
    await cubit.start();
    connection.receive('{"type":"interaction_ready","interaction_id":"i-1"}');
    lifecycle.states.add(LifecycleState.inactive);
    await pumpEventQueue();
    lifecycle.states.add(LifecycleState.resumed);
    await Future<void>.delayed(const Duration(milliseconds: 60));
    expect(cubit.state, isA<OmnioVoiceLive>());

    lifecycle.states.add(LifecycleState.inactive);
    await Future<void>.delayed(const Duration(milliseconds: 60));

    expect(
      cubit.state,
      isA<OmnioVoiceEnded>().having((state) => state.endReason, "endReason", isA<OmnioVoiceBackgrounded>()),
    );
    expect(connection.closed, isTrue);
  });

  test("talk again does not start while the app is in the background", () async {
    final cubit = await startLive();
    final closing = Completer<void>();
    connection.closeGate = closing;
    connection.receive('{"type":"interaction_ended","reason":"client_stop","message":null}');
    await pumpEventQueue();

    final retry = cubit.retry();
    lifecycle.states
      ..add(LifecycleState.hidden)
      ..add(LifecycleState.paused);
    await pumpEventQueue();
    closing.complete();
    await retry;
    lifecycle.states.add(LifecycleState.resumed);
    await pumpEventQueue();

    expect(cubit.state, isA<OmnioVoiceEnded>());
    verify(() => repository.createInteraction(primer: any(named: "primer"))).called(1);
  });

  group("summary push", () {
    const ready = '{"type":"interaction_ready","interaction_id":"i-1"}';
    const summaryState = {"type": "state", "name": "conversation_summary", "content": "We shipped."};
    late Completer<VoiceSummaryResponse> summary;

    setUp(() {
      summary = Completer<VoiceSummaryResponse>();
      when(
        () => summaries.summarize(
          computer: const OnlyComputer(bridgeId: "bridge-a"),
          sessionId: "orchestrator",
        ),
      ).thenAnswer((_) => summary.future);
    });

    test("starts on the voice tap and is sent once Omnio is ready, when it came first", () async {
      final cubit = build();
      final start = cubit.start();
      verify(
        () => summaries.summarize(
          computer: const OnlyComputer(bridgeId: "bridge-a"),
          sessionId: "orchestrator",
        ),
      ).called(1);
      summary.complete(const VoiceSummaryResponse.ready(summary: "We shipped.", generationMs: 900));
      await start;
      await pumpEventQueue();
      expect(connection.sent, isEmpty);

      connection
        ..receive(ready)
        ..receive(ready);
      await pumpEventQueue();

      expect(connection.sent, [summaryState]);
    });

    test("is sent once it arrives, when Omnio was ready first", () async {
      await startLive();
      expect(connection.sent, isEmpty);

      summary.complete(const VoiceSummaryResponse.ready(summary: "We shipped.", generationMs: 900));
      await pumpEventQueue();
      connection.receive(ready);
      await pumpEventQueue();

      expect(connection.sent, [summaryState]);
    });

    test("is not sent after a stop", () async {
      final cubit = await startLive();
      cubit.stop();

      summary.complete(const VoiceSummaryResponse.ready(summary: "We shipped.", generationMs: 900));
      await pumpEventQueue();

      expect(connection.sent, [
        {"type": "stop"},
      ]);
    });

    test("is not sent when it arrives after the session ended", () async {
      final cubit = await startLive();
      connection.receive('{"type":"interaction_ended","reason":"client_stop","message":null}');
      await pumpEventQueue();
      expect(cubit.state, isA<OmnioVoiceEnded>());

      summary.complete(const VoiceSummaryResponse.ready(summary: "We shipped.", generationMs: 900));
      await pumpEventQueue();

      expect(connection.sent, isEmpty);
    });

    test("is cut to 3,500 bytes", () async {
      await startLive();

      summary.complete(VoiceSummaryResponse.ready(summary: "é" * 3000, generationMs: 900));
      await pumpEventQueue();

      final content = connection.sent.single["content"] as String;
      expect(utf8.encode(content).length, lessThanOrEqualTo(3500));
      expect(content, startsWith("éé"));
    });

    test("get_conversation_summary answers with the summary", () async {
      await startLive();
      connection.receive('{"type":"tool_call","call_id":"c-1","name":"get_conversation_summary","arguments":"{}"}');
      await pumpEventQueue();
      expect(connection.sent, isEmpty);

      summary.complete(const VoiceSummaryResponse.ready(summary: "We shipped.", generationMs: 900));
      await pumpEventQueue();

      expect(
        connection.sent,
        containsAll([
          summaryState,
          {"type": "tool_result", "call_id": "c-1", "result": "We shipped."},
        ]),
      );
    });

    test("get_conversation_summary falls back when the summary takes too long", () async {
      final cubit = build(summaryToolTimeout: const Duration(milliseconds: 20));
      await cubit.start();
      connection
        ..receive(ready)
        ..receive('{"type":"tool_call","call_id":"c-1","name":"get_conversation_summary","arguments":"{}"}');

      await Future<void>.delayed(const Duration(milliseconds: 60));

      expect(connection.sent, [
        {
          "type": "tool_result",
          "call_id": "c-1",
          "result": "Summary not ready; rely on the recent messages you already have.",
        },
      ]);
      cubit.stop();
      connection.receive('{"type":"interaction_ended","reason":"client_stop","message":null}');
      await pumpEventQueue();
      expect(
        cubit.state,
        isA<OmnioVoiceEnded>()
            .having((state) => state.metrics.summaryToolCalls, "summaryToolCalls", 1)
            .having((state) => state.metrics.summaryToolTimeouts, "summaryToolTimeouts", 1),
      );
    });
  });

  group("ask_orchestrator", () {
    const ask =
        r'{"type":"tool_call","call_id":"c-1","name":"ask_orchestrator","arguments":"{\"message\":\"Run the tests\"}"}';

    test("answers at once, then relays the Orchestrator's reply as a system event", () async {
      final reply = Completer<String?>();
      when(
        () => orchestrator.ask(
          sessionId: "orchestrator",
          message: "Run the tests",
          cancel: any(named: "cancel"),
        ),
      ).thenAnswer((_) => reply.future);
      await startLive();

      connection.receive(ask);
      await pumpEventQueue();
      expect(connection.sent, [
        {
          "type": "tool_result",
          "call_id": "c-1",
          "result": "Sent to the Orchestrator; its reply will follow as a system event.",
        },
      ]);

      reply.complete("All 12 pass.");
      await pumpEventQueue();

      expect(connection.sent.last, {
        "type": "event",
        "source": "system",
        "content": "Orchestrator replied: All 12 pass.",
      });
    });

    test("a turn with no answer says so; a message that can't be sent says so", () async {
      when(
        () => orchestrator.ask(
          sessionId: "orchestrator",
          message: "Run the tests",
          cancel: any(named: "cancel"),
        ),
      ).thenAnswer((_) async => null);
      await startLive();
      connection.receive(ask);
      await pumpEventQueue();
      expect(connection.sent.last, {
        "type": "event",
        "source": "system",
        "content": "The Orchestrator finished without an answer.",
      });

      when(
        () => orchestrator.ask(
          sessionId: "orchestrator",
          message: "Run the tests",
          cancel: any(named: "cancel"),
        ),
      ).thenAnswer((_) async => throw ApiError.generic());
      connection.receive(ask);
      await pumpEventQueue();

      expect(connection.sent.last, {
        "type": "event",
        "source": "system",
        "content": "The message to the Orchestrator could not be sent.",
      });
    });

    for (final (ending, end) in <(String, Future<void> Function(OmnioVoiceCubit))>[
      (
        "a stop",
        (cubit) async {
          cubit.stop();
          connection.receive('{"type":"interaction_ended","reason":"client_stop","message":null}');
        },
      ),
      ("an error", (_) => connection.incoming.close()),
      ("closing the sheet", (cubit) => cubit.close()),
    ]) {
      test("ending the session with $ending cancels a pending ask", () async {
        when(
          () => orchestrator.ask(
            sessionId: "orchestrator",
            message: "Run the tests",
            cancel: any(named: "cancel"),
          ),
        ).thenAnswer((_) => Completer<String?>().future);
        final cubit = await startLive();
        connection.receive(ask);
        await pumpEventQueue();
        final cancel =
            verify(
                  () => orchestrator.ask(
                    sessionId: "orchestrator",
                    message: "Run the tests",
                    cancel: captureAny(named: "cancel"),
                  ),
                ).captured.single
                as OmnioConnectCancel;
        expect(cancel.isCancelled, isFalse);

        await end(cubit);
        await pumpEventQueue();

        expect(cancel.isCancelled, isTrue);
      });
    }

    test("a call that arrives after Stop sends nothing to the Orchestrator", () async {
      final cubit = await startLive();
      cubit.stop();

      connection.receive(ask);
      await pumpEventQueue();

      verifyNever(
        () => orchestrator.ask(
          sessionId: any(named: "sessionId"),
          message: any(named: "message"),
          cancel: any(named: "cancel"),
        ),
      );
      expect(connection.sent.last, {"type": "tool_result", "call_id": "c-1", "error": "The conversation is ending."});
    });

    test("closing the sheet sends nothing after stop", () async {
      final summary = Completer<VoiceSummaryResponse>();
      final reply = Completer<String?>();
      when(
        () => summaries.summarize(
          computer: const OnlyComputer(bridgeId: "bridge-a"),
          sessionId: "orchestrator",
        ),
      ).thenAnswer((_) => summary.future);
      when(
        () => orchestrator.ask(
          sessionId: "orchestrator",
          message: "Run the tests",
          cancel: any(named: "cancel"),
        ),
      ).thenAnswer((_) => reply.future);
      final cubit = await startLive();
      connection.receive(ask);
      await pumpEventQueue();
      connection.sent.clear();

      summary.complete(const VoiceSummaryResponse.ready(summary: "We shipped.", generationMs: 900));
      reply.complete("Done.");
      await cubit.close();
      await pumpEventQueue();

      expect(connection.sent, [
        {"type": "stop"},
      ]);
    });

    test("a reply that comes after the session ended is dropped", () async {
      final reply = Completer<String?>();
      when(
        () => orchestrator.ask(
          sessionId: "orchestrator",
          message: "Run the tests",
          cancel: any(named: "cancel"),
        ),
      ).thenAnswer((_) => reply.future);
      final cubit = await startLive();
      connection.receive(ask);
      await pumpEventQueue();
      cubit.stop();
      connection.receive('{"type":"interaction_ended","reason":"client_stop","message":null}');
      await pumpEventQueue();
      final sentBefore = connection.sent.length;

      reply.complete("Late.");
      await pumpEventQueue();

      expect(connection.sent, hasLength(sentBefore));
    });
  });

  test("metrics follow the conversation", () async {
    when(
      () => summaries.summarize(
        computer: const OnlyComputer(bridgeId: "bridge-a"),
        sessionId: "orchestrator",
      ),
    ).thenAnswer(
      (_) async => const VoiceSummaryResponse.ready(summary: "We shipped.", generationMs: 900),
    );
    when(
      () => orchestrator.ask(
        sessionId: "orchestrator",
        message: "Go",
        cancel: any(named: "cancel"),
      ),
    ).thenAnswer((_) async => null);
    final cubit = build();
    await cubit.start();
    connection
      ..receive('{"type":"agent_output_start","output_index":0}')
      ..receive('{"type":"interaction_ready","interaction_id":"i-1"}');
    await pumpEventQueue();
    connection
      ..receive('{"type":"state_rejected","reason":"too_long","name":"conversation_summary","message":"x"}')
      ..receive('{"type":"playback_position","output_index":0,"played_s":0.0,"done":false}')
      ..receive('{"type":"playback_position","output_index":0,"played_s":0.4,"done":false}')
      ..receive('{"type":"agent_output_cancel","output_index":0,"cause":"user"}')
      ..receive('{"type":"agent_output_cancel","output_index":1,"cause":"agent"}')
      ..receive(r'{"type":"tool_call","call_id":"c-1","name":"ask_orchestrator","arguments":"{\"message\":\"Go\"}"}')
      ..receive('{"type":"interaction_ended","reason":"client_stop","message":null}');
    await pumpEventQueue();

    final metrics = switch (cubit.state) {
      OmnioVoiceEnded(:final metrics) => metrics,
      _ => fail("not ended: ${cubit.state}"),
    };
    expect(metrics.firstAgentOutput, isNotNull);
    expect(metrics.firstAudio, isNotNull);
    expect(metrics.summaryGeneration, const Duration(milliseconds: 900));
    expect(metrics.summaryInContext, isNotNull);
    expect(metrics.summaryRejected, isTrue);
    expect(metrics.firstSentenceBeforeSummary, isTrue);
    expect(metrics.summaryToolCalls, 0);
    expect(metrics.summaryToolTimeouts, 0);
    expect(metrics.askOrchestratorCalls, 1);
    expect(metrics.interruptions, 1);
  });

  test("summary and Orchestrator text stay out of the logs", () async {
    final sink = _RecordingSink();
    setLogSink(sink: sink);
    addTearDown(() => setLogSink(sink: const StdoutLogSink()));
    when(
      () => summaries.summarize(
        computer: const OnlyComputer(bridgeId: "bridge-a"),
        sessionId: "orchestrator",
      ),
    ).thenAnswer(
      (_) async => const VoiceSummaryResponse.ready(summary: _marker, generationMs: 900),
    );
    when(
      () => orchestrator.ask(
        sessionId: "orchestrator",
        message: _marker,
        cancel: any(named: "cancel"),
      ),
    ).thenAnswer((_) async => _marker);
    final cubit = await startLive();

    connection
      ..receive('{"type":"tool_call","call_id":"c-1","name":"get_conversation_summary","arguments":"{}"}')
      ..receive(
        '{"type":"tool_call","call_id":"c-2","name":"ask_orchestrator","arguments":"{\\"message\\":\\"$_marker\\"}"}',
      );
    await pumpEventQueue();
    await cubit.close();

    expect(connection.sent.where((message) => message["type"] == "event"), hasLength(1));
    expect(sink.text, isNot(contains(_marker)));
  });

  test("talking again leaves the last call's summary deadline behind", () async {
    when(
      () => summaries.summarize(
        computer: const OnlyComputer(bridgeId: "bridge-a"),
        sessionId: "orchestrator",
      ),
    ).thenAnswer((_) => Completer<VoiceSummaryResponse>().future);
    final cubit = build(summaryToolTimeout: const Duration(milliseconds: 30));
    await cubit.start();
    connection
      ..receive('{"type":"interaction_ready","interaction_id":"i-1"}')
      ..receive('{"type":"tool_call","call_id":"c-1","name":"get_conversation_summary","arguments":"{}"}');
    await pumpEventQueue();
    cubit.stop();
    connection.receive('{"type":"interaction_ended","reason":"client_stop","message":null}');
    await pumpEventQueue();

    connection = _FakeOmnioConnection();
    await cubit.retry();
    connection.receive('{"type":"interaction_ready","interaction_id":"i-1"}');
    await Future<void>.delayed(const Duration(milliseconds: 80));
    cubit.stop();
    connection.receive('{"type":"interaction_ended","reason":"client_stop","message":null}');
    await pumpEventQueue();

    expect(
      cubit.state,
      isA<OmnioVoiceEnded>()
          .having((state) => state.metrics.summaryToolCalls, "summaryToolCalls", 0)
          .having((state) => state.metrics.summaryToolTimeouts, "summaryToolTimeouts", 0),
    );
    expect(connection.sent.where((message) => message["type"] == "tool_result"), isEmpty);
  });
}
