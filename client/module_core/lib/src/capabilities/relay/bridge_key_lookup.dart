/// One bridge's entry in the auth server's key directory.
typedef BridgeDirectoryKey = ({String? identityKey, bool legacyHandshakeAllowed});

/// Reads one bridge's directory entry for the relay handshake. Every call
/// fetches fresh: a cached entry may predate the bridge registering its key.
abstract interface class BridgeKeyLookup() {
  /// The directory entry for [bridgeId]. Throws [BridgeKeyLookupException]
  /// when the directory can't be fetched in time or does not list [bridgeId].
  Future<BridgeDirectoryKey> lookup({required String bridgeId});
}

/// The bridge key directory could not confirm a bridge's key, so the
/// handshake can't be checked and must not proceed. Retryable: the directory
/// may answer, or list the bridge's key, on a later attempt. [innerError] is
/// the failure behind it, such as the `ApiError` or a timeout; [toString]
/// names only its type, since an API error may carry response payload.
final class const BridgeKeyLookupException({required final String message, required final Object? innerError})
    implements Exception {
  @override
  String toString() => switch (innerError) {
    null => "BridgeKeyLookupException: $message",
    final cause => "BridgeKeyLookupException: $message (cause: ${cause.runtimeType.toString()})",
  };
}
