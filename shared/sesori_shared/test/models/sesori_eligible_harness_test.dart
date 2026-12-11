import "package:sesori_shared/sesori_shared.dart";
import "package:test/test.dart";

void main() {
  group("SesoriEligibleHarness", () {
    test("reads the reason a harness cannot start, and a newer one as unknown", () {
      Map<String, dynamic> json({required Object? reason}) => {
        "pluginId": "codex",
        "name": "Codex",
        "available": false,
        "unavailableReason": ?reason,
      };

      expect(
        SesoriEligibleHarness.fromJson(json(reason: "signInRequired")).unavailableReason,
        SesoriHarnessUnavailableReason.signInRequired,
      );
      expect(
        SesoriEligibleHarness.fromJson(json(reason: "someNewReason")).unavailableReason,
        SesoriHarnessUnavailableReason.unknown,
      );
      // An older bridge sends none.
      expect(SesoriEligibleHarness.fromJson(json(reason: null)).unavailableReason, isNull);
    });

    test("leaves the reason out while the harness is available", () {
      const harness = SesoriEligibleHarness(pluginId: "codex", name: "Codex", available: true, unavailableReason: null);

      expect(harness.toJson(), {"pluginId": "codex", "name": "Codex", "available": true});
    });
  });
}
