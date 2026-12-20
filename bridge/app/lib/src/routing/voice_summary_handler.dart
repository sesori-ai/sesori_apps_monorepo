import "package:sesori_plugin_interface/sesori_plugin_interface.dart" show Log;
import "package:sesori_shared/sesori_shared.dart";

import "../services/voice_summary_service.dart";
import "request_handler.dart";

/// Handles `POST /voice/summary` — a summary of a session's conversation for
/// the phone's voice session. Any failure is answered as unavailable, and the
/// voice session goes on with the recent messages it already has.
class VoiceSummaryHandler({required final VoiceSummaryService _voiceSummaryService})
    extends BodyRequestHandler<VoiceSummaryRequest, VoiceSummaryResponse> {
  this : super(method: HttpMethod.post, path: "/voice/summary", fromJson: VoiceSummaryRequest.fromJson);

  @override
  Future<VoiceSummaryResponse> handle({required RelayRequest request, required VoiceSummaryRequest body}) async {
    final sessionId = body.sessionId;
    requireNonEmpty(request: request, value: sessionId, label: "session id");

    final VoiceSummary? summary;
    try {
      summary = await _voiceSummaryService.summarize(sessionId: sessionId);
    } on Object catch (error, stackTrace) {
      Log.w("Could not summarize session $sessionId for voice", error, stackTrace);
      return const VoiceSummaryResponse.unavailable();
    }
    if (summary == null) {
      Log.i("No voice summary for session $sessionId: it has no messages");
      return const VoiceSummaryResponse.unavailable();
    }
    Log.i(
      "Voice summary for session $sessionId: ${summary.summary.length} characters, generated in "
      "${summary.generationMs} ms${summary.fromCache ? " (cached)" : ""}",
    );
    return VoiceSummaryResponse.ready(summary: summary.summary, generationMs: summary.generationMs);
  }
}
