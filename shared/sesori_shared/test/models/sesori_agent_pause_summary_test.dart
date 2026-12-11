import "package:sesori_shared/sesori_shared.dart";
import "package:test/test.dart";

void main() {
  test("a pause from an older bridge was the agent's own, and an unknown pauser stays unknown", () {
    expect(
      SesoriAgentPauseSummary.fromJson({"pausedAt": 1, "reason": "Blocked"}).pausedBy,
      SesoriAgentPausedBy.self,
    );
    expect(
      SesoriAgentPauseSummary.fromJson({"pausedAt": 1, "reason": "Blocked", "pausedBy": "robot"}).pausedBy,
      SesoriAgentPausedBy.unknown,
    );
    const pause = SesoriAgentPauseSummary(pausedAt: 1, reason: "Paused", pausedBy: SesoriAgentPausedBy.user);
    expect(SesoriAgentPauseSummary.fromJson(pause.toJson()), pause);
  });
}
