import "dart:async";

import "package:mocktail/mocktail.dart";
import "package:sesori_dart_core/sesori_dart_core.dart";
import "package:sesori_dart_core/testing.dart";
import "package:test/test.dart";

final _taken = <String>[];
final _surface = VoiceSurface(
  item: "page",
  take: ({required field, required words}) {
    _taken.add(words);
    return true;
  },
  round: () => const VoiceRound.todo(updatedAt: null),
);
final VoiceFieldId _refine = (surface: _surface, kind: VoiceFieldKind.refineNote, id: "page");
final VoiceFieldId _reject = (surface: _surface, kind: VoiceFieldKind.rejectNote, id: "page");

ConnectionStatus _on({required String? computer}) => ConnectionStatus.connectionLost(
  config: ServerConnectionConfig(relayUrl: "relay.test", authToken: "token", bridgeId: computer),
);

void main() {
  late MockConnectionService connection;
  late MockVoiceTranscriptionService service;
  late MockVoiceTranscriptionSession session;
  late FakeAuthSession authSession;
  late VoiceFieldsCubit cubit;

  setUp(() {
    service = MockVoiceTranscriptionService();
    session = stubVoiceTranscriptionService(service: service);
    when(() => service.stopAndTranscribe(session: session))
        .thenAnswer((_) async => afterRecordingResult(transcript: "Shorter"));
    authSession = FakeAuthSession(initialState: AuthState.authenticated(user: testAuthUser()));
    connection = MockConnectionService();
    when(() => connection.currentStatus).thenReturn(_on(computer: "studio"));
    cubit = VoiceFieldsCubit(service: service, connectionService: connection, authSession: authSession);
    addTearDown(authSession.dispose);
    addTearDown(cubit.close);
  });

  test("a field keeps its words until they are taken, and the others stay at rest", () async {
    await cubit.startRecording(field: _refine);
    expect(cubit.state.of(field: _refine), isA<VoiceInputRecording>());
    expect(cubit.state.of(field: _reject), isA<VoiceInputIdle>());

    cubit.finish(field: _refine);
    await pumpEventQueue();
    expect(
      cubit.state.of(field: _refine),
      isA<VoiceInputCompleted>().having((state) => state.transcript, "transcript", "Shorter"),
    );
    verifyNever(() => service.close(session: session));

    cubit.acknowledgeOutcome(field: _refine);
    expect(cubit.state.dictations, isEmpty);
    await pumpEventQueue();
    verify(() => service.close(session: session)).called(1);
  });

  test("a recording does not wait for the next recorder to warm up", () async {
    final started = Completer<void>();
    when(() => service.start(session: session)).thenAnswer((_) => started.future);
    cubit.prepare();
    final recording = cubit.startRecording(field: _refine);
    await pumpEventQueue();
    verify(() => service.prewarm(session: session)).called(1);

    started.complete();
    await recording;
    verify(() => service.prewarm(session: session)).called(1);
  });

  test("words go to their own opening of a text only, and are kept once it closed", () {
    _taken.clear();
    cubit.deliver(field: _refine, words: "Shorter");
    expect(_taken, ["Shorter"]);
    final closed = VoiceSurface(
      item: "page",
      take: ({required field, required words}) => fail("closed"),
      round: () => null,
    )..close();
    final VoiceFieldId late = (surface: closed, kind: VoiceFieldKind.note, id: "page");
    cubit
      ..deliver(field: late, words: "Late")
      ..deliver(field: late, words: "Later");
    expect(cubit.state.homelessWords, [
      (words: "Late", reason: HomelessReason.closed),
      (words: "Later", reason: HomelessReason.closed),
    ]);
    cubit.dropHomelessWords(words: (words: "Late", reason: HomelessReason.closed));
    expect(cubit.state.homelessWords, [(words: "Later", reason: HomelessReason.closed)]);
  });

  for (final (computer, reason) in [
    ("office", HomelessReason.elsewhere),
    ("studio", HomelessReason.closed),
    (null, HomelessReason.closed),
  ]) {
    test("lost words know that the computer is now $computer", () async {
      final surface = VoiceSurface(item: "other", take: ({required field, required words}) => false, round: () => null);
      final VoiceFieldId field = (surface: surface, kind: VoiceFieldKind.note, id: "other");
      await cubit.startRecording(field: field);
      when(() => connection.currentStatus).thenReturn(_on(computer: computer));
      cubit.deliver(field: field, words: "Late");
      expect(cubit.state.homelessWords, [(words: "Late", reason: reason)]);
    });
  }

  test("a recording still running stays with the opening it was started on", () async {
    final first = VoiceSurface(
      item: "page",
      take: ({required field, required words}) => true,
      round: () => const VoiceRound.todo(updatedAt: null),
    );
    final VoiceFieldId field = (surface: first, kind: VoiceFieldKind.note, id: "page");
    await cubit.startRecording(field: field);
    final next = VoiceSurface(
      item: "page",
      take: ({required field, required words}) => true,
      round: () => const VoiceRound.todo(updatedAt: null),
    );
    cubit.open(surface: next);
    expect(cubit.state.dictations.keys, [field]);
    expect(first.take(field: field, words: "Late"), isFalse);
  });

  for (final (description, ended) in [
    ("signing out", const AuthState.unauthenticated()),
    ("a session that ends by itself", const AuthState.unauthenticated(sessionEnded: true)),
    ("another account taking over", AuthState.authenticated(user: testAuthUser().copyWith(id: "user-2"))),
  ]) {
    test("$description ends every dictation without its words", () async {
      await cubit.startRecording(field: _refine);
      await cubit.startRecording(field: _reject);
      final closed = VoiceSurface(
        item: "page",
        take: ({required field, required words}) => fail("closed"),
        round: () => null,
      )..close();
      cubit.deliver(field: (surface: closed, kind: VoiceFieldKind.note, id: "page"), words: "Late");
      authSession.emit(ended);
      await pumpEventQueue();
      expect(cubit.state.homelessWords, isEmpty);
      expect(cubit.state.dictations, isEmpty);
      verify(() => service.close(session: session)).called(2);
      verifyNever(() => service.stopAndTranscribe(session: session));
    });
  }
}
