import "dart:async";

import "package:injectable/injectable.dart";

import "../logging/logging.dart";
import "../platform/route_source.dart";
import "../routing/app_routes.dart";
import "models/sesori_computer_state.dart";
import "sesori_profile_service.dart";

/// One mounted home, as [SesoriChatService] tells homes apart. Each home makes
/// its own; two are never equal.
final class SesoriChatHome();

/// Links notifications to Sesori's chat on the home, which is no page of its
/// own: whose session it is, whether it is in front, and asks to show it.
@lazySingleton
class SesoriChatService({
  required final SesoriProfileService _profileService,
  required final RouteSource _routeSource,
}) {
  /// How long a notification waits for Sesori on its computer to load before
  /// its session opens as a page of its own.
  static const _sesoriReadyWait = Duration(seconds: 10);

  final StreamController<void> _showRequests = StreamController.broadcast();

  /// The chat session each mounted home shows, null while it shows another
  /// tab. Homes overlap while one fades into the next; the newest is last.
  final Map<SesoriChatHome, String?> _sessionByHome = {};

  /// Whether the person looks at the chat of session [sessionId] on the home.
  /// The sheet of its own question or permission may lie over it.
  bool isInFront({required String sessionId}) {
    final location = _routeSource.currentLocation;
    return location != null &&
        Uri.parse(location).path == const AppRoute.sesori().buildPath() &&
        !_routeSource.isRouteCovered &&
        _sessionByHome.values.lastOrNull == sessionId;
  }

  /// Asks the home to show its Chat tab.
  Stream<void> get showRequests => _showRequests.stream;

  /// Tells which session's chat [home] shows, null while it shows another tab.
  void setInFront({required SesoriChatHome home, required String? sessionId}) => _sessionByHome[home] = sessionId;

  /// Forgets [home] once it is gone, leaving what a newer home shows.
  void removeHome({required SesoriChatHome home}) => _sessionByHome.remove(home);

  /// The profile on computer [bridgeId] (any, when null) whose Sesori chat is
  /// session [sessionId]. Null for any other session, or when Sesori there
  /// does not load in time.
  Future<String?> profileOfChat({required String sessionId, required String? bridgeId}) async {
    final SesoriComputerState computer;
    try {
      computer = await _profileService.computer
          .firstWhere(
            (computer) => computer is! SesoriComputerPending && (bridgeId == null || computer.bridgeId == bridgeId),
          )
          .timeout(_sesoriReadyWait);
    } on TimeoutException {
      logw("Sesori did not load in time to tell whether session $sessionId is its chat; opening it as a page");
      return null;
    }
    if (computer is! SesoriComputerReady) return null;
    return computer.sesori.profiles.where((profile) => profile.orchestrator?.sessionId == sessionId).firstOrNull?.id;
  }

  /// The name of the profile whose Sesori chat is session [sessionId], as far as
  /// Sesori on the computer the app works on has loaded. Null for any other
  /// session.
  String? loadedProfileNameOfChat({required String sessionId}) => switch (_profileService.computer.value) {
    SesoriComputerReady(:final sesori) =>
      sesori.profiles.where((profile) => profile.orchestrator?.sessionId == sessionId).firstOrNull?.name,
    SesoriComputerPending() ||
    SesoriComputerBridgeOutdated() ||
    SesoriComputerLoadFailed() ||
    SesoriComputerNotSetUp() => null,
  };

  /// Opens the profile [profileId], whose chat [show] then brings up.
  Future<void> openProfile({required String profileId}) => _profileService.select(profileId: profileId);

  /// Shows the open profile's chat on the home.
  void show() => _showRequests.add(null);

  @disposeMethod
  Future<void> dispose() => _showRequests.close();
}
