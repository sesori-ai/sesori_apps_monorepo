import "package:rxdart/rxdart.dart";

import "../routing/app_routes.dart";

/// Exposes navigation observations without depending on Flutter or GoRouter.
/// Consumer-layer code can inspect route definitions.
///
/// The Flutter app provides a concrete implementation backed by GoRouter.
/// See also: [LifecycleSource] for app-level lifecycle.
abstract interface class RouteSource() {
  ValueStream<AppRouteDef?> get currentRouteStream;

  /// Resolved location of the topmost route — path parameters substituted and
  /// the query string kept, for example
  /// `/sessions/p1/s1?readOnly=true`.
  ///
  /// [currentRouteStream] identifies only which *kind* of page is visible.
  /// Callers that must distinguish one session from another, or one variant of
  /// a screen from another, need the resolved location. The query is part of
  /// that: `readOnly` alone separates the editable session detail from the
  /// read-only one. Null before the router resolves its first configuration.
  String? get currentLocation;

  /// Whether a sheet, a dialog or another page the router does not know lies
  /// over the topmost route, which [currentLocation] keeps naming meanwhile.
  /// The sheet of that session's own question or permission does not count.
  bool get isRouteCovered;

  /// The id of the question page or To-do on screen with nothing over it, or
  /// null while there is none.
  String? get inboxItemInFront;
}

extension RouteSourceX on RouteSource {
  AppRouteDef? get currentRoute => currentRouteStream.value;
}
