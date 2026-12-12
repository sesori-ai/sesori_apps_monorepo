import "package:sesori_bridge_foundation/sesori_bridge_foundation.dart" show NetworkReachabilityApi;

/// Online until a test says otherwise; counts the checks.
class FakeNetworkReachability() implements NetworkReachabilityApi {
  bool online = true;
  int checks = 0;

  @override
  Future<bool> isOnline() async {
    checks++;
    return online;
  }
}
