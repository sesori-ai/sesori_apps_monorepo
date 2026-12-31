import "package:injectable/injectable.dart";
import "package:sesori_auth/sesori_auth.dart";
import "package:sesori_shared/sesori_shared.dart";

import "../api/voice_summary_api.dart";
import "../capabilities/server_connection/request_computer.dart";
import "../logging/logging.dart";

/// The bridge's summary of a chat, for a voice session to read.
@lazySingleton
class VoiceSummaryRepository({required final VoiceSummaryApi _api}) {
  /// The summary of [sessionId]'s chat. Any failure, including an older
  /// bridge without the route, counts as [VoiceSummaryUnavailable]: voice then
  /// works on the primer alone.
  Future<VoiceSummaryResponse> summarize({required OnlyComputer computer, required String sessionId}) async {
    try {
      switch (await _api.summarize(computer: computer, sessionId: sessionId)) {
        case SuccessResponse(:final data):
          return data;
        case ErrorResponse(error: NonSuccessCodeError(:final errorCode)):
          logw("Voice summary failed with HTTP $errorCode");
          return const VoiceSummaryResponse.unavailable();
        case ErrorResponse(:final error):
          logw("Voice summary failed", error);
          return const VoiceSummaryResponse.unavailable();
      }
    } on Object catch (error, stackTrace) {
      logw("Voice summary failed", error, stackTrace);
      return const VoiceSummaryResponse.unavailable();
    }
  }
}
