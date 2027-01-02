import "../platform/notification_open_request.dart";
import "../platform/route_dispatcher.dart";
import "../platform/route_source.dart";
import "app_routes.dart";

/// Opens the session or agent page [request] points at on top of the shell's
/// home, or the home alone for one that names neither; an Inbox item opens over it.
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
  final home = routeDispatcher.homePath;
  final AppRouteSessionDetail sessionDetail;
  switch (request.target) {
    case NotificationOpenInboxItem() || NotificationOpenInbox() || NotificationOpenHome():
      routeDispatcher.replaceStack(stack: RouteStack(paths: [home]));
      return;
    case NotificationOpenAgent(:final agentId):
      final agentPage = AppRouteSesoriAgent(agentId: agentId, name: null);
      routeDispatcher.replaceStack(stack: RouteStack(paths: [home, agentPage.buildPath()]));
      return;
    case NotificationOpenSession(:final projectId, :final sessionId, :final sessionTitle):
      sessionDetail = AppRouteSessionDetail(
        projectId: projectId,
        projectName: null,
        sessionId: sessionId,
        sessionTitle: sessionTitle,
        readOnly: false,
      );
  }
  final location = switch (routeSource.currentLocation) {
    final location? when keepIfAlreadyShown => Uri.parse(location),
    _ => null,
  };
  if (location != null && sessionDetail.showsEditableLocation(location: location)) return;
  routeDispatcher.replaceStack(stack: RouteStack(paths: [home, sessionDetail.buildPath()]));
}
