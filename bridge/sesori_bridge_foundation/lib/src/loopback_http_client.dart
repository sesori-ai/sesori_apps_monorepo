import "dart:io";

/// Whether [host] names this computer.
bool isLoopbackHost({required String host}) =>
    host == "localhost" || (InternetAddress.tryParse(host)?.isLoopback ?? false);

/// An [HttpClient] that always reaches addresses on this computer directly.
/// Dart's own default uses the environment's proxy for them too, unless
/// `NO_PROXY` lists them. Other addresses keep that default.
HttpClient createLoopbackDirectHttpClient() =>
    HttpClient()
      ..findProxy = (url) => isLoopbackHost(host: url.host) ? "DIRECT" : HttpClient.findProxyFromEnvironment(url);
