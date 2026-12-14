import "dart:async";

import "package:sesori_shared/sesori_shared.dart";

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

  /// Every kept secret, newest first, as Settings › Secrets lists it: no
  /// value, only what the user needs to recognise it. [askedBy] holds the
  /// name of each secret's asker by secret id.
  List<SesoriSecretSummary> summaries({required Map<String, String?> askedBy}) => [
    for (final secret in all()..sort((a, b) => b.receivedAt.compareTo(a.receivedAt)))
      SesoriSecretSummary(
        id: secret.id,
        title: secret.title,
        form: secret.value.form,
        retention: PageSecretRetention.ephemeral,
        askedBy: askedBy[secret.id],
        receivedAt: secret.receivedAt.millisecondsSinceEpoch,
        expiresAt: secret.receivedAt.add(lifetime).millisecondsSinceEpoch,
        lastUsedAt: secret.lastUsedAt?.millisecondsSinceEpoch,
        alwaysAllowed: secret.alwaysAllowed,
      ),
  ];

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
