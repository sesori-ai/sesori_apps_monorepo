import "dart:async";

import "models/stored_secret.dart";

/// The secrets users gave on secret questions, held only in this process,
/// by id.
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

  void save({required StoredSecret secret}) {
    _secrets[secret.id] = secret;
    _expiries[secret.id] = Timer(lifetime, () {
      delete(id: secret.id);
      if (!_expired.isClosed) _expired.add(secret.id);
    });
  }

  StoredSecret? find({required String id}) => _secrets[id];

  /// Every kept secret, in no particular order.
  List<StoredSecret> all() => _secrets.values.toList();

  int get count => _secrets.length;

  /// Replaces the kept secret of [secret]'s id, keeping its expiry. Does
  /// nothing once that secret is gone.
  void update({required StoredSecret secret}) {
    if (_secrets.containsKey(secret.id)) _secrets[secret.id] = secret;
  }

  void delete({required String id}) {
    _expiries.remove(id)?.cancel();
    _secrets.remove(id);
  }

  /// Drops every secret and stops their expiry timers.
  void dispose() {
    for (final timer in _expiries.values) {
      timer.cancel();
    }
    _expiries.clear();
    _secrets.clear();
    unawaited(_expired.close());
  }
}
