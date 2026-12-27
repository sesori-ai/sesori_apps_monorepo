import "package:mocktail/mocktail.dart";
import "package:sesori_dart_core/sesori_dart_core.dart";
import "package:sesori_persistence/sesori_persistence.dart";
import "package:test/test.dart";

class _InMemoryPersister() extends Fake implements PersisterRepository {
  final Map<String, bool> data = {};

  @override
  Future<bool?> readBool({required BoolPersistenceKey key}) async => data[key.storageKey];

  @override
  Future<void> writeBool({required BoolPersistenceKey key, required bool value}) async => data[key.storageKey] = value;
}

void main() {
  test("the chat counts as opened on this install once it has, across relaunches", () async {
    final persister = _InMemoryPersister();
    Future<SesoriSetupStore> launch() async {
      final store = SesoriSetupStore(persister: persister);
      await store.load();
      return store;
    }

    // Fresh, or updated from a version without the mark.
    expect((await launch()).hasChatOpened, isFalse);
    // macOS quit and reopened the app in the middle of the setup.
    final reopened = await launch();
    expect(reopened.hasChatOpened, isFalse);

    await reopened.markChatOpened();
    expect(reopened.hasChatOpened, isTrue);
    expect((await launch()).hasChatOpened, isTrue);
  });
}
