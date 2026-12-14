import "dart:convert";

import "../api/os_secret_storage_api.dart";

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

sealed class const SecretStoreProbeResult();

final class const SecretStoreProbePassed({
  /// What the step saw, for the build log.
  required final String detail,
}) extends SecretStoreProbeResult;

final class const SecretStoreProbeFailed({required final String reason}) extends SecretStoreProbeResult;

/// Runs one probe step. [_releaseStore] runs the production release check
/// first; [_uncheckedStore] skips it, so only the keychain itself can refuse
/// a copy signed as another identifier. Both target the same throwaway
/// keychain and [scope].
class const SecretStoreProbeService({
  required final OsSecretStorageApi _releaseStore,
  required final OsSecretStorageApi _uncheckedStore,
}) {
  static const String scope = "release-probe";
  static const String _probeId = "probe";
  static const String _probeValue = "sesori-release-probe";

  Future<SecretStoreProbeResult> run({required SecretStoreProbeStep step}) async {
    try {
      return switch (step) {
        SecretStoreProbeStep.write => await _write(),
        SecretStoreProbeStep.refused => await _refused(),
        SecretStoreProbeStep.read => await _read(),
      };
    } on OsSecretStorageException catch (error) {
      return SecretStoreProbeFailed(reason: "the keychain failed with ${error.status}");
    }
  }

  Future<SecretStoreProbeResult> _write() async {
    if (await _releaseStore.check() case OsSecretStorageUnavailable(:final reason)) {
      return SecretStoreProbeFailed(reason: "the secret store is unavailable: $reason");
    }
    await _releaseStore.write(id: _probeId, value: utf8.encode(_probeValue));
    return const SecretStoreProbePassed(detail: "wrote the probe value");
  }

  /// Read only: no check, so nothing is written.
  Future<SecretStoreProbeResult> _refused() async {
    try {
      final stored = await _uncheckedStore.read(id: _probeId);
      return SecretStoreProbeFailed(
        reason: stored == null
            ? "the probe value was missing, so the refusal wasn't tested"
            : "the keychain gave the probe value to a copy signed as another identifier",
      );
    } on OsSecretStorageException catch (error) {
      if (!error.isUntrustedCodeRefusal) rethrow;
      return SecretStoreProbePassed(detail: "the keychain refused the other identifier with ${error.status}");
    }
  }

  Future<SecretStoreProbeResult> _read() async {
    if (await _releaseStore.check() case OsSecretStorageUnavailable(:final reason)) {
      return SecretStoreProbeFailed(reason: "the secret store is unavailable: $reason");
    }
    final stored = await _releaseStore.read(id: _probeId);
    await _releaseStore.delete(id: _probeId);
    if (stored == null || utf8.decode(stored) != _probeValue) {
      return const SecretStoreProbeFailed(reason: "the updated build did not read the probe value");
    }
    return const SecretStoreProbePassed(detail: "read and deleted the probe value");
  }
}
