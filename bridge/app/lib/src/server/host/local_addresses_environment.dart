const List<String> _proxyNames = ["HTTP_PROXY", "HTTPS_PROXY", "ALL_PROXY"];
const List<String> _localAddresses = ["localhost", "127.0.0.1", "::1"];

/// The variables that let a child with [environment] reach addresses on this
/// computer directly: `NO_PROXY` in both spellings, with the entries the user
/// has in either and the local addresses. Empty without a proxy.
Map<String, String> localAddressesEnvironment({required Map<String, String> environment}) {
  final hasProxy = _proxyNames
      .expand((name) => [name, name.toLowerCase()])
      .any((name) => environment[name]?.trim().isNotEmpty ?? false);
  if (!hasProxy) return const {};
  final entries = {
    for (final name in ["NO_PROXY", "no_proxy"]) ...?environment[name]?.split(RegExp(r"[,\s]+")),
  }..remove("");
  final value = entries.contains("*") ? "*" : {...entries, ..._localAddresses}.join(",");
  return {"NO_PROXY": value, "no_proxy": value};
}
