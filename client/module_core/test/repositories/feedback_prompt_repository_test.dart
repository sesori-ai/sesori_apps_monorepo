import "package:mocktail/mocktail.dart";
import "package:sesori_dart_core/sesori_dart_core.dart";
import "package:test/test.dart";

class _MockFeedbackPromptConfigApi() extends Mock implements FeedbackPromptConfigApi;

class _MockFeedbackPromptStorage() extends Mock implements FeedbackPromptStorage;

void main() {
  late _MockFeedbackPromptConfigApi configApi;
  late _MockFeedbackPromptStorage storage;
  late FeedbackPromptRepository repository;

  setUp(() {
    configApi = _MockFeedbackPromptConfigApi();
    storage = _MockFeedbackPromptStorage();
    repository = FeedbackPromptRepository(configApi: configApi, storage: storage);
  });

  void answerValues({bool? enabled, required int? interactionThreshold, required int? cooldownDays}) =>
      when(configApi.fetchValues).thenAnswer(
        (_) async => (enabled: enabled, interactionThreshold: interactionThreshold, cooldownDays: cooldownDays),
      );

  test("uses the remote threshold and cooldown", () async {
    answerValues(interactionThreshold: 4, cooldownDays: 1);

    expect(await repository.readConfig(), _enabled(interactionThreshold: 4, cooldownDays: 1));
  });

  test("never asks after fewer than 3 interactions", () async {
    answerValues(interactionThreshold: 1, cooldownDays: 1);

    expect(await repository.readConfig(), _enabled(interactionThreshold: 3, cooldownDays: 1));
  });

  for (final (name, value) in [("missing", null), ("zero", 0), ("negative", -3)]) {
    test("falls back to 5 interactions and 14 days when both values are $name", () async {
      answerValues(interactionThreshold: value, cooldownDays: value);

      expect(await repository.readConfig(), _enabled(interactionThreshold: 5, cooldownDays: 14));
    });
  }

  test("falls back per value", () async {
    answerValues(interactionThreshold: 0, cooldownDays: 30);

    expect(await repository.readConfig(), _enabled(interactionThreshold: 5, cooldownDays: 30));
  });

  for (final enabled in [null, true]) {
    test("is enabled when the switch is ${enabled ?? "missing"}", () async {
      answerValues(enabled: enabled, interactionThreshold: 4, cooldownDays: 1);

      expect(await repository.readConfig(), _enabled(interactionThreshold: 4, cooldownDays: 1));
    });
  }

  test("is disabled when the switch is off, whatever the other values", () async {
    answerValues(enabled: false, interactionThreshold: 4, cooldownDays: 1);

    expect(await repository.readConfig(), isA<FeedbackPromptDisabled>());
  });

  test("a device without stored progress starts counting from zero, never shown", () async {
    when(storage.read).thenAnswer((_) async => null);

    expect(
      await repository.readState(),
      const FeedbackPromptCounting(pointsBySession: {}, lastShownAt: null, lastUsedOn: null),
    );
  });
}

Matcher _enabled({required int interactionThreshold, required int cooldownDays}) => isA<FeedbackPromptEnabled>()
    .having((config) => config.interactionThreshold, "interactionThreshold", interactionThreshold)
    .having((config) => config.cooldown, "cooldown", Duration(days: cooldownDays));
