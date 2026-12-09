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

  /// The offers still to run, in order. Each re-checks [_recordedUserId], so a
  /// later offer for the same account becomes a no-op and one for another
  /// account, or after a failure, is not lost.
  Future<void> _queue = Future.value();

  /// Records the milestone for the account signed in now.
  Future<void> recordIfNeeded() {
    // The account is captured with the offer, before any earlier call finishes.
    final accessToken = _tokenRefresher.getAccessToken().then<String?>(
      (token) => token,
      onError: (Object error, StackTrace stackTrace) {
        Log.w("[activation] could not read the access token; retrying after a later reply", error, stackTrace);
        return null;
      },
    );
    return _queue = _queue.then((_) => _record(accessToken: accessToken));
  }

  Future<void> _record({required Future<String?> accessToken}) async {
    final token = await accessToken;
    if (token == null || _abortSignal.isAborted) return;
    final userId = parseJwtUserId(token);
    if (userId == null) {
      Log.w("[activation] access token has no readable userId claim; first session not recorded yet");
      return;
    }
    if (userId == _recordedUserId) return;
    try {
      await _api.recordFirstSession(
        request: RecordFirstSessionRequest(bridgeId: _bridgeIdProvider.bridgeId),
        accessToken: token,
        abortSignal: _abortSignal,
      );
      Log.d("[activation] first session recorded");
      _recordedUserId = userId;
    } on SesoriServerApiException catch (error) {
      if (_isFinal(statusCode: error.statusCode)) {
        Log.w("[activation] $error; not retrying the first session this run");
        _recordedUserId = userId;
      } else {
        Log.w("[activation] $error; retrying after a later reply");
      }
    } catch (error, stackTrace) {
      if (_abortSignal.isAborted) return;
      Log.w("[activation] failed to record the first session; retrying after a later reply", error, stackTrace);
    }
  }

  /// Aborts the call in flight; offers still queued, and a token lookup that
  /// completes later, see the abort and send nothing.
  void dispose() => _abortSignal.abort();
}

bool _isFinal({required int statusCode}) =>
    statusCode >= 400 && statusCode < 500 && statusCode != 401 && statusCode != 429;
