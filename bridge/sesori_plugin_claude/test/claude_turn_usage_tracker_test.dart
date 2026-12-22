import "dart:convert";
import "dart:io";

import "package:claude_plugin/src/api/models/claude_stream_message.dart";
import "package:claude_plugin/src/repositories/trackers/claude_turn_usage_tracker.dart";
import "package:sesori_plugin_interface/plugin_interface_testing.dart";
import "package:sesori_plugin_interface/sesori_plugin_interface.dart";
import "package:test/test.dart";

/// Results captured from Claude Code 2.1.354. The CLI's own
/// `model_usage_since_last_result` is the expected count; the bridge doesn't
/// read it, because older versions may not send it.
List<Map<String, dynamic>> _capture(String name) => [
  for (final line in File("test/fixtures/turn_usage/$name.jsonl").readAsLinesSync())
    jsonDecode(line) as Map<String, dynamic>,
];

ClaudeResultMessage _parse(Map<String, dynamic> json) =>
    ClaudeResultMessage.fromJson(json, sessionId: "session", uuid: null);

({int input, int? read, int? write, int output})? _counts(PluginTurnUsage? usage) => usage == null
    ? null
    : (
        input: usage.inputTokens,
        read: usage.cacheReadTokens,
        write: usage.cacheWriteTokens,
        output: usage.outputTokens,
      );

({int input, int? read, int? write, int output})? _sinceLastResult(Map<String, dynamic> json) {
  final models = json["model_usage_since_last_result"] as Map<String, dynamic>;
  if (models.isEmpty) return null;
  final model = models.values.single as Map<String, dynamic>;
  return (
    input: model["inputTokens"] as int,
    read: model["cacheReadInputTokens"] as int,
    write: model["cacheCreationInputTokens"] as int,
    output: model["outputTokens"] as int,
  );
}

Map<String, int> _model({required int input, required int output, int read = 0, int write = 0}) => {
  "inputTokens": input,
  "cacheReadInputTokens": read,
  "cacheCreationInputTokens": write,
  "outputTokens": output,
};

ClaudeResultMessage _result({
  required Map<String, Object?>? modelUsage,
  ({int input, int output}) usage = (input: 0, output: 0),
  String subtype = "success",
}) => _parse({
  "type": "result",
  "subtype": subtype,
  "usage": {
    "input_tokens": usage.input,
    "cache_read_input_tokens": 0,
    "cache_creation_input_tokens": 0,
    "output_tokens": usage.output,
  },
  "modelUsage": ?modelUsage,
});

