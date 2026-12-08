import "package:injectable/injectable.dart";
import "package:sesori_auth/sesori_auth.dart";
import "package:sesori_shared/sesori_shared.dart";

import "../api/sesori_api.dart";

/// Sesori on the connected computer, stored on its bridge. The wire models are
/// already the domain models, so nothing is mapped here.
@lazySingleton
class SesoriRepository({required final SesoriApi _api}) {
  /// The computer's profiles, oldest first, and the harnesses Sesori can run
  /// on. No profile means Sesori is not set up there yet.
  Future<ApiResponse<SesoriState>> loadState() => _api.getState();

  /// Sets Sesori up with its first profile [profileName], whose orchestrator
  /// runs on the harness [pluginId], and answers with the new state.
  Future<ApiResponse<SesoriState>> setUp({required String profileName, required String pluginId}) => _api.setUp(
    request: SesoriSetupRequest(profileName: profileName, pluginId: pluginId),
  );

  /// Undoes Sesori sharing the skill [skillId] of profile [profileId] with
  /// everyone: only the agent that learned it loads it again.
  Future<ApiResponse<SesoriSkill>> unshareSkill({required String profileId, required String skillId}) =>
      _api.unshareSkill(profileId: profileId, skillId: skillId);
}
