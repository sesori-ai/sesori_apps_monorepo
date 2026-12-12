import "dart:async";
import "dart:io";

/// Tells whether this computer is online by looking up a well-known name.
/// Callers ask only after something that needs the network failed, so it
/// never probes on its own.
///
/// ponytail: a resolver that answers from its cache while offline reads as
/// online; the failure then counts as it did before this check existed.
class const NetworkReachabilityApi() {
  /// A lookup that takes longer than this reads as offline.
  static const Duration timeout = Duration(seconds: 3);

  /// Not a host the callers talk to, so its own outage cannot read as one of
  /// this computer.
  static const String _probeHost = "google.com";

  /// False when the lookup fails or takes longer than [timeout].
  Future<bool> isOnline() async {
    try {
      final addresses = await InternetAddress.lookup(_probeHost).timeout(timeout);
      return addresses.isNotEmpty;
    } on SocketException {
      return false;
    } on TimeoutException {
      return false;
    }
  }
}
