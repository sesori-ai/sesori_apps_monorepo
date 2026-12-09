import "package:sesori_plugin_interface/sesori_plugin_interface.dart" show Log;
import "package:sesori_shared/sesori_shared.dart" show parseJwtUserId;

import "../api/models/record_first_session_request.dart";
import "../api/sesori_server_api.dart";
import "../auth/bridge_id_provider.dart";
import "../auth/token_refresher.dart";
import "../foundation/abortable_request.dart";

/// Records the signed-in account's first-session activation milestone with the
/// auth server, once per account per run. The auth server's optional emails
/// need it, so it does not depend on the analytics preference.
///
/// The server keeps the earliest time, so sending it again in a later run is
/// harmless. A failed call is logged and sent again by the next
/// [recordIfNeeded]; a client error other than 401 or 429 is not retried this
/// run.
class FirstSessionMilestoneService({
  required final SesoriServerApi _api,
  required final TokenRefresher _tokenRefresher,
  required final BridgeIdProvider _bridgeIdProvider,
}) {
  final AbortSignal _abortSignal = AbortSignal();

  /// The account this run recorded, or stopped trying to record.
  String? _recordedUserId;
  bool _recording = false;

  Future<void> recordIfNeeded() async {
    if (_recording) return;
    _recording = true;
    try {
      final accessToken = await _tokenRefresher.getAccessToken();
      final userId = parseJwtUserId(accessToken);
      if (userId == null) {
        Log.w("[activation] access token has no readable userId claim; first session not recorded yet");
        return;
      }
      if (userId == _recordedUserId) return;
      try {
        await _api.recordFirstSession(
          request: RecordFirstSessionRequest(bridgeId: _bridgeIdProvider.bridgeId),
          accessToken: accessToken,
          abortSignal: _abortSignal,
        );
        Log.d("[activation] first session recorded");
      } on SesoriServerApiException catch (error) {
        if (!_isFinal(statusCode: error.statusCode)) rethrow;
        Log.w("[activation] $error; not retrying the first session this run");
      }
      _recordedUserId = userId;
    } catch (error, stackTrace) {
      if (_abortSignal.isAborted) return;
      Log.w("[activation] failed to record the first session; retrying after a later reply", error, stackTrace);
    } finally {
      _recording = false;
    }
  }

  void dispose() => _abortSignal.abort();
}

bool _isFinal({required int statusCode}) =>
    statusCode >= 400 && statusCode < 500 && statusCode != 401 && statusCode != 429;
