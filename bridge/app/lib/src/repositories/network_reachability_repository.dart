import "package:sesori_bridge_foundation/sesori_bridge_foundation.dart" show NetworkReachabilityApi;

/// Whether this computer is online, for the services that hold back work
/// that failed offline. Ask only after a failure: each answer is a lookup.
class NetworkReachabilityRepository({required final NetworkReachabilityApi _api}) {
  Future<bool> isOnline() => _api.isOnline();
}
