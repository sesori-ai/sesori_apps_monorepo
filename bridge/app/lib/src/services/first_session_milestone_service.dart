import "package:sesori_plugin_interface/sesori_plugin_interface.dart" show Log;
import "package:sesori_shared/sesori_shared.dart" show parseJwtUserId;

import "../auth/bridge_id_provider.dart";
import "../auth/token_refresher.dart";
import "../foundation/abortable_request.dart";
import "../repositories/first_session_milestone_repository.dart";

/// Records the account's first-session activation milestone with the auth
/// server, once. The auth server's optional emails need it, so it does not
/// depend on the analytics preference.
///
/// A marker per account keeps it from being sent again. A failed call is
/// logged, and the next [recordIfNeeded] sends it again.
class FirstSessionMilestoneService({
  required final FirstSessionMilestoneRepository _repository,
  required final TokenRefresher _tokenRefresher,
  required final BridgeIdProvider _bridgeIdProvider,
  required final String _authBackendUrl,
}) {
  final AbortSignal _abortSignal = AbortSignal();
  bool _recorded = false;
  bool _recording = false;

  /// Whether this run recorded the milestone or found its marker.
  bool get isRecorded => _recorded;

  Future<void> recordIfNeeded() async {
    if (_recorded || _recording) return;
    _recording = true;
    try {
      final userId = parseJwtUserId(await _tokenRefresher.getAccessToken());
      if (userId == null) {
        Log.w("[activation] access token has no readable userId claim; first session not recorded yet");
        return;
      }
      if (await _repository.isRecorded(authBackendUrl: _authBackendUrl, userId: userId)) {
        _recorded = true;
        return;
      }
      await _repository.recordOnServer(bridgeId: _bridgeIdProvider.bridgeId, abortSignal: _abortSignal);
      _recorded = true;
      Log.d("[activation] first session recorded");
      await _saveMarker(userId: userId);
    } catch (error, stackTrace) {
      if (_abortSignal.isAborted) return;
      Log.w("[activation] failed to record the first session; retrying after a later reply", error, stackTrace);
    } finally {
      _recording = false;
    }
  }

  /// Without the marker the next start sends it again, which the server
  /// ignores.
  Future<void> _saveMarker({required String userId}) async {
    try {
      await _repository.markRecorded(authBackendUrl: _authBackendUrl, userId: userId);
    } catch (error, stackTrace) {
      Log.w("[activation] could not save that the first session was recorded", error, stackTrace);
    }
  }

  void dispose() => _abortSignal.abort();
}
