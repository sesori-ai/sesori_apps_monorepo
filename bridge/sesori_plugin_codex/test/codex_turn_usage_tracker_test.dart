import "dart:convert";
import "dart:io";

import "package:codex_plugin/src/api/models/codex_token_usage_dto.dart";
import "package:codex_plugin/src/repositories/codex_turn_usage_tracker.dart";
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

CodexTokenUsageDto _spent({required int input, required int output, int cached = 0, int? written = 0}) =>
    CodexTokenUsageDto(
      inputTokens: input,
      cachedInputTokens: cached,
      cacheWriteInputTokens: written,
      outputTokens: output,
    );

void main() {
  late CodexTurnUsageTracker tracker;
  setUp(() => tracker = CodexTurnUsageTracker());

  void start(String turnId) => tracker.observeTurnStarted(threadId: "t", turnId: turnId);
  void report(String turnId, CodexTokenUsageDto total, {CodexTokenUsageDto? last}) => tracker.observeUsage(
    update: CodexTokenUsageUpdatedDto(
      threadId: "t",
      turnId: turnId,
      tokenUsage: CodexThreadTokenUsageDto(
        total: total,
        last: last ?? _spent(input: 1, output: 0),
      ),
    ),
  );
  ({int input, int? read, int? write, int output})? end(String turnId) =>
      _counts(tracker.takeTurn(threadId: "t", turnId: turnId));

  test("captured resume, fork, revert and sub-agent turns", () {
    // Codex 0.178.0: thread-1 is resumed after a restart, forked as thread-2,
    // then reverted; thread-3 is new and starts sub-agent thread-4.
    tracker.recordRestoredThread(threadId: "thread-1");
    tracker.recordRestoredThread(threadId: "thread-2");
    tracker.recordNewThread(threadId: "thread-3");
    final ended = <(String, Object?)>[];
    for (final line in File("test/fixtures/codex_turn_usage/run_2.jsonl").readAsLinesSync()) {
      final {"method": String method, "params": Map<String, dynamic> params} = jsonDecode(line) as Map<String, dynamic>;
      if (method == "thread/tokenUsage/updated") {
        tracker.observeUsage(update: CodexTokenUsageUpdatedDto.fromJson(params));
        continue;
      }
      final threadId = params["threadId"] as String;
      final turnId = (params["turn"] as Map<String, dynamic>)["id"] as String;
      if (method == "turn/started") {
        tracker.observeTurnStarted(threadId: threadId, turnId: turnId);
      } else {
        ended.add((threadId, _counts(tracker.takeTurn(threadId: threadId, turnId: turnId))));
      }
    }
    expect(ended, [
      ("thread-1", (input: 30, read: 15061, write: 0, output: 5)),
      // Its first report includes the forked history.
      ("thread-2", null),
      // The revert restored a lower total.
      ("thread-1", (input: 3, read: 15088, write: 0, output: 5)),
      ("thread-4", (input: 8911, read: 16701, write: 0, output: 96)),
      ("thread-3", (input: 10601, read: 32711, write: 0, output: 112)),
    ]);
  });

  test("the four counts don't overlap", () {
    tracker.recordNewThread(threadId: "t");
    start("a");
    report("a", _spent(input: 100, cached: 40, written: 60, output: 10));
    expect(end("a"), (input: 0, read: 40, write: 60, output: 10));
  });

  test("a version without cache writes leaves them unreported", () {
    tracker.recordNewThread(threadId: "t");
    start("a");
    report("a", _spent(input: 100, cached: 40, written: null, output: 10));
    expect(end("a"), (input: 60, read: 40, write: null, output: 10));
  });

  test("a new thread's first turn counts every call", () {
    tracker.recordNewThread(threadId: "t");
    start("a");
    report("a", _spent(input: 30, output: 3));
    report("a", _spent(input: 80, output: 8));
    expect(end("a"), (input: 80, read: 0, write: 0, output: 8));
  });

  test("a turn counts its growth once, whatever repeats", () {
    tracker.recordNewThread(threadId: "t");
    start("a");
    report("a", _spent(input: 100, output: 0));
    end("a");
    start("b");
    report("b", _spent(input: 130, output: 0));
    report("b", _spent(input: 180, output: 0));
    report("b", _spent(input: 180, output: 0));
    report("b", _spent(input: 90, output: 0));
    expect(end("b"), (input: 80, read: 0, write: 0, output: 0));
    expect(end("b"), isNull);
  });

  test("a failed turn that repeats the last total counts nothing, and the next only its own", () {
    tracker.recordNewThread(threadId: "t");
    start("a");
    report("a", _spent(input: 100, output: 10));
    end("a");
    start("limited");
    report("limited", _spent(input: 100, output: 10), last: _spent(input: 100, output: 10));
    expect(end("limited"), isNull);
    start("b");
    report("b", _spent(input: 300, output: 30));
    expect(end("b"), (input: 200, read: 0, write: 0, output: 20));
  });

  test("turns count again after a context length error restarted the total at zero", () {
    tracker.recordNewThread(threadId: "t");
    start("a");
    report("a", _spent(input: 1000, output: 100));
    expect(end("a"), (input: 1000, read: 0, write: 0, output: 100));
    start("exceeded");
    report("exceeded", _spent(input: 0, output: 0), last: _spent(input: 0, output: 0));
    expect(end("exceeded"), isNull);
    start("b");
    report("b", _spent(input: 300, output: 30));
    expect(end("b"), (input: 300, read: 0, write: 0, output: 30));
  });

  test("a resumed thread's restored total is never counted", () {
    tracker.recordRestoredThread(threadId: "t");
    report("old", _spent(input: 500, output: 50));
    start("a");
    report("a", _spent(input: 600, output: 60));
    expect(end("a"), (input: 100, read: 0, write: 0, output: 10));
  });

  group("a thread with one earlier call, whose total equals its last call", () {
    final oneCall = _spent(input: 500, output: 50);

    test("counts no history when it is resumed", () {
      report("old", oneCall, last: oneCall);
      tracker.recordRestoredThread(threadId: "t");
      start("a");
      // Codex repeats the last total when a turn is interrupted mid-reply.
      report("a", oneCall, last: oneCall);
      expect(end("a"), isNull);
      start("b");
      report("b", _spent(input: 600, output: 60));
      expect(end("b"), (input: 100, read: 0, write: 0, output: 10));
    });

    test("counts no history when it is forked and nothing was replayed", () {
      tracker.recordRestoredThread(threadId: "t");
      start("a");
      report("a", oneCall, last: oneCall);
      expect(end("a"), isNull);
      start("b");
      report("b", _spent(input: 600, output: 60));
      expect(end("b"), (input: 100, read: 0, write: 0, output: 10));
    });
  });

  test("a sub-agent that inherited its parent's history counts none of it", () {
    start("a");
    report("a", _spent(input: 900, output: 90), last: _spent(input: 100, output: 10));
    report("a", _spent(input: 1000, output: 100), last: _spent(input: 100, output: 10));
    expect(end("a"), isNull);
    start("b");
    report("b", _spent(input: 1100, output: 110));
    expect(end("b"), (input: 100, read: 0, write: 0, output: 10));
  });

  test("a turn already running when the bridge started counts nothing, nor does the next pay for it", () {
    report("running", _spent(input: 500, output: 0));
    report("running", _spent(input: 700, output: 0));
    expect(end("running"), isNull);
    start("next");
    report("next", _spent(input: 800, output: 0));
    expect(end("next"), (input: 100, read: 0, write: 0, output: 0));
  });
}