void main() {
  group("captured turns match the CLI's own count", () {
    for (final (name, resumed) in const [
      ("new_session", false),
      ("sub_agent_and_compact", false),
      ("resumed", true),
      ("resumed_failed", true),
      ("resumed_interrupted", true),
    ]) {
      test(name, () {
        final tracker = ClaudeTurnUsageTracker(resumed: resumed);
        for (final json in _capture(name)) {
          expect(_counts(tracker.settle(result: _parse(json))), _sinceLastResult(json), reason: "${json["uuid"]}");
        }
      });
    }

    test("a failed and an interrupted turn count the calls that finished", () {
      final tracker = ClaudeTurnUsageTracker(resumed: false);
      final byReason = <String?, List<Object?>>{};
      for (final json in _capture("new_session")) {
        final usage = _counts(tracker.settle(result: _parse(json)));
        byReason.putIfAbsent(json["terminal_reason"] as String?, () => []).add(usage);
      }
      expect(byReason["aborted_tools"], [(input: 2058, read: 12076, write: 0, output: 58)]);
      // The first call failed outright, the other turns failed after one call.
      expect(byReason["api_error"], [
        null,
        (input: 2103, read: 12347, write: 0, output: 173),
        (input: 2084, read: 12447, write: 0, output: 55),
      ]);
    });
  });

  test("the four counts don't overlap", () {
    final usage = ClaudeTurnUsageTracker(resumed: false).settle(
      result: _result(modelUsage: {"a": _model(input: 10, read: 40, write: 60, output: 10)}),
    );
    expect(_counts(usage), (input: 10, read: 40, write: 60, output: 10));
  });

  test("a new session counts its first turn in full, sub-agents and every model included", () {
    final tracker = ClaudeTurnUsageTracker(resumed: false);
    final first = tracker.settle(
      result: _result(
        modelUsage: {"a": _model(input: 400, output: 40), "b": _model(input: 200, output: 20)},
        usage: (input: 400, output: 40),
      ),
    );
    expect(_counts(first), (input: 600, read: 0, write: 0, output: 60));
  });

  test("a later turn counts only the growth, and a repeated result nothing", () {
    final tracker = ClaudeTurnUsageTracker(resumed: false);
    tracker.settle(result: _result(modelUsage: {"a": _model(input: 100, output: 1)}));
    final second = _result(modelUsage: {"a": _model(input: 180, output: 1)}, subtype: "error_during_execution");
    expect(_counts(tracker.settle(result: second)), (input: 80, read: 0, write: 0, output: 0));
    expect(tracker.settle(result: second), isNull);
  });

  test("a resumed session never counts its restored history", () {
    final tracker = ClaudeTurnUsageTracker(resumed: true);
    final first = tracker.settle(
      result: _result(modelUsage: {"a": _model(input: 3600, output: 360)}, usage: (input: 800, output: 80)),
    );
    expect(_counts(first), (input: 800, read: 0, write: 0, output: 80));
    final second = tracker.settle(
      result: _result(modelUsage: {"a": _model(input: 3700, output: 370)}, usage: (input: 1, output: 1)),
    );
    expect(_counts(second), (input: 100, read: 0, write: 0, output: 10));
  });

  test("a total that restarted counts in full", () {
    final tracker = ClaudeTurnUsageTracker(resumed: false);
    tracker.settle(result: _result(modelUsage: {"a": _model(input: 600, output: 60)}));
    final cleared = tracker.settle(result: _result(modelUsage: {"a": _model(input: 50, output: 5)}));
    expect(_counts(cleared), (input: 50, read: 0, write: 0, output: 5));
  });

  test("a result without usage counts nothing and keeps the baseline", () {
    final tracker = ClaudeTurnUsageTracker(resumed: false);
    tracker.settle(result: _result(modelUsage: {"a": _model(input: 100, output: 10)}));
    expect(tracker.settle(result: _result(modelUsage: null)), isNull);
    expect(tracker.settle(result: _result(modelUsage: {"a": <String, Object?>{}})), isNull);
    final next = tracker.settle(result: _result(modelUsage: {"a": _model(input: 130, output: 13)}));
    expect(_counts(next), (input: 30, read: 0, write: 0, output: 3));
  });

  group("usage it can't read is logged once, without its values", () {
    final renamed = {..._model(input: 4711, output: 4711)}..remove("outputTokens");
    for (final (name, resumed, json, part) in [
      ("no modelUsage", false, <String, Object?>{}, "modelUsage"),
      (
        "modelUsage as a list",
        false,
        {
          "modelUsage": [renamed],
        },
        "modelUsage",
      ),
      (
        "a model without a count",
        false,
        {
          "modelUsage": {"a": renamed},
        },
        "a model's counts in modelUsage",
      ),
      (
        "a model that is no object",
        false,
        {
          "modelUsage": {"a": 4711},
        },
        "a model's counts in modelUsage",
      ),
      (
        "a resumed session's usage",
        true,
        {
          "modelUsage": {"a": _model(input: 4711, output: 4711)},
          "usage": {"input_tokens": 4711},
        },
        "usage",
      ),
    ]) {
      test(name, () {
        final result = _parse({"type": "result", "subtype": "success", ...json});
        final tracker = ClaudeTurnUsageTracker(resumed: resumed);
        final log = _captureWarnings(() {
          expect(tracker.settle(result: result), isNull);
          expect(tracker.settle(result: result), isNull);
        });
        expect("not counted".allMatches(log), hasLength(1));
        expect(log, contains(": $part is missing or unreadable"));
        expect(log, isNot(contains("4711")));
      });
    }

    test("the empty modelUsage after /clear is normal", () {
      final log = _captureWarnings(() {
        expect(ClaudeTurnUsageTracker(resumed: false).settle(result: _result(modelUsage: const {})), isNull);
      });
      expect(log, isEmpty);
    });
  });
}

String _captureWarnings(void Function() action) {
  final previousLevel = Log.level;
  final stderr = BufferingStdout();
  try {
    Log.level = LogLevel.warning;
    IOOverrides.runZoned(action, stderr: () => stderr);
  } finally {
    Log.level = previousLevel;
  }
  return stderr.text;
}
