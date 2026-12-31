import "dart:typed_data";

import "package:sesori_bridge/src/api/database/daos/persistent_secret_dao.dart";
import "package:sesori_bridge/src/api/database/database.dart";
import "package:sesori_bridge/src/api/os_secret_storage_api.dart";
import "package:sesori_bridge/src/repositories/models/secret_permission.dart";
import "package:sesori_bridge/src/repositories/models/stored_secret.dart";
import "package:sesori_bridge/src/repositories/persistent_secret_repository.dart";
import "package:sesori_shared/sesori_shared.dart";
import "package:test/test.dart";

import "../../helpers/secret_test_support.dart";
import "../../helpers/test_database.dart";

StoredSecret _secret({required String id, required SecretValue value}) => StoredSecret(
  note: null,
  id: id,
  value: value,
  title: "Secret $id",
  retention: PageSecretRetention.persistent,
  receiverSessionIds: {"ses-a", "ses-b"},
  receivedAt: DateTime.utc(2026, 12, 1),
  permission: const SecretAsks(times: {}),
  formerNames: const {},
  lastUsedAt: null,
);

/// Every field of [secret], its value included, to compare two secrets.
List<Object?> _fields(StoredSecret? secret) => switch (secret) {
  null => [null],
  StoredSecret(:final value) => [
    secret.id,
    switch (value) {
      SecretKeyValue(:final key) => [key],
      SecretLoginValue(:final username, :final password) => [username, password],
    },
    secret.title,
    secret.retention,
    secret.receiverSessionIds,
    secret.receivedAt,
    secret.permission,
    secret.formerNames.toString(),
    secret.lastUsedAt,
  ],
};

