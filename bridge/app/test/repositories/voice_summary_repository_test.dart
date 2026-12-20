import "package:sesori_bridge/src/api/sesori_server_api.dart";
import "package:sesori_bridge/src/foundation/abortable_request.dart";
import "package:sesori_bridge/src/repositories/voice_summary_repository.dart";
import "package:sesori_shared/sesori_shared.dart";
import "package:test/test.dart";

void main() {
  group("VoiceSummaryRepository", () {
    test("sends a transcript within the cap unchanged", () async {
      final api = _Api();
      final transcript = "x" * VoiceSummaryRepository.maximumTranscriptLength;

      final summary = await VoiceSummaryRepository(api: api).generateSummary(transcript: transcript);

      expect(summary, const GenerateVoiceSummaryResponse(summary: "A chat.", generationMs: 850));
      expect(api.requests.single.transcript, transcript);
    });

    test("keeps the newest part of a longer transcript", () async {
      final api = _Api();

      await VoiceSummaryRepository(
        api: api,
      ).generateSummary(transcript: "old${"x" * (VoiceSummaryRepository.maximumTranscriptLength - 3)}new");

      expect(api.requests.single.transcript, "${"x" * (VoiceSummaryRepository.maximumTranscriptLength - 3)}new");
    });

    test("does not start the kept part inside a surrogate pair", () async {
      final api = _Api();

      await VoiceSummaryRepository(
        api: api,
      ).generateSummary(transcript: "😀${"x" * (VoiceSummaryRepository.maximumTranscriptLength - 1)}");

      expect(api.requests.single.transcript, "x" * (VoiceSummaryRepository.maximumTranscriptLength - 1));
    });

    test("aborts every request after shutdown begins", () async {
      final api = _Api();
      final repository = VoiceSummaryRepository(api: api)..beginShutdown();

      await repository.generateSummary(transcript: "# Chat");

      expect(api.abortSignals.single.isAborted, isTrue);
    });
  });
}

final class _Api() implements SesoriServerApi {
  final List<GenerateVoiceSummaryRequest> requests = [];
  final List<AbortSignal> abortSignals = [];

  @override
  Future<GenerateVoiceSummaryResponse> generateVoiceSummary({
    required GenerateVoiceSummaryRequest request,
    required AbortSignal abortSignal,
  }) async {
    requests.add(request);
    abortSignals.add(abortSignal);
    return const GenerateVoiceSummaryResponse(summary: "A chat.", generationMs: 850);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
