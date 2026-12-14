import "dart:async";

import "models/stored_secret.dart";
import "secret_store.dart";

/// The ephemeral secrets users gave on secret questions, held only in this
/// process, by id.
///
/// Nothing is written to disk: a restarted bridge knows none of them. Each
/// secret is dropped [lifetime] after it was saved, and its id then goes to
/// [expired].
class EphemeralSecretRepository() implements SecretStore {
  static const Duration lifetime = Duration(days: 1);

  final Map<String, StoredSecret> _secrets = <String, StoredSecret>{};
  final Map<String, Timer> _expiries = <String, Timer>{};
  final StreamController<String> _expired = StreamController<String>.broadcast();

  /// The id of each secret as its [lifetime] ends and it is dropped.
  Stream<String> get expired => _expired.stream;

  @override
  Future<void> save({required StoredSecret secret}) async {
    _secrets[secret.id] = secret;
    _expiries[secret.id] = Timer(lifetime, () {
      _drop(id: secret.id);
      if (!_expired.isClosed) _expired.add(secret.id);
    });
  }

  @override
  StoredSecret? find({required String id}) => _secrets[id];

  @override
  List<StoredSecret> all() => _secrets.values.toList();

  int get count => _secrets.length;

  /// Replaces the kept secret of [secret]'s id, keeping its expiry.
  @override
  Future<void> update({required StoredSecret secret}) async {
    if (_secrets.containsKey(secret.id)) _secrets[secret.id] = secret;
  }

  @override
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
