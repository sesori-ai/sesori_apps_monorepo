import "package:sesori_shared/sesori_shared.dart";
import "package:test/test.dart";

void main() {
  test("plugin metadata from bridges before weekly allowances reports none", () {
    final metadata = PluginMetadata.fromJson(const {
      "id": "claude",
      "displayName": "Claude Code",
      "isDefault": true,
      "state": "ready",
    });

    expect(metadata.reportsWeeklyAllowance, isFalse);
  });

  test("the weekly allowance event and list round-trip, with a null account for the computer login", () {
    const allowance = WeeklyAllowance(pluginId: "codex", accountId: null, usedPercent: 22, resetsAt: 1766048400000);
    const event = SesoriSseEvent.weeklyAllowanceChanged(allowance: allowance);

    expect(SesoriSseEvent.fromJson(event.toJson()), event);
    expect(event.toJson(), {
      "type": "weeklyAllowance.changed",
      "allowance": {"pluginId": "codex", "usedPercent": 22, "resetsAt": 1766048400000},
    });
    expect(
      WeeklyAllowanceListResponse.fromJson(const WeeklyAllowanceListResponse(allowances: [allowance]).toJson()),
      const WeeklyAllowanceListResponse(allowances: [allowance]),
    );
  });
}
