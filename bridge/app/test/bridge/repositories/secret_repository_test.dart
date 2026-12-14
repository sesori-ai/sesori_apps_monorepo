import "package:sesori_bridge/src/api/database/daos/persistent_secret_dao.dart";
import "package:sesori_bridge/src/api/database/database.dart";
import "package:sesori_bridge/src/repositories/ephemeral_secret_repository.dart";
import "package:sesori_bridge/src/repositories/models/stored_secret.dart";
import "package:sesori_bridge/src/repositories/persistent_secret_repository.dart";
import "package:sesori_bridge/src/repositories/secret_repository.dart";
import "package:sesori_shared/sesori_shared.dart";
import "package:test/test.dart";

import "../../helpers/secret_test_support.dart";
import "../../helpers/test_database.dart";

void main() {
  late AppDatabase database;
  late FakeOsSecretStorageApi storage;

  Future<SecretRepository> load() async => SecretRepository(
    ephemeral: EphemeralSecretRepository(),
    persistent: await PersistentSecretRepository.load(
      storage: storage,
      dao: PersistentSecretDao(database: database),
    ),
  );

  setUp(() {
    database = createTestDatabase();
    addTearDown(database.close);
    storage = FakeOsSecretStorageApi(available: true);
  });

  test("summaries list the secrets newest first, with metadata only", () async {
    final repository = await load();
    addTearDown(repository.dispose);
    await repository.save(
      secret: StoredSecret(
        id: "old",
        value: const SecretKeyValue(key: "sk-live-1"),
        title: "API key",
        retention: PageSecretRetention.ephemeral,
        receiverSessionIds: {"ses-a"},
        receivedAt: DateTime.utc(2026),
        alwaysAllowed: true,
        lastUsedAt: DateTime.utc(2026, 1, 1, 2),
      ),
    );
    await repository.save(
      secret: StoredSecret(
        id: "new",
        value: const SecretLoginValue(username: "ana", password: "hunter2"),
        title: "Staging login",
        retention: PageSecretRetention.persistent,
        receiverSessionIds: {"ses-b"},
        receivedAt: DateTime.utc(2026, 1, 1, 1),
        alwaysAllowed: false,
        lastUsedAt: null,
      ),
    );

    final summaries = repository.summaries(askedBy: {"old": "Builder"});

    expect(summaries, [
      SesoriSecretSummary(
        id: "new",
        title: "Staging login",
        form: PageSecretForm.usernamePassword,
        retention: PageSecretRetention.persistent,
        askedBy: null,
        receivedAt: DateTime.utc(2026, 1, 1, 1).millisecondsSinceEpoch,
        expiresAt: null,
        lastUsedAt: null,
        alwaysAllowed: false,
      ),
      SesoriSecretSummary(
        id: "old",
        title: "API key",
        form: PageSecretForm.key,
        retention: PageSecretRetention.ephemeral,
        askedBy: "Builder",
        receivedAt: DateTime.utc(2026).millisecondsSinceEpoch,
        expiresAt: DateTime.utc(2026, 1, 2).millisecondsSinceEpoch,
        lastUsedAt: DateTime.utc(2026, 1, 1, 2).millisecondsSinceEpoch,
        alwaysAllowed: true,
      ),
    ]);
    expect(summaries.map((summary) => summary.toJson().toString()).join(), isNot(contains("hunter2")));
    expect(storage.values.keys, ["new"]);
  });

  test("a locked secret is found by its title, only for the sessions it was given to", () async {
    final first = await load();
    await first.save(
      secret: StoredSecret(
        id: "key",
        value: const SecretKeyValue(key: "sk"),
        title: "GitHub token",
        retention: PageSecretRetention.persistent,
        receiverSessionIds: {"ses-a"},
        receivedAt: DateTime.utc(2026),
        alwaysAllowed: false,
        lastUsedAt: null,
      ),
    );
    first.dispose();
    storage.available = false;

    final next = await load();
    addTearDown(next.dispose);

    expect(next.canPersist, isFalse);
    expect(next.find(id: "key"), isNull);
    expect(next.findLocked(id: "key")?.title, "GitHub token");
    expect(next.findLockedTitled(title: "GitHub token", sessionId: "ses-a")?.id, "key");
    expect(next.findLockedTitled(title: "GitHub token", sessionId: "ses-b"), isNull);
  });
}
