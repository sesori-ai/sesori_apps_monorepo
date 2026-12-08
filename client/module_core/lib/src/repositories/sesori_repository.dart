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

  /// Adds the empty profile [profileName] to a computer where Sesori is set
  /// up, with its own orchestrator on the harness [pluginId], and answers with
  /// it.
  Future<ApiResponse<SesoriProfileSummary>> addProfile({required String profileName, required String pluginId}) =>
      _api.addProfile(
        request: SesoriSetupRequest(profileName: profileName, pluginId: pluginId),
      );
}
