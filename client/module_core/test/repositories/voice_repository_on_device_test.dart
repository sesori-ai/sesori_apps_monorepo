import "dart:async";
import "dart:typed_data";

import "package:fake_async/fake_async.dart";
import "package:mocktail/mocktail.dart";
import "package:sesori_dart_core/sesori_dart_core.dart";
import "package:sesori_dart_core/src/api/on_device_speech_api.dart";
import "package:sesori_dart_core/src/capabilities/voice/realtime_voice_client.dart";
import "package:test/test.dart";

class _MockVoiceApi() extends Mock implements VoiceApi;

class _MockRealtimeVoiceClient() extends Mock implements RealtimeVoiceClient;

class _MockOnDeviceSpeechApi() extends Mock implements OnDeviceSpeechApi;

final class _FakeSession() implements OnDeviceSpeechSession {
  final StreamController<OnDeviceSpeechEvent> controller = StreamController<OnDeviceSpeechEvent>();
  final List<Uint8List> sent = [];
  int finishCalls = 0;
  int cancelCalls = 0;

  @override
  Stream<OnDeviceSpeechEvent> get events => controller.stream;

  @override
  void sendAudio({required Uint8List frame}) => sent.add(frame);

  @override
  void finish() => finishCalls++;

  @override
  Future<void> cancel() async => cancelCalls++;
}

