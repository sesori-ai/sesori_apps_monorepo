import "../repositories/secret_store_probe_repository.dart";

/// The release build's keychain continuity probe, one launch per step.
enum SecretStoreProbeStep() {
  /// The release build stores the probe value.
  write,

  /// A copy signed as another identifier must be refused without a prompt.
  refused,

  /// An updated build (same identity, different code hash) reads the value
  /// without a prompt, then deletes it.
  read,
}

/// Runs one probe step. The order matters: write and read bracket the
/// refusal, so a keychain that locked fails the read instead of passing as a
/// refusal.
class const SecretStoreProbeService({required final SecretStoreProbeRepository _repository}) {
  Future<SecretStoreProbeResult> run({required SecretStoreProbeStep step}) => switch (step) {
    SecretStoreProbeStep.write => _repository.write(),
    SecretStoreProbeStep.refused => _repository.refused(),
    SecretStoreProbeStep.read => _repository.readAndDelete(),
  };
}
