import "dart:convert";

import "package:crypto/crypto.dart" show sha256;

import "../api/first_session_milestone_storage.dart";
import "../api/models/record_first_session_request.dart";
import "../api/sesori_server_api.dart";
import "../foundation/abortable_request.dart";
import "../foundation/auth_backend_url.dart";

/// The account's first-session activation milestone: recording it with the
/// auth server, and which accounts this bridge recorded it for, one marker per
/// auth backend and user, so a switched account records its own.
class FirstSessionMilestoneRepository({
  required final FirstSessionMilestoneStorage _storage,
  required final SesoriServerApi _api,
}) {
  Future<bool> isRecorded({required String authBackendUrl, required String userId}) => _storage.markerExists(
    key: _markerKey(authBackendUrl: authBackendUrl, userId: userId),
  );

  Future<void> markRecorded({required String authBackendUrl, required String userId}) => _storage.writeMarker(
    key: _markerKey(authBackendUrl: authBackendUrl, userId: userId),
  );

  /// Records the milestone with the auth server, attributed to [bridgeId]
  /// when the bridge has registered.
  Future<void> recordOnServer({required String? bridgeId, required AbortSignal abortSignal}) => _api.recordFirstSession(
    request: RecordFirstSessionRequest(bridgeId: bridgeId),
    abortSignal: abortSignal,
  );

  String _markerKey({required String authBackendUrl, required String userId}) {
    final normalizedAuthBackend = normalizeAuthBackendUrl(url: authBackendUrl);
    return sha256.convert(utf8.encode(jsonEncode([normalizedAuthBackend, userId]))).toString();
  }
}