void main() {
  late _MockOnDeviceSpeechApi api;
  late _FakeSession session;
  late VoiceRepository repository;
  final frame = Uint8List.fromList([1, 2]);

  setUpAll(() {
    registerFallbackValue(VoiceRealtimeSampleRate.hz16000);
    registerFallbackValue(OnDeviceSpeechEngine.recognizer);
  });

  setUp(() {
    api = _MockOnDeviceSpeechApi();
    session = _FakeSession();
    when(
      () => api.open(
        engine: any(named: "engine"),
        sampleRate: any(named: "sampleRate"),
        preferredWords: any(named: "preferredWords"),
      ),
    ).thenAnswer((_) async => session);
    repository = VoiceRepository(
      api: _MockVoiceApi(),
      realtimeClient: _MockRealtimeVoiceClient(),
      onDeviceSpeechApi: api,
    );
  });

  Future<VoiceRealtimeConnection> open() => repository.openOnDevice(
    useAdvancedModel: false,
    onAdvancedModelUse: null,
    sampleRate: VoiceRealtimeSampleRate.hz16000,
    preferredWords: const ["Sesori"],
  );

  test("is ready at once, and spaces the engine's bare words so they join up", () async {
    final connection = await open();
    final events = <VoiceRealtimeEvent>[];
    connection.events.listen(events.add);

    session.controller
      ..add(const OnDeviceSpeechWords(confirmedDelta: "", provisional: "hel"))
      ..add(const OnDeviceSpeechWords(confirmedDelta: " Hello there. ", provisional: ""))
      ..add(const OnDeviceSpeechWords(confirmedDelta: "", provisional: "how"))
      ..add(const OnDeviceSpeechWords(confirmedDelta: "How are you?", provisional: ""))
      ..add(const OnDeviceSpeechCompleted());
    await pumpEventQueue();

    expect(events.first, isA<VoiceRealtimeReady>());
    final words = events.whereType<VoiceRealtimeWords>().toList();
    expect(words.map((event) => event.provisional), ["hel", "", " how", ""]);
    expect(words.map((event) => event.confirmedDelta).join(), "Hello there. How are you?");
    expect(events.last, isA<VoiceRealtimeCompleted>());
  });

  test("joins formatted segments without a space before punctuation that comes on its own", () async {
    final connection = await open();
    final events = <VoiceRealtimeEvent>[];
    connection.events.listen(events.add);

    session.controller
      ..add(const OnDeviceSpeechWords(confirmedDelta: "Ask Sesori to look", provisional: ""))
      ..add(const OnDeviceSpeechWords(confirmedDelta: "", provisional: ", then"))
      ..add(const OnDeviceSpeechWords(confirmedDelta: ", then stop", provisional: ""))
      ..add(const OnDeviceSpeechWords(confirmedDelta: ".", provisional: ""))
      ..add(const OnDeviceSpeechWords(confirmedDelta: ".NET comes next.", provisional: ""))
      ..add(const OnDeviceSpeechCompleted());
    await pumpEventQueue();

    final words = events.whereType<VoiceRealtimeWords>().toList();
    expect(words[1].provisional, ", then");
    expect(words.map((event) => event.confirmedDelta).join(), "Ask Sesori to look, then stop. .NET comes next.");
  });

  test("adds no space before Chinese or Japanese, which don't use them", () async {
    final connection = await open();
    final events = <VoiceRealtimeEvent>[];
    connection.events.listen(events.add);

    session.controller
      ..add(const OnDeviceSpeechWords(confirmedDelta: "こんにちは。", provisional: ""))
      ..add(const OnDeviceSpeechWords(confirmedDelta: "元気ですか", provisional: ""))
      ..add(const OnDeviceSpeechCompleted());
    await pumpEventQueue();

    final words = events.whereType<VoiceRealtimeWords>();
    expect(words.map((event) => event.confirmedDelta).join(), "こんにちは。元気ですか");
  });

  test("an engine failure is a recording failure that keeps its reason, so nothing offers a retry", () async {
    final connection = await open();
    final events = <VoiceRealtimeEvent>[];
    connection.events.listen(events.add);

    session.controller.add(const OnDeviceSpeechFailed(cause: "model gone"));
    await pumpEventQueue();

    final failure = events.last;
    expect(failure, isA<VoiceRealtimeFailed>());
    final error = (failure as VoiceRealtimeFailed).error;
    expect(error, isA<RecordingFailedError>());
    expect((error as RecordingFailedError).innerError, "model gone");
    expect(connection.sendAudio(frame: frame), isFalse);
  });

  test("an engine stream that closes without an ending fails rather than hanging", () async {
    final connection = await open();
    final events = <VoiceRealtimeEvent>[];
    connection.events.listen(events.add);

    await session.controller.close();
    await pumpEventQueue();

    expect(events.last, isA<VoiceRealtimeFailed>());
  });

  test("an engine that stops answering after the last audio fails rather than hanging", () {
    fakeAsync((async) {
      late VoiceRealtimeConnection connection;
      unawaited(open().then((opened) => connection = opened));
      async.flushMicrotasks();
      final events = <VoiceRealtimeEvent>[];
      connection.events.listen(events.add);

      connection.finish();
      async.elapse(const Duration(seconds: 14));
      expect(events.whereType<VoiceRealtimeFailed>(), isEmpty);

      async.elapse(const Duration(seconds: 2));
      expect(events.whereType<VoiceRealtimeFailed>(), hasLength(1));
      expect(session.cancelCalls, 1);
    });
  });

  test("an engine that still delivers words after the last audio gets its time again", () {
    fakeAsync((async) {
      late VoiceRealtimeConnection connection;
      unawaited(open().then((opened) => connection = opened));
      async.flushMicrotasks();
      final events = <VoiceRealtimeEvent>[];
      connection.events.listen(events.add);

      connection.finish();
      async.elapse(const Duration(seconds: 14));
      session.controller.add(const OnDeviceSpeechWords(confirmedDelta: "still here", provisional: ""));
      async.elapse(const Duration(seconds: 14));
      expect(events.whereType<VoiceRealtimeFailed>(), isEmpty);

      async.elapse(const Duration(seconds: 2));
      expect(events.whereType<VoiceRealtimeFailed>(), hasLength(1));
    });
  });

  test("cancelling stops the engine even when nothing ever listened", () async {
    final connection = await open();

    await connection.cancel();

    expect(session.cancelCalls, 1);
    expect(connection.sendAudio(frame: frame), isFalse);
  });

  test("a start that fails is a recording failure, so the dictation can fall back", () async {
    when(
      () => api.open(
        engine: any(named: "engine"),
        sampleRate: any(named: "sampleRate"),
        preferredWords: any(named: "preferredWords"),
      ),
    ).thenAnswer((_) async => throw StateError("busy"));

    await expectLater(open(), throwsA(isA<RecordingFailedError>()));
  });

  test("a start that comes too late fails at once, and its engine is stopped when it arrives", () {
    fakeAsync((async) {
      final opening = Completer<OnDeviceSpeechSession>();
      when(
        () => api.open(
          engine: any(named: "engine"),
          sampleRate: any(named: "sampleRate"),
          preferredWords: any(named: "preferredWords"),
        ),
      ).thenAnswer((_) => opening.future);
      Object? failure;
      unawaited(
        open()
            .catchError((Object error) {
              failure = error;
              return Future<VoiceRealtimeConnection>.error(error);
            })
            .then<void>((_) {}, onError: (_) {}),
      );

      async.elapse(const Duration(seconds: 6));
      expect(failure, isA<RecordingFailedError>());

      opening.complete(session);
      async.flushMicrotasks();
      expect(session.cancelCalls, 1);
    });
  });

  test("a check that fails answers false instead of throwing", () async {
    when(api.prepare).thenAnswer((_) async => throw StateError("channel"));

    expect(await repository.prepareOnDevice(), isFalse);
  });

  group("the advanced model", () {
    late _FakeSession model;
    late List<OnDeviceSpeechEngine> opened;
    late List<VoiceRealtimeEvent> events;
    late List<AdvancedModelUse> uses;
    final first = Uint8List.fromList([1, 1]);
    final second = Uint8List.fromList([2, 2]);
    final third = Uint8List.fromList([3, 3]);

    setUp(() {
      model = _FakeSession();
      opened = [];
      events = [];
      uses = [];
      when(
        () => api.open(
          engine: any(named: "engine"),
          sampleRate: any(named: "sampleRate"),
          preferredWords: any(named: "preferredWords"),
        ),
      ).thenAnswer((call) async {
        final engine = call.namedArguments[#engine];
        if (engine is! OnDeviceSpeechEngine) throw StateError("no engine");
        opened.add(engine);
        return switch (engine) {
          OnDeviceSpeechEngine.advancedModel => model,
          OnDeviceSpeechEngine.recognizer => session,
        };
      });
    });

    Future<VoiceRealtimeConnection> openModel() async {
      final connection = await repository.openOnDevice(
        useAdvancedModel: true,
        onAdvancedModelUse: ({required use}) => uses.add(use),
        sampleRate: VoiceRealtimeSampleRate.hz16000,
        preferredWords: const ["Sesori"],
      );
      connection.events.listen(events.add);
      await pumpEventQueue();
      return connection;
    }

    /// The words on screen after each update.
    List<String> shown() => events.whereType<VoiceRealtimeWords>().map((event) => event.provisional).toList();

    String confirmed() => events.whereType<VoiceRealtimeWords>().map((event) => event.confirmedDelta).join();

    void say({required _FakeSession engine, required String confirmed, required String provisional}) =>
        engine.controller.add(OnDeviceSpeechWords(confirmedDelta: confirmed, provisional: provisional));

    test("shows its words as they come and confirms them all at the end, without the recognizer", () async {
      final connection = await openModel();
      connection.sendAudio(frame: first);
      say(engine: model, confirmed: "Hello there.", provisional: "");
      say(engine: model, confirmed: "", provisional: "How are");
      await pumpEventQueue();
      expect(confirmed(), isEmpty);

      connection.finish();
      say(engine: model, confirmed: "How are you?", provisional: "");
      model.controller.add(const OnDeviceSpeechCompleted());
      await pumpEventQueue();

      expect(shown(), ["Hello there.", "Hello there. How are", "Hello there. How are you?", ""]);
      expect(confirmed(), "Hello there. How are you?");
      expect(events.last, isA<VoiceRealtimeCompleted>());
      expect(opened, [OnDeviceSpeechEngine.advancedModel]);
      expect(uses, [AdvancedModelUse.used]);
    });

    test("one that fails to start leaves the whole dictation to the recognizer", () async {
      when(
        () => api.open(
          engine: OnDeviceSpeechEngine.advancedModel,
          sampleRate: any(named: "sampleRate"),
          preferredWords: any(named: "preferredWords"),
        ),
      ).thenAnswer(
        (_) async =>
            throw const AdvancedModelNotReady(use: AdvancedModelUse.notDownloaded, innerError: "model status 1"),
      );

      final connection = await openModel();
      connection.sendAudio(frame: first);
      say(engine: session, confirmed: "Hello", provisional: "");
      await pumpEventQueue();

      expect(session.sent, [first]);
      expect(confirmed(), "Hello");
      expect(uses, [AdvancedModelUse.notDownloaded]);
    });

    test("one that stops midway hands all the audio over, and the words never get shorter", () async {
      final connection = await openModel();
      connection
        ..sendAudio(frame: first)
        ..sendAudio(frame: second);
      say(engine: model, confirmed: "One two", provisional: "three");
      model.controller.add(const OnDeviceSpeechFailed(cause: "error 9"));
      await pumpEventQueue();
      connection.sendAudio(frame: third);

      expect(session.sent, [first, second, third]);
      expect(uses, [AdvancedModelUse.used], reason: "The words on screen are still the model's.");
      say(engine: session, confirmed: "", provisional: "One");
      say(engine: session, confirmed: "One two three four", provisional: "");
      await pumpEventQueue();
      expect(shown(), ["One two three", "One two three four"]);
      expect(uses.last, AdvancedModelUse.failed);

      connection.finish();
      expect(session.finishCalls, 1);
      session.controller.add(const OnDeviceSpeechCompleted());
      await pumpEventQueue();
      expect(confirmed(), "One two three four");
      expect(events.last, isA<VoiceRealtimeCompleted>());
    });

    test("audio that arrives while the recognizer opens is not lost", () async {
      final opening = Completer<OnDeviceSpeechSession>();
      when(
        () => api.open(
          engine: OnDeviceSpeechEngine.recognizer,
          sampleRate: any(named: "sampleRate"),
          preferredWords: any(named: "preferredWords"),
        ),
      ).thenAnswer((_) => opening.future);
      final connection = await openModel();
      connection.sendAudio(frame: first);
      model.controller.add(const OnDeviceSpeechFailed(cause: "error 9"));
      await pumpEventQueue();

      connection
        ..sendAudio(frame: second)
        ..finish();
      opening.complete(session);
      await pumpEventQueue();

      expect(session.sent, [first, second]);
      expect(session.finishCalls, 1);
    });

    test("one that ends by itself while the user still speaks hands over", () async {
      final connection = await openModel();
      connection.sendAudio(frame: first);
      say(engine: model, confirmed: "One", provisional: "");
      model.controller.add(const OnDeviceSpeechCompleted());
      await pumpEventQueue();

      expect(session.sent, [first]);
      expect(events.whereType<VoiceRealtimeCompleted>(), isEmpty);
    });

    // Leaving the app releases the dictation, and the model may not run in the background.
    test("one that is refused after the release, as in the background, hands over and finishes", () async {
      final connection = await openModel();
      connection
        ..sendAudio(frame: first)
        ..finish();
      model.controller.add(const OnDeviceSpeechFailed(cause: "error 30"));
      await pumpEventQueue();
      expect(session.sent, [first]);
      expect(session.finishCalls, 1);

      say(engine: session, confirmed: "One two", provisional: "");
      session.controller.add(const OnDeviceSpeechCompleted());
      await pumpEventQueue();
      expect(confirmed(), "One two");
      expect(events.last, isA<VoiceRealtimeCompleted>());
    });

    test("one that stays silent after the release hands over after 5 seconds", () {
      fakeAsync((async) {
        late VoiceRealtimeConnection connection;
        unawaited(openModel().then((opened) => connection = opened));
        async.elapse(const Duration(milliseconds: 1));
        connection
          ..sendAudio(frame: first)
          ..finish();

        async.elapse(const Duration(milliseconds: 4900));
        expect(session.sent, isEmpty);
        async.elapse(const Duration(milliseconds: 200));
        expect(model.cancelCalls, 1);
        expect(session.sent, [first]);
        expect(session.finishCalls, 1);
      });
    });

    test("a replay without words keeps those on screen, ending as cut off", () async {
      final connection = await openModel();
      connection
        ..sendAudio(frame: first)
        ..finish();
      say(engine: model, confirmed: "One two", provisional: "");
      model.controller.add(const OnDeviceSpeechFailed(cause: "error 9"));
      await pumpEventQueue();
      session.controller.add(const OnDeviceSpeechCompleted());
      await pumpEventQueue();

      expect(shown().last, "One two");
      expect(events.last, isA<VoiceRealtimeFailed>());
    });

    test("a replay that ends with fewer words keeps those on screen, ending as cut off", () async {
      final connection = await openModel();
      connection
        ..sendAudio(frame: first)
        ..finish();
      say(engine: model, confirmed: "One two three", provisional: "");
      model.controller.add(const OnDeviceSpeechFailed(cause: "error 9"));
      await pumpEventQueue();
      say(engine: session, confirmed: "One", provisional: "");
      session.controller.add(const OnDeviceSpeechCompleted());
      await pumpEventQueue();

      expect(shown().last, "One two three");
      expect(confirmed(), isEmpty);
      expect(uses, [AdvancedModelUse.used]);
      expect(events.last, isA<VoiceRealtimeFailed>());
    });

    test("a recognizer that can't start either keeps the words on screen, ending as cut off", () async {
      when(
        () => api.open(
          engine: OnDeviceSpeechEngine.recognizer,
          sampleRate: any(named: "sampleRate"),
          preferredWords: any(named: "preferredWords"),
        ),
      ).thenAnswer((_) async => throw StateError("busy"));
      final connection = await openModel();
      say(engine: model, confirmed: "One two", provisional: "");
      model.controller.add(const OnDeviceSpeechFailed(cause: "error 9"));
      await pumpEventQueue();

      expect(shown().last, "One two");
      expect(events.last, isA<VoiceRealtimeFailed>());
      expect(connection.sendAudio(frame: first), isFalse);
    });

    test("silence stays an empty dictation once both have heard nothing", () async {
      final connection = await openModel();
      connection.finish();
      model.controller.add(const OnDeviceSpeechCompleted());
      await pumpEventQueue();
      say(engine: session, confirmed: "", provisional: "");
      session.controller.add(const OnDeviceSpeechCompleted());
      await pumpEventQueue();

      expect(confirmed(), isEmpty);
      expect(events.last, isA<VoiceRealtimeCompleted>());
      expect(uses, [AdvancedModelUse.used]);
    });

    test("cancelling while the recognizer opens stops it once it arrives", () async {
      final opening = Completer<OnDeviceSpeechSession>();
      when(
        () => api.open(
          engine: OnDeviceSpeechEngine.recognizer,
          sampleRate: any(named: "sampleRate"),
          preferredWords: any(named: "preferredWords"),
        ),
      ).thenAnswer((_) => opening.future);
      final connection = await openModel();
      model.controller.add(const OnDeviceSpeechFailed(cause: "error 9"));
      await pumpEventQueue();

      await connection.cancel();
      opening.complete(session);
      await pumpEventQueue();

      expect(session.cancelCalls, 1);
      expect(session.sent, isEmpty);
    });
  });
}
