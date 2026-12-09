import "../platform/notification_open_request.dart";
import "../platform/route_dispatcher.dart";
import "../platform/route_source.dart";
import "app_routes.dart";

/// Opens the session [request] points at on top of the shell's home, or the
/// home alone for a notification that names no session.
///
/// Replacing the stack tears down a live session detail screen and builds a new
/// one, whose cubit starts from `loading` and refetches the whole session before
/// any prompt can be shown. With [keepIfAlreadyShown], a request for the
/// editable session already on top changes nothing: the mounted
/// screen keeps itself current, so navigating again only costs a reload. Pass
/// false after a computer switch, since the screen on top then belongs to the
/// previous computer.
void openNotificationTarget({
  required NotificationOpenRequest request,
  required RouteDispatcher routeDispatcher,
  required RouteSource routeSource,
  required bool keepIfAlreadyShown,
}) {
  final sessionDetail = switch (request.target) {
    NotificationOpenSession(:final projectId, :final sessionId, :final sessionTitle) => AppRouteSessionDetail(
      projectId: projectId,
      projectName: null,
      sessionId: sessionId,
      sessionTitle: sessionTitle,
      readOnly: false,
      fromLaunch: false,
    ),
    NotificationOpenHome() => null,
  };
  if (sessionDetail == null) {
    routeDispatcher.replaceStack(stack: RouteStack(paths: [routeDispatcher.homePath]));
    return;
  }
  final location = switch (routeSource.currentLocation) {
    final location? when keepIfAlreadyShown => Uri.parse(location),
    _ => null,
  };
  if (location != null && sessionDetail.showsEditableLocation(location: location)) return;
  routeDispatcher.replaceStack(
    stack: RouteStack(paths: [routeDispatcher.homePath, sessionDetail.buildPath()]),
  );
}
