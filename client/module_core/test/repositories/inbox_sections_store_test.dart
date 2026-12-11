import "package:mocktail/mocktail.dart";
import "package:sesori_dart_core/src/foundation/models/inbox_settled_section.dart";
import "package:sesori_dart_core/src/foundation/persistence/persistence_keys.dart";
import "package:sesori_dart_core/src/repositories/inbox_sections_store.dart";
import "package:sesori_persistence/sesori_persistence.dart";
import "package:test/test.dart";

class _MockPersisterRepository() extends Mock implements PersisterRepository;

void main() {
  setUpAll(
    () => registerFallbackValue(
      const InboxSettledExpandedKey(bridgeId: "", profileId: "", section: InboxSettledSection.answeredPages),
    ),
  );

  late _MockPersisterRepository persister;
  late InboxSectionsStore store;
  late Map<String, bool> stored;

  setUp(() {
    persister = _MockPersisterRepository();
    stored = {};
    when(
      () => persister.readBoolOrDefault(
        key: any(named: "key"),
        defaultValue: any(named: "defaultValue"),
      ),
    ).thenAnswer((invocation) async {
      final key = invocation.namedArguments[#key] as BoolPersistenceKey;
      return stored[key.storageKey] ?? invocation.namedArguments[#defaultValue] as bool;
    });
    when(
      () => persister.writeBool(
        key: any(named: "key"),
        value: any(named: "value"),
      ),
    ).thenAnswer((invocation) async {
      final key = invocation.namedArguments[#key] as BoolPersistenceKey;
      stored[key.storageKey] = invocation.namedArguments[#value] as bool;
    });
    store = InboxSectionsStore(persister: persister);
  });

  test("sections start folded and remember an unfold per computer and profile", () async {
    expect(await store.readExpanded(bridgeId: "laptop", profileId: "main"), isEmpty);

    await store.writeExpanded(
      bridgeId: "laptop",
      profileId: "main",
      section: InboxSettledSection.closedTodos,
      expanded: true,
    );
    expect(stored.keys, ["inbox_settled_expanded_v1:laptop:main:closed_todos"]);
    expect(await store.readExpanded(bridgeId: "laptop", profileId: "main"), {InboxSettledSection.closedTodos});
    expect(await store.readExpanded(bridgeId: "laptop", profileId: "work"), isEmpty);
    expect(await store.readExpanded(bridgeId: "desk", profileId: "main"), isEmpty);
  });

  test("one section failing to read folds only that one, and a failed write is swallowed", () async {
    stored["inbox_settled_expanded_v1:laptop:main:closed_todos"] = true;
    when(
      () => persister.readBoolOrDefault(
        key: any(
          named: "key",
          that: predicate<BoolPersistenceKey>((key) => key.storageKey.endsWith(":answered_pages")),
        ),
        defaultValue: any(named: "defaultValue"),
      ),
    ).thenThrow(StateError("disk"));
    expect(await store.readExpanded(bridgeId: "laptop", profileId: "main"), {InboxSettledSection.closedTodos});

    when(
      () => persister.writeBool(
        key: any(named: "key"),
        value: any(named: "value"),
      ),
    ).thenThrow(StateError("disk"));
    await store.writeExpanded(
      bridgeId: "laptop",
      profileId: "main",
      section: InboxSettledSection.answeredPages,
      expanded: true,
    );
  });
}
