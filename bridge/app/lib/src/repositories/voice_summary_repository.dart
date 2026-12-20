import "package:sesori_shared/sesori_shared.dart" show GenerateVoiceSummaryRequest;

import "../api/sesori_server_api.dart";
import "../foundation/abortable_request.dart";

typedef GeneratedVoiceSummary = ({String summary, int generationMs});

/// Has the auth server write a short summary of a conversation for a voice
/// session. [beginShutdown] aborts a request in flight and every later one.
class VoiceSummaryRepository({required final SesoriServerApi _api}) {
  /// The auth server keeps at most this many characters of a transcript, so
  /// a longer one is clipped here to its newest part before it is sent.
  static const int maximumTranscriptLength = 60000;

  final AbortSignal _abortSignal = AbortSignal();

  void beginShutdown() => _abortSignal.abort();

  /// Throws what [SesoriServerApi.generateVoiceSummary] throws, including
  /// `http.RequestAbortedException` after [beginShutdown].
  Future<GeneratedVoiceSummary> generateSummary({required String transcript}) async {
    final response = await _api.generateVoiceSummary(
      request: GenerateVoiceSummaryRequest(transcript: _newestPart(transcript: transcript)),
      abortSignal: _abortSignal,
    );
    return (summary: response.summary, generationMs: response.generationMs);
  }

  static String _newestPart({required String transcript}) {
    if (transcript.length <= maximumTranscriptLength) return transcript;
    var start = transcript.length - maximumTranscriptLength;
    // Don't start on the second half of a surrogate pair.
    if (_isLowSurrogate(codeUnit: transcript.codeUnitAt(start))) start++;
    return transcript.substring(start);
  }

  static bool _isLowSurrogate({required int codeUnit}) => codeUnit >= 0xDC00 && codeUnit <= 0xDFFF;
}
