import "dart:async";

import "models/secret_permission.dart";
import "models/stored_secret.dart";

/// The ephemeral secrets users gave on secret questions, held only in this
/// process, by id.
///
/// Nothing is written to disk: a restarted bridge knows none of them. Each
/// secret is dropped [lifetime] after it was saved, and its id then goes to
/// [expired].
class EphemeralSecretRepository() {
  static const Duration lifetime = Duration(days: 1);

  final Map<String, StoredSecret> _secrets = <String, StoredSecret>{};
  final Map<String, Timer> _expiries = <String, Timer>{};
  final StreamController<String> _expired = StreamController<String>.broadcast();

  /// The id of each secret as its [lifetime] ends and it is dropped.
  Stream<String> get expired => _expired.stream;

  Future<void> save({required StoredSecret secret}) async {
    _secrets[secret.id] = secret;
    _expiries[secret.id] = Timer(lifetime, () {
      _drop(id: secret.id);
      if (!_expired.isClosed) _expired.add(secret.id);
    });
  }

  StoredSecret? find({required String id}) => _secrets[id];

  List<StoredSecret> all() => _secrets.values.toList();

  int get count => _secrets.length;

  /// Records that the secret [id] ran at [at], changing nothing else.
  Future<void> markUsed({required String id, required DateTime at}) async {
    if (_secrets[id] case final secret?) _secrets[id] = secret.usedAt(at: at);
  }

  /// Makes [change] of the permission of the secret [id], changing nothing
  /// else.
  void changePermission({
    required String id,
    required SecretPermission Function({required SecretPermission current}) change,
  }) {
    if (_secrets[id] case final secret?) {
      _secrets[id] = secret.withPermission(permission: change(current: secret.permission));
    }
  }

  void setLabel({required String id, required String title, required String? note}) {
    if (_secrets[id] case final secret?) _secrets[id] = secret.withLabel(title: title, note: note);
  }

  /// Gives every secret the session [from] received to the session [to]
  /// instead, as when an agent moves to a new session.
  void moveReceiver({required String from, required String to}) {
    for (final MapEntry(key: id, value: secret) in _secrets.entries.toList()) {
      if (secret.receiverSessionIds.contains(from)) _secrets[id] = secret.withReceiverMoved(from: from, to: to);
    }
  }

  Future<void> delete({required String id}) async => _drop(id: id);

  /// Drops every secret and stops their expiry timers.
  void dispose() {
    for (final timer in _expiries.values) {
      timer.cancel();
    }
    _expiries.clear();
    _secrets.clear();
    unawaited(_expired.close());
  }

  void _drop({required String id}) {
    _expiries.remove(id)?.cancel();
    _secrets.remove(id);
  }
}
