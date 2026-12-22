import "package:opencode_plugin/src/v2/models/v2_event.g.dart";
import "package:opencode_plugin/src/v2/repositories/opencode_v2_turn_usage_tracker.dart";
import "package:sesori_plugin_interface/sesori_plugin_interface.dart";
import "package:test/test.dart";

({int input, int? read, int? write, int output})? _counts(PluginTurnUsage? usage) => usage == null
    ? null
    : (
        input: usage.inputTokens,
        read: usage.cacheReadTokens,
        write: usage.cacheWriteTokens,
        output: usage.outputTokens,
      );

void main() {
  late OpenCodeV2TurnUsageTracker tracker;
  setUp(() => tracker = OpenCodeV2TurnUsageTracker());

  void observe(String type, String step, {Map<String, Object?>? tokens}) => tracker.observe(
    event: V2EventEnvelope.fromJson({
      "id": "evt",
      "created": 1,
      "type": "session.step.$type",
      "data": {
        "sessionID": "s",
        "assistantMessageID": step,
        "agent": "build",
        "model": {"id": "m", "providerID": "p"},
        "started": 1,
        "cost": 0,
        "error": {"type": "synthetic", "message": "synthetic failure"},
        "tokens": ?tokens,
      },
    }).data,
  );
  Map<String, Object?> tokens({required int input, int output = 0, int reasoning = 0, int read = 0, int write = 0}) => {
    "input": input,
    "output": output,
    "reasoning": reasoning,
    "cache": {"read": read, "write": write},
  };
  ({int input, int? read, int? write, int output})? end() => _counts(tracker.takeTurn(sessionId: "s"));

  test("reasoning is part of the output, and nothing overlaps", () {
    observe("started", "a");
    observe("ended", "a", tokens: tokens(input: 10, read: 40, write: 60, output: 7, reasoning: 3));
    expect(end(), (input: 10, read: 40, write: 60, output: 10));
    expect(end(), isNull);
  });

  test("a failed step and its successful retry both count, once each", () {
    observe("started", "a");
    observe("failed", "a", tokens: tokens(input: 100, output: 1));
    observe("failed", "a", tokens: tokens(input: 100, output: 1));
    observe("started", "b");
    observe("ended", "b", tokens: tokens(input: 200, output: 2));
    observe("ended", "b", tokens: tokens(input: 200, output: 2));
    expect(end(), (input: 300, read: 0, write: 0, output: 3));
  });

  test("a step started again before it settled counts once", () {
    observe("started", "a");
    observe("started", "a");
    observe("ended", "a", tokens: tokens(input: 100));
    observe("ended", "a", tokens: tokens(input: 100));
    expect(end(), (input: 100, read: 0, write: 0, output: 0));
  });

  test("a step that started before the bridge counts nothing", () {
    observe("ended", "a", tokens: tokens(input: 100));
    expect(end(), isNull);
  });
}
