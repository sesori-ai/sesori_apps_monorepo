import "dart:async";

import "package:collection/collection.dart";
import "package:injectable/injectable.dart";
import "package:sesori_auth/sesori_auth.dart";
import "package:sesori_shared/sesori_shared.dart";

import "../capabilities/relay/bridge_key_lookup.dart";
import "../repositories/bridge_repository.dart";

/// Answers the relay handshake's [BridgeKeyLookup] from a fresh
/// `GET /auth/bridges`. It fails closed: an error response, no answer within
/// [lookupTimeout], or a bridge the list does not name (for example a revoked
/// one) throws. It keeps no state, so nothing outlives a logout.
@LazySingleton(as: BridgeKeyLookup)
class BridgeKeyDirectoryService({required final BridgeRepository _bridgeRepository}) implements BridgeKeyLookup {
  /// Bounds the lookup, which runs after the relay's own handshake deadline.
  static const lookupTimeout = Duration(seconds: 10);

  @override
  Future<BridgeDirectoryKey> lookup({required String bridgeId}) async {
    final ApiResponse<List<BridgeSummary>> response;
    try {
      response = await _bridgeRepository.getRegisteredBridges().timeout(lookupTimeout);
    } on TimeoutException catch (error) {
      throw BridgeKeyLookupException(message: "Key directory did not answer in time", innerError: error);
    }
    switch (response) {
      case SuccessResponse(data: final bridges):
        final bridge = bridges.firstWhereOrNull((bridge) => bridge.id == bridgeId);
        if (bridge == null) {
          throw BridgeKeyLookupException(message: "Bridge $bridgeId is not in the key directory", innerError: null);
        }
        return (identityKey: bridge.identityKey, legacyHandshakeAllowed: bridge.legacyHandshakeAllowed);
      case ErrorResponse(:final error):
        throw BridgeKeyLookupException(message: "Key directory unavailable", innerError: error);
    }
  }
}
