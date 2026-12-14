import "models/stored_secret.dart";

/// Where the bridge keeps the secrets users give on secret questions, by id.
///
/// [MemorySecretStore] keeps ephemeral secrets on every platform; persistent
/// ones move to the OS credential store, a second implementation, once that
/// backend lands. No implementation writes a value to disk in plaintext.
abstract interface class SecretStore() {
  /// Whether secrets saved here outlive the bridge. Where none can, agents
  /// may ask only for ephemeral secrets.
  bool get canPersist;

  Future<void> save({required StoredSecret secret});

  Future<StoredSecret?> find({required String id});

  Future<void> delete({required String id});
}

/// Secrets held only in this process: a restarted bridge knows none of them.
class MemorySecretStore() implements SecretStore {
  final Map<String, StoredSecret> _secrets = <String, StoredSecret>{};

  @override
  bool get canPersist => false;

  @override
  Future<void> save({required StoredSecret secret}) async => _secrets[secret.id] = secret;

  @override
  Future<StoredSecret?> find({required String id}) async => _secrets[id];

  @override
  Future<void> delete({required String id}) async => _secrets.remove(id);

  /// Drops every secret.
  void clear() => _secrets.clear();
}
