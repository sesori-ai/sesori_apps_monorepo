import "dart:convert";

import "../api/os_secret_storage_api.dart";

sealed class const SecretStoreProbeResult();

final class const SecretStoreProbePassed({
  /// What the step saw, for the build log.
  required final String detail,
}) extends SecretStoreProbeResult;

final class const SecretStoreProbeFailed({required final String reason}) extends SecretStoreProbeResult;

/// The release probe's keychain operations, each mapped to a typed result.
class const SecretStoreProbeRepository({required final ReleaseProbeKeychainApi _api}) {
  static const String _probeValue = "sesori-release-probe";

  Future<SecretStoreProbeResult> write() => _failing(() async {
    if (await _api.check() case OsSecretStorageUnavailable(:final reason)) {
      return SecretStoreProbeFailed(reason: "the secret store is unavailable: $reason");
    }
    await _api.write(value: utf8.encode(_probeValue));
    return const SecretStoreProbePassed(detail: "wrote the probe value");
  });

  /// Read only: no check, so nothing is written.
  Future<SecretStoreProbeResult> refused() => _failing(() async {
    try {
      final stored = await _api.readUnchecked();
      return SecretStoreProbeFailed(
        reason: stored == null
            ? "the probe value was missing, so the refusal wasn't tested"
            : "the keychain gave the probe value to a copy signed as another identifier",
      );
    } on OsSecretStorageException catch (error) {
      if (!error.isUntrustedCodeRefusal) rethrow;
      return SecretStoreProbePassed(detail: "the keychain refused the other identifier with ${error.status}");
    }
  });

  Future<SecretStoreProbeResult> readAndDelete() => _failing(() async {
    if (await _api.check() case OsSecretStorageUnavailable(:final reason)) {
      return SecretStoreProbeFailed(reason: "the secret store is unavailable: $reason");
    }
    final stored = await _api.read();
    await _api.delete();
    if (stored == null || utf8.decode(stored) != _probeValue) {
      return const SecretStoreProbeFailed(reason: "the updated build did not read the probe value");
    }
    return const SecretStoreProbePassed(detail: "read and deleted the probe value");
  });

  static Future<SecretStoreProbeResult> _failing(Future<SecretStoreProbeResult> Function() step) async {
    try {
      return await step();
    } on OsSecretStorageException catch (error) {
      return SecretStoreProbeFailed(reason: "the keychain failed with ${error.status}");
    }
  }
}
