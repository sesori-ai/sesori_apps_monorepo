import "package:injectable/injectable.dart";
import "package:sesori_auth/sesori_auth.dart";
import "package:sesori_shared/sesori_shared.dart";

import "../capabilities/server_connection/request_computer.dart";
import "client/relay_http_client.dart";

/// How long the bridge may take to write a voice summary (plan Flow 1).
const Duration _summaryTimeout = Duration(seconds: 20);

/// The bridge's `POST /voice/summary`. Bridges that predate it answer 404.
@lazySingleton
class VoiceSummaryApi({required final RelayHttpApiClient _client}) {
  Future<ApiResponse<VoiceSummaryResponse>> summarize({required OnlyComputer computer, required String sessionId}) =>
      _client.postWithTimeout(
        "/voice/summary",
        body: VoiceSummaryRequest(sessionId: sessionId).toJson(),
        timeout: _summaryTimeout,
        fromJson: VoiceSummaryResponse.fromJson,
        computer: computer,
      );
}
