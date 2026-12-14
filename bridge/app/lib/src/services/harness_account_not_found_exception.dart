/// Thrown when a request names a harness account that was never added for
/// [pluginId], or was removed since.
class const HarnessAccountNotFoundException({required final String pluginId, required final String accountId})
    implements Exception {
  @override
  String toString() => "Harness account $accountId not found for plugin $pluginId";
}
