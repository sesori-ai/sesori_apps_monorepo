import "dart:convert";
import "dart:typed_data";

import "package:sesori_plugin_interface/sesori_plugin_interface.dart" show Log;
import "package:sesori_shared/sesori_shared.dart" show PageSecretForm, PageSecretRetention, jsonDecodeMap;

import "../api/database/daos/persistent_secret_dao.dart";
import "../api/database/database.dart";
import "../api/os_secret_storage_api.dart";
import "models/secret_permission.dart";
import "models/stored_secret.dart";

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

  /// The secrets whose stored value is damaged. They count as gone, so agents
  /// can ask for them again; the next one of the same title replaces them.
  required final Set<String> _damaged,
}) {
  /// The values written as a username, this separator and a password.
  static const int _loginSeparator = 0;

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
          damaged: {},
        );
      case OsSecretStorageAvailable():
    }
    await _dropUnnamedValues(storage: storage, ids: {for (final row in rows) row.id});
    final secrets = <String, StoredSecret>{};
    final locked = <String, LockedSecret>{};
    final damaged = <String>{};
    for (final row in rows) {
      final Uint8List? bytes;
      try {
        bytes = await storage.read(id: row.id);
      } on SecretFileDamagedException catch (error, stackTrace) {
        Log.e("Persistent secret ${row.id} is damaged; it stays until a new one replaces it", error, stackTrace);
        damaged.add(row.id);
        continue;
      } on OsSecretStorageException catch (error, stackTrace) {
        Log.w("Persistent secret ${row.id} could not be read; it stays until a later start", error, stackTrace);
        locked[row.id] = _lockedOf(row: row);
        continue;
      }
      final SecretValue? value;
      try {
        value = _value(form: row.form, bytes: bytes);
      } on FormatException catch (error, stackTrace) {
        // Skipped, not deleted: the value stays for a build that reads it.
        Log.e("Persistent secret ${row.id} has a malformed value; skipping it", error, stackTrace);
        continue;
      }
      switch (value) {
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
      damaged: damaged,
    );
  }

  /// The persistent secret [id] when it is kept but unusable on this start.
  LockedSecret? findLocked({required String id}) => _locked[id];

  /// Every persistent secret kept but unusable on this start.
  List<LockedSecret> locked() => _locked.values.toList();

  /// Throws [SecretNotKeptException] when the store did not open on this
  /// start, the value is too long for it, or it refuses the value.
  Future<void> save({required StoredSecret secret}) async {
    if (!available) throw const SecretStoreRefusedException(reason: "the secret store did not open on this start");
    final bytes = _bytes(value: secret.value);
    if (_storage.maxValueBytes case final maxBytes? when bytes.length > maxBytes) {
      throw SecretTooLongException(maxBytes: maxBytes);
    }
    try {
      await _storage.write(id: secret.id, value: bytes);
    } on OsSecretStorageException catch (error) {
      throw SecretStoreRefusedException(reason: "the secret store refused the value (${error.status})");
    }
    try {
      await _dao.upsertSecret(secret: _row(secret: secret));
    } on Object {
      try {
        await _storage.delete(id: secret.id);
      } on OsSecretStorageException catch (error, stackTrace) {
        // The row error below is the one to report.
        Log.w("Secret store value ${secret.id} stays until the next start's cleanup", error, stackTrace);
      }
      rethrow;
    }
    _secrets[secret.id] = secret;
    await _dropDamaged(replacement: secret);
  }

  /// Deletes the damaged secrets of the title and a receiver of [replacement].
  /// That one is kept already, so a failure only leaves them for later.
  Future<void> _dropDamaged({required StoredSecret replacement}) async {
    if (_damaged.isEmpty) return;
    try {
      for (final row in await _dao.getSecrets()) {
        if (!_damaged.contains(row.id) || row.title != replacement.title) continue;
        if (!row.receiverSessionIds.any(replacement.receiverSessionIds.contains)) continue;
        await _storage.delete(id: row.id);
        await _dao.deleteSecret(id: row.id);
        _damaged.remove(row.id);
      }
    } on Object catch (error, stackTrace) {
      Log.w("A damaged secret that ${replacement.id} replaces could not be deleted", error, stackTrace);
    }
  }

  StoredSecret? find({required String id}) => _secrets[id];

  List<StoredSecret> all() => _secrets.values.toList();

  /// Records that the secret [id] ran at [at], changing nothing else. Does
  /// nothing once that secret is gone.
  Future<void> markUsed({required String id, required DateTime at}) async {
    if (!_secrets.containsKey(id)) return;
    await _dao.setLastUsedAt(id: id, lastUsedAt: at.millisecondsSinceEpoch);
    // The secret as it is now: a permission change may have landed meanwhile.
    if (_secrets[id] case final secret?) {
      _secrets[id] = secret.usedAt(at: at);
    }
  }

  /// Makes [change] of the stored permission of the secret [id], changing
  /// nothing else. Does nothing once that secret is gone. When the write
  /// fails, nothing changes.
  ///
  /// One transaction reads and writes it, so no change undoes another that
  /// came between. The next transaction waits for this one, so memory takes
  /// the results over in the same order.
  Future<void> changePermission({
    required String id,
    required SecretPermission Function({required SecretPermission current}) change,
  }) async {
    if (!_secrets.containsKey(id)) return;
    final changed = await _dao.transaction(() async {
      final row = await _dao.getSecret(id: id);
      if (row == null) return null;
      final permission = change(current: _permission(row: row));
      final (:alwaysAllowed, :timePermissionsJson) = _permissionRow(permission: permission);
      await _dao.setPermission(id: id, alwaysAllowed: alwaysAllowed, timePermissionsJson: timePermissionsJson);
      return permission;
    });
    if (changed == null) return;
    if (_secrets[id] case final secret?) _secrets[id] = secret.withPermission(permission: changed);
  }

  /// Names the secret [id] [title] and sets its [note], changing nothing
  /// else. Does nothing once that secret is gone.
  Future<void> setLabel({required String id, required String title, required String? note}) async {
    final renamed = _secrets[id]?.withLabel(title: title, note: note);
    if (renamed == null) return;
    await _dao.setLabel(id: id, title: title, note: note, formerNames: renamed.formerNames);
    if (_secrets[id] case final secret?) _secrets[id] = secret.withLabel(title: title, note: note);
  }

  /// Gives every secret the session [from] received, locked ones too, to the
  /// session [to] instead. It writes only the database, so it may run in a
  /// transaction that rolls back: once that commits, [publishReceiverMove]
  /// does the same in memory.
  Future<void> moveReceiver({required String from, required String to}) async {
    for (final row in await _dao.getSecrets()) {
      if (!row.receiverSessionIds.contains(from)) continue;
      await _dao.setReceivers(
        id: row.id,
        receiverSessionIds: movedReceivers(receivers: row.receiverSessionIds, from: from, to: to),
      );
    }
  }

  /// Records in memory the move [moveReceiver] stored.
  void publishReceiverMove({required String from, required String to}) {
    for (final MapEntry(key: id, value: secret) in _secrets.entries.toList()) {
      if (secret.receiverSessionIds.contains(from)) _secrets[id] = secret.withReceiverMoved(from: from, to: to);
    }
    for (final MapEntry(key: id, value: secret) in _locked.entries.toList()) {
      if (secret.receiverSessionIds.contains(from)) _locked[id] = secret.withReceiverMoved(from: from, to: to);
    }
  }

  /// Only a secret usable on this start: a locked one stays until the store
  /// opens again. The secret stays kept until both durable deletes finish,
  /// so a failed delete can be retried and a finished one never comes back.
  Future<void> delete({required String id}) async {
    if (!_secrets.containsKey(id)) return;
    // The value first: a row left without one is forgotten at the next start.
    await _storage.delete(id: id);
    await _dao.deleteSecret(id: id);
    _secrets.remove(id);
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

  static LockedSecret _lockedOf({required PersistentSecretDto row}) => LockedSecret(
    id: row.id,
    title: row.title,
    formerNames: row.formerNames,
    receiverSessionIds: row.receiverSessionIds,
  );

  static StoredSecret _secret({required PersistentSecretDto row, required SecretValue value}) => StoredSecret(
    id: row.id,
    value: value,
    title: row.title,
    note: row.note,
    retention: PageSecretRetention.persistent,
    receiverSessionIds: row.receiverSessionIds,
    receivedAt: DateTime.fromMillisecondsSinceEpoch(row.receivedAt, isUtc: true),
    permission: _permission(row: row),
    formerNames: row.formerNames,
    lastUsedAt: switch (row.lastUsedAt) {
      final millis? => DateTime.fromMillisecondsSinceEpoch(millis, isUtc: true),
      null => null,
    },
  );

  /// Times that can't be read count as none, so the secret asks.
  static SecretPermission _permission({required PersistentSecretDto row}) {
    if (row.alwaysAllowed) return const SecretAlwaysAllowed();
    final json = row.timePermissionsJson;
    if (json == null) return const SecretAsks(times: {});
    try {
      return SecretAsks(times: SecretTimePermissions.fromJson(jsonDecodeMap(json)).byAgentId);
    } on Object catch (error, stackTrace) {
      Log.e("The time permissions of persistent secret ${row.id} are malformed; it asks again", error, stackTrace);
      return const SecretAsks(times: {});
    }
  }

  static ({bool alwaysAllowed, String? timePermissionsJson}) _permissionRow({required SecretPermission permission}) =>
      switch (permission) {
        SecretAlwaysAllowed() => (alwaysAllowed: true, timePermissionsJson: null),
        SecretAsks(:final times) => (
          alwaysAllowed: false,
          timePermissionsJson: times.isEmpty ? null : jsonEncode(SecretTimePermissions(byAgentId: times).toJson()),
        ),
      };

  static PersistentSecretDto _row({required StoredSecret secret}) => PersistentSecretDto(
    id: secret.id,
    title: secret.title,
    note: secret.note,
    form: secret.value.form.name,
    receiverSessionIds: secret.receiverSessionIds,
    receivedAt: secret.receivedAt.millisecondsSinceEpoch,
    alwaysAllowed: _permissionRow(permission: secret.permission).alwaysAllowed,
    timePermissionsJson: _permissionRow(permission: secret.permission).timePermissionsJson,
    formerNames: secret.formerNames,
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

  /// Null when there is no value or this build doesn't know [form]. Throws
  /// [FormatException] for bytes no value of [form] writes.
  static SecretValue? _value({required String form, required Uint8List? bytes}) {
    if (bytes == null) return null;
    switch (PageSecretForm.values.asNameMap()[form]) {
      case PageSecretForm.key:
        return SecretKeyValue(key: utf8.decode(bytes));
      case PageSecretForm.usernamePassword:
        // A username never holds the separator; a password may.
        final separator = bytes.indexOf(_loginSeparator);
        if (separator < 0) throw const FormatException("A login value has no separator");
        return SecretLoginValue(
          username: utf8.decode(bytes.sublist(0, separator)),
          password: utf8.decode(bytes.sublist(separator + 1)),
        );
      case PageSecretForm.unknown || null:
        return null;
    }
  }
}

/// A persistent secret could not be kept, and nothing of it was stored.
sealed class const SecretNotKeptException() implements Exception;

/// The secret store did not open on this start or refused the value.
final class const SecretStoreRefusedException({required final String reason}) extends SecretNotKeptException {
  @override
  String toString() => "SecretStoreRefusedException: $reason";
}

/// The value is longer than the secret store keeps: [maxBytes] bytes.
final class const SecretTooLongException({required final int maxBytes}) extends SecretNotKeptException {
  @override
  String toString() => "SecretTooLongException: over $maxBytes bytes";
}