void main() {
  late AppDatabase database;
  late PersistentSecretDao dao;
  late FakeOsSecretStorageApi storage;

  Future<PersistentSecretRepository> load() => PersistentSecretRepository.load(storage: storage, dao: dao);

  setUp(() {
    database = createTestDatabase();
    addTearDown(database.close);
    dao = PersistentSecretDao(database: database);
    storage = FakeOsSecretStorageApi(available: true);
  });

  test("a saved key and login come back on the next start", () async {
    final first = await load();
    final key = _secret(
      id: "key",
      value: const SecretKeyValue(key: "sk-live-1"),
    );
    final login = _secret(
      id: "login",
      value: const SecretLoginValue(username: "ana", password: "p\u0000ss"),
    );
    await first.save(secret: key);
    await first.save(secret: login);
    await first.changePermission(
      id: "key",
      change: ({required current}) => const SecretAlwaysAllowed(),
    );
    await first.markUsed(id: "key", at: DateTime.utc(2026, 12, 2));

    final next = await load();

    expect(next.available, isTrue);
    expect(
      _fields(next.find(id: "key")),
      _fields(key.withPermission(permission: const SecretAlwaysAllowed()).usedAt(at: DateTime.utc(2026, 12, 2))),
    );
    expect(_fields(next.find(id: "login")), _fields(login));
    expect(next.locked(), isEmpty);
  });

  test("a store that doesn't open locks every secret and deletes nothing", () async {
    await (await load()).save(
      secret: _secret(
        id: "key",
        value: const SecretKeyValue(key: "sk"),
      ),
    );
    storage.available = false;

    final next = await load();

    expect(next.available, isFalse);
    expect(next.all(), isEmpty);
    expect(next.findLocked(id: "key")?.title, "Secret key");
    expect(storage.values.keys, ["key"]);
    expect(await dao.getSecrets(), hasLength(1));
    await expectLater(
      next.save(
        secret: _secret(
          id: "other",
          value: const SecretKeyValue(key: "sk"),
        ),
      ),
      throwsA(isA<SecretNotKeptException>()),
    );
  });

  test("a receiver move gives its secrets, locked ones too, to the new session, stored then in memory", () async {
    final first = await load();
    await first.save(
      secret: _secret(
        id: "key",
        value: const SecretKeyValue(key: "sk"),
      ),
    );
    final other = StoredSecret(
      note: null,
      id: "other",
      value: const SecretKeyValue(key: "sk-2"),
      title: "Secret other",
      retention: PageSecretRetention.persistent,
      receiverSessionIds: {"ses-b"},
      receivedAt: DateTime.utc(2026, 12, 1),
      permission: const SecretAsks(times: {}),
      formerNames: const {},
      lastUsedAt: null,
    );
    await first.save(secret: other);

    await first.moveReceiver(from: "ses-a", to: "ses-c");
    expect(first.find(id: "key")?.receiverSessionIds, {"ses-a", "ses-b"}, reason: "memory waits for the publish");
    first.publishReceiverMove(from: "ses-a", to: "ses-c");

    expect(first.find(id: "key")?.receiverSessionIds, {"ses-c", "ses-b"});
    expect(_fields(first.find(id: "other")), _fields(other), reason: "a secret ses-a never received stays");
    expect((await load()).find(id: "key")?.receiverSessionIds, {"ses-c", "ses-b"});

    storage.available = false;
    final locked = await load();
    await locked.moveReceiver(from: "ses-c", to: "ses-d");
    locked.publishReceiverMove(from: "ses-c", to: "ses-d");

    expect(locked.findLocked(id: "key")?.receiverSessionIds, {"ses-d", "ses-b"});
    expect((await load()).findLocked(id: "key")?.receiverSessionIds, {"ses-d", "ses-b"});
  });

  test("a value the store refuses to read stays locked, and its row stays", () async {
    await (await load()).save(
      secret: _secret(
        id: "key",
        value: const SecretKeyValue(key: "sk"),
      ),
    );
    storage.failing.add("key");

    final next = await load();

    expect(next.find(id: "key"), isNull);
    expect(next.findLocked(id: "key"), isNotNull);
    expect(await dao.getSecrets(), hasLength(1));
  });

  test("a malformed value is skipped and kept, and the start goes on", () async {
    final first = await load();
    await first.save(
      secret: _secret(
        id: "key",
        value: const SecretKeyValue(key: "sk"),
      ),
    );
    await first.save(
      secret: _secret(
        id: "login",
        value: const SecretLoginValue(username: "ana", password: "pw"),
      ),
    );
    await first.save(
      secret: _secret(
        id: "bad-key",
        value: const SecretKeyValue(key: "sk"),
      ),
    );
    storage.values["login"] = Uint8List.fromList([97, 110, 97]);
    storage.values["bad-key"] = Uint8List.fromList([0xff, 0xfe]);

    final next = await load();

    expect(next.available, isTrue);
    expect(next.find(id: "key"), isNotNull);
    expect(next.find(id: "login"), isNull);
    expect(next.find(id: "bad-key"), isNull);
    expect(next.locked(), isEmpty);
    expect(await dao.getSecrets(), hasLength(3));
    expect(storage.values.keys, containsAll(["login", "bad-key"]));
  });

  test("a row whose value is gone is forgotten, and a value no row names is deleted", () async {
    await (await load()).save(
      secret: _secret(
        id: "key",
        value: const SecretKeyValue(key: "sk"),
      ),
    );
    storage.values.remove("key");
    await storage.write(id: "orphan", value: Uint8List.fromList([120]));

    final next = await load();

    expect(next.all(), isEmpty);
    expect(next.locked(), isEmpty);
    expect(await dao.getSecrets(), isEmpty);
    expect(storage.values, isEmpty);
  });

  test("a value the store refuses to write keeps nothing", () async {
    final repository = await load();
    storage.failing.add("key");

    await expectLater(
      repository.save(
        secret: _secret(
          id: "key",
          value: const SecretKeyValue(key: "sk"),
        ),
      ),
      throwsA(isA<SecretNotKeptException>()),
    );

    expect(repository.find(id: "key"), isNull);
    expect(await dao.getSecrets(), isEmpty);
  });

  test("a row write that fails reports its own error, even when undoing the value fails too", () async {
    final repository = await load();
    await database.customStatement(
      "CREATE TRIGGER fail_row BEFORE INSERT ON persistent_secrets BEGIN SELECT RAISE(ABORT, 'disk'); END",
    );
    storage.failingDeletes.add("key");

    await expectLater(
      repository.save(
        secret: _secret(
          id: "key",
          value: const SecretKeyValue(key: "sk"),
        ),
      ),
      throwsA(isNot(isA<OsSecretStorageException>())),
    );

    expect(repository.find(id: "key"), isNull);
    // The next start's sweep removes the value no row names.
    storage.failingDeletes.clear();
    await load();
    expect(storage.values, isEmpty);
  });

  test("a value longer than the store keeps is refused with its limit before anything is written", () async {
    storage.maxValueBytes = 4;
    final repository = await load();

    await repository.save(
      secret: _secret(
        id: "short",
        value: const SecretKeyValue(key: "1234"),
      ),
    );
    await expectLater(
      repository.save(
        secret: _secret(
          id: "login",
          value: const SecretLoginValue(username: "ab", password: "cd"),
        ),
      ),
      throwsA(isA<SecretTooLongException>().having((e) => e.maxBytes, "maxBytes", 4)),
    );

    expect(repository.find(id: "login"), isNull);
    expect(storage.values.keys, ["short"]);
    expect(await dao.getSecrets(), hasLength(1));
  });

  test("delete drops the row and the value", () async {
    final repository = await load();
    await repository.save(
      secret: _secret(
        id: "key",
        value: const SecretKeyValue(key: "sk"),
      ),
    );

    await repository.delete(id: "key");

    expect(repository.find(id: "key"), isNull);
    expect(await dao.getSecrets(), isEmpty);
    expect(storage.values, isEmpty);
  });
}
