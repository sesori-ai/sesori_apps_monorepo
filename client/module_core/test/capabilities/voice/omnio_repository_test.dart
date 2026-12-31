import "package:mocktail/mocktail.dart";
import "package:sesori_dart_core/sesori_dart_core.dart";
import "package:sesori_dart_core/testing.dart";
import "package:sesori_persistence/sesori_persistence.dart";
import "package:sesori_shared/sesori_shared.dart";
import "package:test/test.dart";

class _MockOmnioApi() extends Mock implements OmnioApi;

class _MockSessionApi() extends Mock implements SessionApi;

class _MockPersisterRepository() extends Mock implements PersisterRepository;

class _MockOmnioTransport() extends Mock implements OmnioTransport;

void main() {
  setUpAll(() => registerFallbackValue(const OnlyComputer(bridgeId: null)));

  late _MockOmnioApi api;
  late _MockSessionApi sessionApi;
  late _MockPersisterRepository persister;
  late OmnioRepository repository;
  bool? stored;

  setUp(() {
    api = _MockOmnioApi();
    sessionApi = _MockSessionApi();
    persister = _MockPersisterRepository();
    stored = null;
    when(
      () => persister.readBoolOrDefault(key: BoolPreferenceKey.voiceOmnioEnabled, defaultValue: false),
    ).thenAnswer((_) async => stored ?? false);
    when(
      () => persister.writeBool(
        key: BoolPreferenceKey.voiceOmnioEnabled,
        value: any(named: "value"),
      ),
    ).thenAnswer((
      invocation,
    ) async {
      stored = invocation.namedArguments[#value] as bool;
    });
    repository = OmnioRepository(
      api: api,
      sessionApi: sessionApi,
      persister: persister,
      transport: _MockOmnioTransport(),
      failureReporter: MockFailureReporter(),
    );
  });

  test("access follows the server, and a failed check counts as not allowed", () async {
    when(() => api.access()).thenAnswer((_) async => ApiResponse.success(const OmnioAccessResponse(allowed: true)));
    expect(await repository.isAllowed(), isTrue);

    when(() => api.access()).thenAnswer((_) async => ApiResponse.error(ApiError.notAuthenticated()));
    expect(await repository.isAllowed(), isFalse);
  });

  test("the switch starts from its stored value, then follows every change", () async {
    stored = true;
    final values = <bool>[];
    final subscription = repository.watchEnabled().listen(values.add);
    addTearDown(subscription.cancel);
    await pumpEventQueue();

    await repository.setEnabled(enabled: false);
    await pumpEventQueue();

    expect(values, [true, false]);
    expect(stored, isFalse);
  });

  test("the primer comes from the newest stored messages", () async {
    when(
      () => sessionApi.getMessages(
        computer: any(named: "computer"),
        sessionId: "orchestrator",
        limit: 20,
        before: null,
        storedOnly: true,
      ),
    ).thenAnswer(
      (_) async => ApiResponse.success(
        MessageWithPartsResponse(
          messages: [testMessageWithParts(id: "m-1")],
          nextCursor: null,
          replayedPromptDefaults: null,
          userMessagesBefore: null,
          promptBefore: null,
          cannotContinueMessage: null,
        ),
      ),
    );

    final primer = await repository.readPrimer(sessionId: "orchestrator");

    expect(primer.map((message) => message.role), [OmnioPrimerRole.assistant]);
  });
}
