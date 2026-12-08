import "package:injectable/injectable.dart";
import "package:sesori_auth/sesori_auth.dart";
import "package:sesori_shared/sesori_shared.dart";

import "client/relay_http_client.dart";

/// Sesori's state on the connected computer: its profiles and the harnesses
/// it can run on.
@lazySingleton
class SesoriApi({required final RelayHttpApiClient _client}) {
  /// Setup may start a dormant harness and open the orchestrator's session
  /// before the bridge answers, as creating a session does.
  static const _setUpTimeout = Duration(seconds: 180);

  Future<ApiResponse<SesoriState>> getState() => _client.get("/sesori", fromJson: SesoriState.fromJson);

  Future<ApiResponse<SesoriState>> setUp({required SesoriSetupRequest request}) => _client.postWithTimeout(
    "/sesori/setup",
    fromJson: SesoriState.fromJson,
    body: request,
    timeout: _setUpTimeout,
  );

  Future<ApiResponse<SesoriSkill>> unshareSkill({required String profileId, required String skillId}) => _client.post(
    "/skills/${Uri.encodeComponent(skillId)}/unshare",
    fromJson: SesoriSkill.fromJson,
    body: null,
    queryParameters: {"profile": profileId},
  );

  /// Starts the new profile's orchestrator as setup does, so it waits as
  /// long.
  Future<ApiResponse<SesoriProfileSummary>> addProfile({required SesoriSetupRequest request}) =>
      _client.postWithTimeout(
        "/sesori/profiles",
        fromJson: SesoriProfileSummary.fromJson,
        body: request,
        timeout: _setUpTimeout,
      );
}
