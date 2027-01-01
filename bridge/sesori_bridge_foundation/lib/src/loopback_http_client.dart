import "dart:io";

/// Whether [host] names this computer.
bool isLoopbackHost({required String host}) =>
    host == "localhost" || (InternetAddress.tryParse(host)?.isLoopback ?? false);

/// An [HttpClient] that always reaches addresses on this computer directly.
/// Other addresses keep Dart's default, the environment's proxy.
HttpClient createLoopbackDirectHttpClient() =>
    HttpClient()
      ..findProxy = (url) => isLoopbackHost(host: url.host) ? "DIRECT" : HttpClient.findProxyFromEnvironment(url);
