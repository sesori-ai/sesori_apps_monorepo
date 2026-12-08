import "package:sesori_shared/sesori_shared.dart";
import "package:test/test.dart";

void main() {
  test("round-trips a refusal with its reason", () {
    const refused = StopBackgroundCommandResponse.refused(reason: "Claude Code refused to stop this command.");
    expect(StopBackgroundCommandResponse.fromJson(refused.toJson()), refused);
  });

  test("reads a kind a newer bridge adds as unknown", () {
    expect(
      StopBackgroundCommandResponse.fromJson(const {"kind": "queued"}),
      const StopBackgroundCommandResponse.unknown(),
    );
  });
}
