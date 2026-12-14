import "dart:typed_data";

import "package:sesori_bridge/src/api/database/daos/persistent_secret_dao.dart";
import "package:sesori_bridge/src/api/database/database.dart";
import "package:sesori_bridge/src/api/os_secret_storage_api.dart";
import "package:sesori_bridge/src/repositories/ephemeral_secret_repository.dart";
import "package:sesori_bridge/src/repositories/persistent_secret_repository.dart";
import "package:sesori_bridge/src/repositories/secret_repository.dart";

/// A [SecretRepository] that keeps secrets only in memory, as on a computer
/// whose secret store does not open.
SecretRepository buildTestSecretRepository({required AppDatabase database}) => SecretRepository(
  ephemeral: EphemeralSecretRepository(),
  persistent: unavailableTestPersistentSecrets(database: database),
);

/// Persistent secrets on a computer whose secret store does not open.
PersistentSecretRepository unavailableTestPersistentSecrets({required AppDatabase database}) =>
    PersistentSecretRepository.unavailable(
      storage: FakeOsSecretStorageApi(available: false),
      dao: PersistentSecretDao(database: database),
    );

/// An in-memory secret store. [failing] ids throw on every call naming them.
class FakeOsSecretStorageApi({required bool available}) implements OsSecretStorageApi {
  bool available = available;
  final Map<String, Uint8List> values = {};
  final Set<String> failing = {};

  @override
  Future<OsSecretStorageCheck> check() async =>
      available ? const OsSecretStorageAvailable() : const OsSecretStorageUnavailable(reason: "fake");

  @override
  Future<void> write({required String id, required Uint8List value}) async {
    _fail(id: id);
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
    values.remove(id);
  }

  @override
  Future<Set<String>> ids() async => values.keys.toSet();

  void _fail({required String id}) {
    if (failing.contains(id)) throw const OsSecretStorageException(status: -1);
  }
}
