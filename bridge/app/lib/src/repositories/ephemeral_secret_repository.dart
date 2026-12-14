import "dart:async";

import "models/stored_secret.dart";

/// The secrets users gave on secret questions, held only in this process,
/// by id.
///
/// Nothing is written to disk: a restarted bridge knows none of them. Each
/// secret is dropped [lifetime] after it was saved.
class EphemeralSecretRepository() {
  static const Duration lifetime = Duration(days: 1);

  final Map<String, StoredSecret> _secrets = <String, StoredSecret>{};
  final Map<String, Timer> _expiries = <String, Timer>{};

  void save({required StoredSecret secret}) {
    _secrets[secret.id] = secret;
    _expiries[secret.id] = Timer(lifetime, () => delete(id: secret.id));
  }

  StoredSecret? find({required String id}) => _secrets[id];

  int get count => _secrets.length;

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
  }
}
