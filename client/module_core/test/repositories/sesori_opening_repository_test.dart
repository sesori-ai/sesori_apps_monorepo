import "package:mocktail/mocktail.dart";
import "package:sesori_dart_core/sesori_dart_core.dart";
import "package:sesori_persistence/sesori_persistence.dart";
import "package:test/test.dart";

class _MockPersister() extends Mock implements PersisterRepository;

void main() {
  late _MockPersister storage;
  late SesoriOpeningRepository repository;

  setUpAll(() => registerFallbackValue(const SesoriOpeningDoneKey(sessionId: "fallback")));

  setUp(() {
    storage = _MockPersister();
    repository = SesoriOpeningRepository(persister: storage);
  });

  test("marking a chat done stores true under that chat's key", () async {
    when(
      () => storage.writeBool(
        key: any(named: "key"),
        value: any(named: "value"),
      ),
    ).thenAnswer((_) async {});

    await repository.markDone(sessionId: "ses/1");

    final key =
        verify(() => storage.writeBool(key: captureAny(named: "key"), value: true)).captured.single
            as BoolPersistenceKey;
    expect(key.storageKey, "sesori_opening_done_v1:ses%2F1");
  });

  test("marking a chat done tells whoever listens", () async {
    when(
      () => storage.writeBool(
        key: any(named: "key"),
        value: any(named: "value"),
      ),
    ).thenAnswer((_) async {});
    final done = repository.doneSessions.first;

    await repository.markDone(sessionId: "ses-1");

    expect(await done, "ses-1");
  });

  test("reads back whether the chat is done, false when nothing is stored", () async {
    when(
      () => storage.readBoolOrDefault(key: any(named: "key"), defaultValue: false),
    ).thenAnswer(
      (invocation) async => (invocation.namedArguments[#key] as BoolPersistenceKey).storageKey.endsWith("done"),
    );

    expect(await repository.isDone(sessionId: "done"), isTrue);
    expect(await repository.isDone(sessionId: "fresh"), isFalse);
  });

  test("a failed read counts as not done, so the opening still shows", () async {
    when(
      () => storage.readBoolOrDefault(key: any(named: "key"), defaultValue: false),
    ).thenThrow(Exception("SQL unavailable"));

    expect(await repository.isDone(sessionId: "ses-1"), isFalse);
  });

  test("a failed write is logged, not thrown", () async {
    when(
      () => storage.writeBool(
        key: any(named: "key"),
        value: any(named: "value"),
      ),
    ).thenThrow(Exception("SQL unavailable"));

    await expectLater(repository.markDone(sessionId: "ses-1"), completes);
  });
}
