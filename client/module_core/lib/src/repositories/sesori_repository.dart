import "package:injectable/injectable.dart";
import "package:sesori_auth/sesori_auth.dart";
import "package:sesori_shared/sesori_shared.dart";

import "../api/sesori_api.dart";
import "../capabilities/server_connection/request_computer.dart";
import "../logging/logging.dart";
import "models/skill_share_undo.dart";

/// Sesori on the connected computer, stored on its bridge. The wire models are
/// already the domain models; only an Undo's outcome is mapped here.
@lazySingleton
class SesoriRepository({required final SesoriApi _api}) {
  /// The computer's profiles, oldest first, and the harnesses Sesori can run
  /// on. No profile means Sesori is not set up there yet.
  Future<ApiResponse<SesoriState>> loadState() => _api.getState();

  /// How many questions and To-dos wait across every profile on the computer
  /// [bridgeId], which need not be the connected one, or null when it could
  /// not be read.
  Future<int?> waitingCountOn({required String bridgeId}) async => switch (await _api.getStateOn(bridgeId: bridgeId)) {
    SuccessResponse(:final data) => data.profiles.fold<int>(0, (sum, profile) => sum + profile.openCount),
    ErrorResponse() => null,
  };

  /// Sets Sesori up with its first profile [profileName], whose orchestrator
  /// runs on the harness [pluginId], and answers with the new state.
  Future<ApiResponse<SesoriState>> setUp({
    required OnlyComputer computer,
    required String profileName,
    required String pluginId,
  }) => _api.setUp(
    request: SesoriSetupRequest(profileName: profileName, pluginId: pluginId, accountId: null),
    computer: computer,
  );

  /// Undoes Sesori sharing the skill [skillId] of profile [profileId] with
  /// everyone: it goes back to the agents it was attached to before.
  Future<SkillShareUndo> unshareSkill({
    required OnlyComputer computer,
    required String profileId,
    required String skillId,
  }) async {
    return switch (await _api.unshareSkill(profileId: profileId, skillId: skillId, computer: computer)) {
      SuccessResponse() => SkillShareUndo.undone,
      ErrorResponse(error: NonSuccessCodeError(errorCode: 409)) => SkillShareUndo.alreadyUndone,
      ErrorResponse(error: NonSuccessCodeError(errorCode: 404)) => SkillShareUndo.skillGone,
      ErrorResponse(:final error) => () {
        logw("Could not undo sharing skill $skillId of Sesori profile $profileId", error);
        return SkillShareUndo.failed;
      }(),
    };
  }

  /// Adds the empty profile [profileName] to a computer where Sesori is set
  /// up, with its own orchestrator on the harness [pluginId], and answers with
  /// it.
  Future<ApiResponse<SesoriProfileSummary>> addProfile({
    required OnlyComputer computer,
    required String profileName,
    required String pluginId,
  }) => _api.addProfile(
    request: SesoriSetupRequest(profileName: profileName, pluginId: pluginId, accountId: null),
    computer: computer,
  );
}
