import "dart:async";

import "package:injectable/injectable.dart";

import "../logging/logging.dart";
import "models/sesori_computer_state.dart";
import "sesori_profile_service.dart";

/// Links notifications to Sesori's chat on the home, which is no page of its
/// own: whose session it is, whether it is in front, and asks to show it.
@lazySingleton
class SesoriChatService({required final SesoriProfileService _profileService}) {
  /// How long a notification waits for Sesori on its computer to load before
  /// its session opens as a page of its own.
  static const _sesoriReadyWait = Duration(seconds: 10);

  final StreamController<void> _showRequests = StreamController.broadcast();
  String? _sessionInFront;

  /// The session whose chat the home shows, or null while it shows another
  /// tab. A page or a sheet may lie over the home.
  String? get sessionInFront => _sessionInFront;

  /// Asks the home to show its Chat tab.
  Stream<void> get showRequests => _showRequests.stream;

  void setInFront({required String? sessionId}) => _sessionInFront = sessionId;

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

  /// Opens the profile [profileId] and shows its chat on the home.
  Future<void> show({required String profileId}) async {
    await _profileService.select(profileId: profileId);
    _showRequests.add(null);
  }

  @disposeMethod
  Future<void> dispose() => _showRequests.close();
}
