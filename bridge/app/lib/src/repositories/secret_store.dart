import "models/stored_secret.dart";

/// Where the secrets of one retention are kept, by id.
abstract interface class SecretStore() {
  Future<void> save({required StoredSecret secret});

  StoredSecret? find({required String id});

  /// Every kept secret, in no particular order.
  List<StoredSecret> all();

  /// Replaces the kept secret of [secret]'s id. Does nothing once that
  /// secret is gone.
  Future<void> update({required StoredSecret secret});

  /// Does nothing when no secret of [id] is kept.
  Future<void> delete({required String id});
}
