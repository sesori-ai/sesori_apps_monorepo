import "dart:convert";
import "dart:typed_data";

import "package:meta/meta.dart";
import "package:sesori_plugin_interface/sesori_plugin_interface.dart" show Log;
import "package:sesori_shared/sesori_shared.dart" show PageSecretForm, PageSecretRetention;

import "../api/database/daos/persistent_secret_dao.dart";
import "../api/database/database.dart";
import "../api/os_secret_storage_api.dart";
import "models/stored_secret.dart";
import "secret_store.dart";

/// The persistent secrets users gave on secret questions: each value in the
/// operating system's secret store, the rest in the database, both by id.
///
/// [load] reads them all at start, so a run never waits on the store. When
/// the store doesn't open on this start (no prompt-free store on this
/// platform, a build that isn't a signed release, a locked keychain), the
/// secrets stay [locked] and nothing is deleted: a later start may open it.
class PersistentSecretRepository._({
  required final OsSecretStorageApi _storage,
  required final PersistentSecretDao _dao,

  /// Whether the store opened on this start.
  required final bool available,
  required final Map<String, StoredSecret> _secrets,
  required final Map<String, LockedSecret> _locked,
}) implements SecretStore {
  /// The values written as a username, this separator and a password.
  static const int _loginSeparator = 0;

  /// A repository whose store did not open and that keeps nothing, for
  /// tests that never persist a secret.
  @visibleForTesting
  factory unavailable({required OsSecretStorageApi storage, required PersistentSecretDao dao}) =>
      PersistentSecretRepository._(storage: storage, dao: dao, available: false, secrets: {}, locked: {});

  static Future<PersistentSecretRepository> load({
    required OsSecretStorageApi storage,
    required PersistentSecretDao dao,
  }) async {
    final rows = await dao.getSecrets();
    switch (await storage.check()) {
      case OsSecretStorageUnavailable(:final reason):
        Log.i("Persistent secrets are unavailable on this start: $reason");
        return PersistentSecretRepository._(
          storage: storage,
          dao: dao,
          available: false,
          secrets: {},
          locked: {for (final row in rows) row.id: _lockedOf(row: row)},
        );
      case OsSecretStorageAvailable():
    }
    await _dropUnnamedValues(storage: storage, ids: {for (final row in rows) row.id});
    final secrets = <String, StoredSecret>{};
    final locked = <String, LockedSecret>{};
    for (final row in rows) {
      final Uint8List? bytes;
      try {
        bytes = await storage.read(id: row.id);
      } on OsSecretStorageException catch (error, stackTrace) {
        Log.w("Persistent secret ${row.id} could not be read; it stays until a later start", error, stackTrace);
        locked[row.id] = _lockedOf(row: row);
        continue;
      }
      switch (_value(form: row.form, bytes: bytes)) {
        case final SecretValue value:
          secrets[row.id] = _secret(row: row, value: value);
        case null when bytes == null:
          // Its value was deleted outside the bridge, as in Keychain Access.
          Log.w("Persistent secret ${row.id} has no value in the secret store; forgetting it");
          await dao.deleteSecret(id: row.id);
        case null:
          Log.w("Persistent secret ${row.id} has a form this build does not know; it stays until a later start");
          locked[row.id] = _lockedOf(row: row);
      }
    }
    return PersistentSecretRepository._(
      storage: storage,
      dao: dao,
      available: true,
      secrets: secrets,
      locked: locked,
    );
  }

  /// The persistent secret [id] when it is kept but unusable on this start.
  LockedSecret? findLocked({required String id}) => _locked[id];

  /// Every persistent secret kept but unusable on this start.
  List<LockedSecret> locked() => _locked.values.toList();

  /// Throws [StateError] when the store did not open on this start, and
  /// [OsSecretStorageException] when it refuses the value.
  @override
  Future<void> save({required StoredSecret secret}) async {
    if (!available) throw StateError("The secret store did not open on this start");
    await _storage.write(
      id: secret.id,
      value: _bytes(value: secret.value),
    );
    try {
      await _dao.upsertSecret(secret: _row(secret: secret));
    } on Object {
      await _storage.delete(id: secret.id);
      rethrow;
    }
    _secrets[secret.id] = secret;
  }

  @override
  StoredSecret? find({required String id}) => _secrets[id];

  @override
  List<StoredSecret> all() => _secrets.values.toList();

  @override
  Future<void> update({required StoredSecret secret}) async {
    if (!_secrets.containsKey(secret.id)) return;
    _secrets[secret.id] = secret;
    await _dao.upsertSecret(secret: _row(secret: secret));
  }

  /// Only a secret usable on this start: a locked one stays until the store
  /// opens again.
  @override
  Future<void> delete({required String id}) async {
    if (_secrets.remove(id) == null) return;
    await _dao.deleteSecret(id: id);
    await _storage.delete(id: id);
  }

  /// Deletes the values that no row names, as a crash between writing a
  /// value and its row leaves. Lists ids only; no value is read.
  static Future<void> _dropUnnamedValues({required OsSecretStorageApi storage, required Set<String> ids}) async {
    try {
      for (final id in (await storage.ids()).difference(ids)) {
        Log.w("Deleting secret store value $id, which no persistent secret names");
        await storage.delete(id: id);
      }
    } on OsSecretStorageException catch (error, stackTrace) {
      Log.w("Cleaning up the secret store failed", error, stackTrace);
    }
  }

  static LockedSecret _lockedOf({required PersistentSecretDto row}) =>
      LockedSecret(id: row.id, title: row.title, receiverSessionIds: row.receiverSessionIds);

  static StoredSecret _secret({required PersistentSecretDto row, required SecretValue value}) => StoredSecret(
    id: row.id,
    value: value,
    title: row.title,
    retention: PageSecretRetention.persistent,
    receiverSessionIds: row.receiverSessionIds,
    receivedAt: DateTime.fromMillisecondsSinceEpoch(row.receivedAt, isUtc: true),
    alwaysAllowed: row.alwaysAllowed,
    lastUsedAt: switch (row.lastUsedAt) {
      final millis? => DateTime.fromMillisecondsSinceEpoch(millis, isUtc: true),
      null => null,
    },
  );

  static PersistentSecretDto _row({required StoredSecret secret}) => PersistentSecretDto(
    id: secret.id,
    title: secret.title,
    form: secret.value.form.name,
    receiverSessionIds: secret.receiverSessionIds,
    receivedAt: secret.receivedAt.millisecondsSinceEpoch,
    alwaysAllowed: secret.alwaysAllowed,
    lastUsedAt: secret.lastUsedAt?.millisecondsSinceEpoch,
  );

  static Uint8List _bytes({required SecretValue value}) => switch (value) {
    SecretKeyValue(:final key) => Uint8List.fromList(utf8.encode(key)),
    SecretLoginValue(:final username, :final password) => Uint8List.fromList([
      ...utf8.encode(username),
      _loginSeparator,
      ...utf8.encode(password),
    ]),
  };

  /// Null when there are no [bytes] or the [form] is unknown.
  static SecretValue? _value({required String form, required Uint8List? bytes}) {
    if (bytes == null) return null;
    switch (PageSecretForm.values.asNameMap()[form]) {
      case PageSecretForm.key:
        return SecretKeyValue(key: utf8.decode(bytes));
      case PageSecretForm.usernamePassword:
        // A username never holds the separator; a password may.
        final separator = bytes.indexOf(_loginSeparator);
        if (separator < 0) return null;
        return SecretLoginValue(
          username: utf8.decode(bytes.sublist(0, separator)),
          password: utf8.decode(bytes.sublist(separator + 1)),
        );
      case PageSecretForm.unknown || null:
        return null;
    }
  }
}
