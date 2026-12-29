import "dart:async";
import "dart:convert";
import "dart:io";

import "package:injectable/injectable.dart";
import "package:rxdart/rxdart.dart";

import "../../logging/logging.dart";

/// Owns one exact loopback callback listener. Binding never uses shared sockets.
///
/// "localhost" is 127.0.0.1 or ::1, in an order that changes, and a browser may try either. So the listener takes both:
/// otherwise another program on the other address could get the return.
@lazySingleton
class PluginAuthenticationLoopbackServer() {
  Future<PluginAuthenticationLoopbackSession> bind({
    required Uri expectedCallbackUri,
    required String? expectedState,
    required Uri? bounceUri,
  }) async {
    final session = PluginAuthenticationLoopbackSession._(
      expectedCallbackUri: expectedCallbackUri,
      expectedState: expectedState,
      bounceUri: bounceUri,
    );
    await session._listen();
    return session;
  }
}

class PluginAuthenticationLoopbackSession._({
  required final Uri expectedCallbackUri,

  /// The state this sign-in's page must return, or null when its address named none.
  required final String? expectedState,
  required final Uri? bounceUri,
}) {
  final Completer<Uri?> _callback = Completer<Uri?>();
  final List<HttpServer> _servers = [];
  final CompositeSubscription _requests = CompositeSubscription();
  Future<void>? _relisten;
  bool _answered = false;
  bool _discards = false;
  bool _closed = false;

  /// The address the browser returned with, null once closed without one, or an
  /// error when the listener was lost and couldn't start again.
  Future<Uri?> get callback => _callback.future;

  /// From now on the return only leads the user back to the app: its address is dropped at once.
  void discardReturn() => _discards = true;

  /// Starts the listener again on the same address: the system may take the
  /// socket of a suspended app away without telling it.
  Future<void> listenAgain() => _relisten ??= _replaceListener().whenComplete(() => _relisten = null);

  Future<void> _replaceListener() async {
    if (_closed || _answered) return;
    try {
      await _stopListening();
      await _listen();
      if (_closed) await _stopListening();
    } on Object catch (error, stackTrace) {
      if (!_callback.isCompleted) _callback.completeError(error, stackTrace);
    }
  }

  Future<void> _listen() async {
    final host = expectedCallbackUri.host;
    if (host != "localhost") return await _listenOn(address: InternetAddress(host));
    SocketException? missing;
    for (final address in [InternetAddress.loopbackIPv4, InternetAddress.loopbackIPv6]) {
      try {
        await _listenOn(address: address);
      } on SocketException catch (error) {
        // A phone may have only one of the two. Any other failure, such as a port in use, ends the start.
        if (!_isMissingAddress(error: error)) {
          await _stopListening();
          rethrow;
        }
        missing = error;
      }
    }
    if (_servers.isEmpty && missing != null) throw missing;
  }

  Future<void> _listenOn({required InternetAddress address}) async {
    final server = await HttpServer.bind(address, expectedCallbackUri.port, shared: false);
    _servers.add(server);
    _requests.add(
      server.listen(
        _handle,
        onError: (Object error, StackTrace stackTrace) {
          logw("The sign-in listener failed; listening again", error, stackTrace);
          unawaited(listenAgain());
        },
        onDone: () => unawaited(listenAgain()),
        cancelOnError: false,
      ),
    );
  }

  Future<void> _stopListening() async {
    final servers = List.of(_servers);
    _servers.clear();
    // Without its subscription, a closing server doesn't count as lost.
    await _requests.clear();
    for (final server in servers) {
      await server.close(force: true);
    }
  }

  Future<void> _handle(HttpRequest request) async {
    final matches =
        request.method == "GET" &&
        request.uri.path == expectedCallbackUri.path &&
        request.uri.userInfo.isEmpty &&
        request.uri.fragment.isEmpty &&
        (expectedState == null || authenticationState(uri: request.uri) == expectedState);
    if (!matches || _answered) {
      request.response.statusCode = HttpStatus.notFound;
      await request.response.close();
      return;
    }
    _answered = true;

    final captured = _discards
        ? null
        : Uri(
            scheme: expectedCallbackUri.scheme,
            host: expectedCallbackUri.host,
            port: expectedCallbackUri.port,
            path: expectedCallbackUri.path,
            query: request.uri.query,
          );
    final bounce = bounceUri;
    if (bounce != null) {
      request.response
        ..statusCode = HttpStatus.found
        ..headers.set(HttpHeaders.locationHeader, bounce.toString());
    } else {
      request.response
        ..statusCode = HttpStatus.ok
        ..headers.contentType = ContentType.html
        ..write(
          "<!doctype html><html><body><h1>Sign-in received</h1> "
          "<p>Return to Sesori to finish signing in.</p></body></html>",
        );
    }
    await request.response.close();
    if (!_callback.isCompleted) _callback.complete(captured);
  }

  Future<void> close() async {
    if (_closed) return;
    _closed = true;
    if (!_callback.isCompleted) _callback.complete(null);
    await _relisten;
    await _stopListening();
  }
}

/// The OAuth state in [uri], if any. Latin-1 keeps a malformed query from throwing.
String? authenticationState({required Uri uri}) => Uri.splitQueryString(uri.query, encoding: latin1)["state"];

/// EADDRNOTAVAIL or EAFNOSUPPORT, by their numbers on macOS and iOS, Linux and Android, and Windows.
bool _isMissingAddress({required SocketException error}) =>
    const {49, 47, 99, 97, 10049, 10047}.contains(error.osError?.errorCode);
