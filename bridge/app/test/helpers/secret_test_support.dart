import "dart:math";
import "dart:typed_data";

import "package:sesori_bridge/src/api/database/daos/persistent_secret_dao.dart";
import "package:sesori_bridge/src/api/database/database.dart";
import "package:sesori_bridge/src/api/os_secret_storage_api.dart";
import "package:sesori_bridge/src/repositories/ephemeral_secret_repository.dart";
import "package:sesori_bridge/src/repositories/models/stored_secret.dart";
import "package:sesori_bridge/src/repositories/persistent_secret_repository.dart";
import "package:sesori_bridge/src/repositories/sesori_agent_repository.dart";
import "package:sesori_bridge/src/services/secret_service.dart";
import "package:sesori_shared/sesori_shared.dart" show PageSecretRetention;

import "sesori_roster_test_support.dart";

/// A [SecretService] on [database] and [storage]; by default a store that
/// does not open, so secrets are kept only in memory.
Future<SecretService> loadTestSecretService({required AppDatabase database, OsSecretStorageApi? storage}) async =>
    (await loadTestSecrets(database: database, storage: storage)).service;

/// A [SecretService] with its two stores, so a test can seed secrets. Its
/// agents are those of [database] unless [agents] is given. [whileUseSaves]
/// runs while the last use of a persistent one is written.
Future<TestSecrets> loadTestSecrets({
  required AppDatabase database,
  OsSecretStorageApi? storage,
  SesoriAgentRepository? agents,
  Future<void> Function()? whileUseSaves,
}) async {
  final ephemeral = EphemeralSecretRepository();
  final persistent = await loadTestPersistentSecrets(
    database: database,
    storage: storage,
    whileUseSaves: whileUseSaves,
  );
  return TestSecrets(
    service: SecretService(
      ephemeral: ephemeral,
      persistent: persistent,
      agents: agents ?? await loadTestSesoriAgents(database: database),
      random: Random(0),
    ),
    ephemeral: ephemeral,
    persistent: persistent,
  );
}

final class TestSecrets({
  required final SecretService service,
  required final EphemeralSecretRepository ephemeral,
  required final PersistentSecretRepository persistent,
}) {
  /// Keeps [secret] in the store of its retention, as an intake would.
  Future<void> save({required StoredSecret secret}) => switch (secret.retention) {
    PageSecretRetention.persistent => persistent.save(secret: secret),
    PageSecretRetention.ephemeral || PageSecretRetention.unknown => ephemeral.save(secret: secret),
  };
}

/// Persistent secrets on [database] and [storage]; by default a store that
/// does not open.
Future<PersistentSecretRepository> loadTestPersistentSecrets({
  required AppDatabase database,
  OsSecretStorageApi? storage,
  Future<void> Function()? whileUseSaves,
}) => PersistentSecretRepository.load(
  storage: storage ?? FakeOsSecretStorageApi(available: false),
  dao: _UseHookDao(database: database, whileUseSaves: whileUseSaves ?? () async {}),
);

final class _UseHookDao({required super.database, required final Future<void> Function() whileUseSaves})
    extends PersistentSecretDao {
  @override
  Future<void> setLastUsedAt({required String id, required int lastUsedAt}) async {
    await whileUseSaves();
    await super.setLastUsedAt(id: id, lastUsedAt: lastUsedAt);
  }
}

/// An in-memory secret store. [failing] ids throw on every call naming them,
/// [failingDeletes] ids only on delete.
class FakeOsSecretStorageApi({required bool available}) implements OsSecretStorageApi {
  bool available = available;
  bool isLocked = false;
  final Map<String, Uint8List> values = {};
  final Set<String> failing = {};
  final Set<String> failingDeletes = {};

  /// Runs while a value is being written.
  void Function()? onWrite;

  @override
  int? maxValueBytes;

  @override
  Future<OsSecretStorageCheck> check() async => available && !isLocked
      ? const OsSecretStorageAvailable()
      : OsSecretStorageUnavailable(reason: "fake", isLocked: isLocked);

  @override
  Future<void> write({required String id, required Uint8List value}) async {
    _fail(id: id);
    onWrite?.call();
    values[id] = value;
  }

  @override
  Future<Uint8List?> read({required String id}) async {
    _fail(id: id);
    return values[id];
  }

  @override
  Future<void> delete({required String id}) async {
    _fail(id: id);
    if (failingDeletes.contains(id)) throw const OsSecretStorageException(status: -2);
    values.remove(id);
  }

  @override
  Future<Set<String>> ids() async => values.keys.toSet();

  void _fail({required String id}) {
    if (isLocked) throw const OsSecretStorageException(status: -25308);
    if (failing.contains(id)) throw const OsSecretStorageException(status: -1);
  }
}
