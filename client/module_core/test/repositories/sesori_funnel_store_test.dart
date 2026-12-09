import "package:mocktail/mocktail.dart";
import "package:sesori_dart_core/src/foundation/persistence/persistence_keys.dart";
import "package:sesori_dart_core/src/repositories/sesori_funnel_store.dart";
import "package:sesori_persistence/sesori_persistence.dart";
import "package:test/test.dart";

class _MockPersisterRepository() extends Mock implements PersisterRepository;

void main() {
  setUpAll(() => registerFallbackValue(const SesoriChatPromptsKey()));

  late _MockPersisterRepository persister;
  late SesoriFunnelStore store;
  String? stored;

  setUp(() {
    persister = _MockPersisterRepository();
    stored = null;
    when(() => persister.readString(key: any(named: "key"))).thenAnswer((_) async => stored);
    when(
      () => persister.writeString(
        key: any(named: "key"),
        value: any(named: "value"),
      ),
    ).thenAnswer((invocation) async {
      stored = invocation.namedArguments[#value] as String;
    });
    store = SesoriFunnelStore(persister: persister);
  });

  test("keeps the latest prompts sent to each profile, adding concurrent sends one at a time", () async {
    const limit = SesoriFunnelStore.sentChatPromptsPerProfile;
    await Future.wait([
      for (var i = 0; i < limit + 2; i++) store.addSentChatPromptId(profileKey: "laptop/work", promptId: "work-$i"),
      store.addSentChatPromptId(profileKey: "laptop/home", promptId: "home-0"),
    ]);

    expect(await store.sentChatPromptIds(), {
      for (var i = 2; i < limit + 2; i++) "work-$i",
      "home-0",
    });
  });

  test("a failed read adds nothing, keeping the prompts already saved", () async {
    await store.addSentChatPromptId(profileKey: "laptop/home", promptId: "home-0");
    final saved = stored;
    when(() => persister.readString(key: any(named: "key"))).thenThrow(StateError("storage unavailable"));

    await store.addSentChatPromptId(profileKey: "laptop/work", promptId: "work-0");

    expect(stored, saved);
    expect(await store.sentChatPromptIds(), isEmpty);
    when(() => persister.readString(key: any(named: "key"))).thenAnswer((_) async => stored);
    expect(await store.sentChatPromptIds(), {"home-0"});
  });

  test("an unreadable value counts as no prompts sent", () async {
    stored = "not json";
    expect(await store.sentChatPromptIds(), isEmpty);
  });
}
