import "package:injectable/injectable.dart";
import "package:sesori_dart_core/sesori_dart_core.dart";

/// Puts the identity key of the bridge this desktop app hosts into the
/// account's key directory. The hosted bridge holds only an access token,
/// which cannot write keys, so it hands its key over on `registered` and the
/// app registers it with its own refresh token. Phones then verify that
/// bridge's signed handshake against the directory.
@lazySingleton
class HostedBridgeIdentityKeyService({
  required final BridgeRepository _bridgeRepository,
  required final BridgeIdentityKeyRegistrar _registrar,
}) {
  /// Registers [identityKey] for [bridgeId] unless the directory already
  /// lists it. Best effort: a failure is logged, and the hosted bridge's next
  /// `registered` (on its next start) tries again.
  Future<void> syncIdentityKey({required String bridgeId, required String identityKey}) async {
    try {
      final listed = switch (await _bridgeRepository.getRegisteredBridges()) {
        SuccessResponse(:final data) => data.where((bridge) => bridge.id == bridgeId).firstOrNull?.identityKey,
        ErrorResponse(:final error) => throw error,
      };
      if (listed == identityKey) return;
      await _registrar.registerBridgeIdentityKey(bridgeId: bridgeId, identityKey: identityKey);
      logi("Registered the identity key of hosted bridge $bridgeId");
    } on Object catch (error, stackTrace) {
      logw("Failed to register the identity key of hosted bridge $bridgeId", error, stackTrace);
    }
  }
}
