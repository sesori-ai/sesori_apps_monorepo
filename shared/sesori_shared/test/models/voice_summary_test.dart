import "package:sesori_shared/sesori_shared.dart";
import "package:test/test.dart";

void main() {
  test("VoiceSummaryRequest round-trips the session id", () {
    const request = VoiceSummaryRequest(sessionId: "ses_1");

    expect(request.toJson(), equals({"sessionId": "ses_1"}));
    expect(VoiceSummaryRequest.fromJson(request.toJson()), equals(request));
  });

  test("VoiceSummaryResponse round-trips both variants by type", () {
    const ready = VoiceSummaryResponse.ready(summary: "They fixed the login bug.", generationMs: 1200);
    const unavailable = VoiceSummaryResponse.unavailable();

    expect(
      ready.toJson(),
      equals({"type": "ready", "summary": "They fixed the login bug.", "generationMs": 1200}),
    );
    expect(unavailable.toJson(), equals({"type": "unavailable"}));
    expect(VoiceSummaryResponse.fromJson(ready.toJson()), equals(ready));
    expect(VoiceSummaryResponse.fromJson(unavailable.toJson()), isA<VoiceSummaryUnavailable>());
  });

  test("GenerateVoiceSummaryRequest and Response match the auth server's wire shape", () {
    const request = GenerateVoiceSummaryRequest(transcript: "# Chat");
    final response = GenerateVoiceSummaryResponse.fromJson({"summary": "A chat.", "generationMs": 850});

    expect(request.toJson(), equals({"transcript": "# Chat"}));
    expect(response, equals(const GenerateVoiceSummaryResponse(summary: "A chat.", generationMs: 850)));
  });
}
