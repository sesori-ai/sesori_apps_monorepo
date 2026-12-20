import "dart:async";

import "package:sesori_plugin_interface/sesori_plugin_interface.dart" show Log;
import "package:sesori_shared/sesori_shared.dart";

import "request_router.dart";
import "routed_request.dart";

sealed class const RoutedRequestDispatchResult();

final class const RoutedRequestAccepted({required final PendingRoutedRequest pendingRequest})
    extends RoutedRequestDispatchResult;

final class const RoutedRequestShutdownRejected({required final String requestId}) extends RoutedRequestDispatchResult {
  RelayResponse get response => RelayResponse(
    id: requestId,
    status: 503,
    headers: const {},
    body: "bridge is shutting down",
  );
}

/// Owns route acceptance and the completion barrier shared by every transport.
class RoutedRequestDispatcher({required final RequestRouter _router, required final Duration _drainTimeout}) {
  /// Each route still running, by the completer its caller awaits.
  final Map<Completer<RelayResponse>, _InFlightRoute> _inFlightRoutes = {};

  bool _accepting = true;
  Future<void>? _drainFuture;

  RoutedRequestDispatchResult dispatch({required RelayRequest request}) {
    if (!_accepting) {
      return RoutedRequestShutdownRejected(requestId: request.id);
    }

    final pendingRequest = _router.route(request: request);
    final response = Completer<RelayResponse>();
    _inFlightRoutes[response] = _InFlightRoute(requestId: request.id, routeIdentity: pendingRequest.routeIdentity);
    // The router answers every failure, so the completion never throws. A
    // route that ends after the drain gave up on it finds its caller answered.
    unawaited(
      pendingRequest.completion.then((value) {
        _inFlightRoutes.remove(response);
        if (!response.isCompleted) response.complete(value);
      }),
    );

    return RoutedRequestAccepted(
      pendingRequest: PendingRoutedRequest(
        routeIdentity: pendingRequest.routeIdentity,
        completion: response.future,
      ),
    );
  }

  void beginShutdown() {
    _accepting = false;
  }

  /// Stops accepting and waits up to the drain timeout for the routes in
  /// flight. A route still running then is answered `503` at once, so a stuck
  /// backend call cannot hold up shutdown; whatever it does later is dropped.
  Future<void> drain() => _drainFuture ??= _drain();

  Future<void> _drain() async {
    beginShutdown();
    if (_inFlightRoutes.isEmpty) return;
    Log.i("[shutdown] waiting for ${_inFlightRoutes.length} routed request(s): ${_labels()}");
    try {
      await Future.wait([for (final response in _inFlightRoutes.keys) response.future]).timeout(_drainTimeout);
    } on TimeoutException {
      Log.i(
        "[shutdown] answered 503 to ${_inFlightRoutes.length} routed request(s) still running after "
        "${_drainTimeout.inMilliseconds}ms: ${_labels()}",
      );
      final stuck = Map.of(_inFlightRoutes);
      _inFlightRoutes.clear();
      for (final MapEntry(key: response, value: route) in stuck.entries) {
        response.complete(RoutedRequestShutdownRejected(requestId: route.requestId).response);
      }
    }
  }

  String _labels() => [for (final route in _inFlightRoutes.values) route.routeIdentity.diagnosticLabel].join(", ");
}

class const _InFlightRoute({required final String requestId, required final RouteIdentity routeIdentity});
