import "package:collection/collection.dart";
import "package:injectable/injectable.dart";
import "package:sesori_auth/sesori_auth.dart";

import "../capabilities/relay/bridge_key_lookup.dart";
import "../repositories/bridge_repository.dart";

/// Answers the relay handshake's [BridgeKeyLookup] from a fresh
/// `GET /auth/bridges`. It fails closed: an error response, or a bridge the
/// list does not name (for example a revoked one), throws.
@LazySingleton(as: BridgeKeyLookup)
class BridgeKeyDirectoryService({required final BridgeRepository _bridgeRepository}) implements BridgeKeyLookup {
  @override
  Future<BridgeDirectoryKey> lookup({required String bridgeId}) async {
    switch (await _bridgeRepository.getRegisteredBridges()) {
      case SuccessResponse(data: final bridges):
        final bridge = bridges.firstWhereOrNull((bridge) => bridge.id == bridgeId);
        if (bridge == null) throw BridgeKeyLookupException(message: "Bridge $bridgeId is not in the key directory");
        return (identityKey: bridge.identityKey, legacyHandshakeAllowed: bridge.legacyHandshakeAllowed);
      case ErrorResponse(:final error):
        throw BridgeKeyLookupException(message: "Key directory unavailable: ${error.toString()}");
    }
  }
}
