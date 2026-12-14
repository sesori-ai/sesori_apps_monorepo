import "package:sesori_dart_core/src/capabilities/relay/room_key_record_storage.dart";
import "package:sesori_dart_core/src/foundation/persistence/persistence_keys.dart";
import "package:sesori_persistence/sesori_persistence.dart";
import "package:test/test.dart";

final class _MapSecureStorage() implements SecureStorageRepository {
  final Map<SecretStorageKey, String> values = {};
  int deletes = 0;

  @override
  Future<String?> read({required SecretStorageKey key}) async => values[key];

  @override
  Future<void> write({required SecretStorageKey key, required String value}) async => values[key] = value;

  @override
  Future<void> delete({required SecretStorageKey key}) async {
    deletes++;
    values.remove(key);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

const _a = RoomKeyRecord(bridgeId: "br_a", identityKey: "key-a", roomKey: "room-a");
const _b = RoomKeyRecord(bridgeId: "br_b", identityKey: "key-b", roomKey: "room-b");

void main() {
  late _MapSecureStorage secureStorage;
  late RoomKeyRecordStorage storage;

  setUp(() {
    secureStorage = _MapSecureStorage();
    storage = RoomKeyRecordStorage(storage: secureStorage);
  });

  test("a clear called after a write still in progress leaves no record", () async {
    final writing = storage.write(record: _a);
    final clearing = storage.clear();
    await Future.wait([writing, clearing]);

    expect(await storage.read(bridgeId: "br_a"), isNull);
  });

  test("keeps one record per bridge, the latest write winning", () async {
    await storage.write(record: _a);
    await storage.write(record: _b);
    await storage.write(record: _a.copyWith(roomKey: "room-a2"));

    expect(await storage.read(bridgeId: "br_a"), _a.copyWith(roomKey: "room-a2"));
    expect(await storage.read(bridgeId: "br_b"), _b);
    expect(await storage.read(bridgeId: "br_c"), isNull);
  });

  test("clear removes every record", () async {
    await storage.write(record: _a);
    await storage.write(record: _b);

    await storage.clear();

    expect(await storage.read(bridgeId: "br_a"), isNull);
    expect(await storage.read(bridgeId: "br_b"), isNull);
  });

  test("deletes the pre-upgrade single room key once, before the first read", () async {
    secureStorage.values[CoreSecretKey.relayRoomKey] = "old-room-key";

    expect(await storage.read(bridgeId: "br_a"), isNull);
    await storage.read(bridgeId: "br_b");

    expect(secureStorage.values.containsKey(CoreSecretKey.relayRoomKey), isFalse);
    expect(secureStorage.deletes, 1);
  });
}
