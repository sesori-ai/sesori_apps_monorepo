import "dart:async";

import "package:clock/clock.dart";
import "package:sesori_bridge/src/repositories/transcript_summary_repository.dart";
import "package:sesori_plugin_interface/sesori_plugin_interface.dart";
import "package:test/test.dart";

import "../../helpers/fakes/fake_bridge_plugin.dart";
import "../../helpers/plugin_runtime_test_support.dart";

void main() {
  var now = DateTime.utc(2026, 12, 18, 9);
  final clock = Clock(() => now);

  test("prefers the new session's harness, then any running one that can summarise, else none", () async {
    final runtime = createTestPluginRuntime(
      plugins: [
        _SummaryPlugin(pluginId: "claude"),
        _SummaryPlugin(pluginId: "codex"),
      ],
    );
    addTearDown(runtime.dispose);
    final summaries = TranscriptSummaryRepository(runtime: runtime, clock: clock);

    expect(summaries.summarizerFor(preferredPluginId: "grok"), isNull);
    runtime.transcriptSummaryPluginIds.add("codex");
    expect(summaries.summarizerFor(preferredPluginId: "grok"), "codex");
    runtime.transcriptSummaryPluginIds.add("claude");
    expect(summaries.summarizerFor(preferredPluginId: "claude"), "claude");
  });

  test("gives the harness the time left before the deadline", () async {
    final plugin = _SummaryPlugin(pluginId: "claude");
    final runtime = createTestPluginRuntime(plugins: [plugin])..transcriptSummaryPluginIds.add("claude");
    addTearDown(runtime.dispose);

    final reply = await TranscriptSummaryRepository(runtime: runtime, clock: clock).summarize(
      pluginId: "claude",
      prompt: "Summarise this.",
      accountId: "work",
      deadline: now.add(const Duration(minutes: 3)),
    );

    expect(reply, "Summary.");
    expect(plugin.calls, [(prompt: "Summarise this.", accountId: "work", timeout: const Duration(minutes: 3))]);
  });

  test("a harness that only starts after the deadline is never sent the transcript", () async {
    final plugin = _SummaryPlugin(pluginId: "claude");
    final started = Completer<void>();
    final runtime = createTestPluginRuntime(plugins: [plugin])
      ..transcriptSummaryPluginIds.add("claude")
      ..useGate = started.future;
    addTearDown(runtime.dispose);

    final summary = TranscriptSummaryRepository(runtime: runtime, clock: clock).summarize(
      pluginId: "claude",
      prompt: "Summarise this.",
      accountId: null,
      deadline: now.add(const Duration(minutes: 3)),
    );
    now = now.add(const Duration(minutes: 4));
    started.complete();

    await expectLater(summary, throwsA(isA<TimeoutException>()));
    expect(plugin.calls, isEmpty);
  });
}

class _SummaryPlugin({required final String pluginId}) extends FakeBridgePlugin implements TranscriptSummaryPluginApi {
  final List<({String prompt, String? accountId, Duration timeout})> calls = [];

  @override
  String get id => pluginId;

  @override
  Future<String> summarizeTranscript({
    required String prompt,
    required String? accountId,
    required Duration timeout,
  }) async {
    calls.add((prompt: prompt, accountId: accountId, timeout: timeout));
    return "Summary.";
  }
}
