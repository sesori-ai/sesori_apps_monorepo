import "dart:async";

import "package:clock/clock.dart";
import "package:sesori_plugin_interface/sesori_plugin_interface.dart";

import "../runtime/plugin_runtime.dart";

/// One-shot summaries through a harness's headless mode, outside the
/// bridge's sessions and events.
class TranscriptSummaryRepository({required final PluginRuntime _runtime, required final Clock _clock}) {
  /// [preferredPluginId] when it can summarise, otherwise a running harness
  /// that can, or null when none can.
  String? summarizerFor({required String preferredPluginId}) {
    if (_runtime.supportsTranscriptSummaries(pluginId: preferredPluginId)) return preferredPluginId;
    for (final pluginId in _runtime.activePluginIds) {
      if (_runtime.supportsTranscriptSummaries(pluginId: pluginId)) return pluginId;
    }
    return null;
  }

  /// The reply of [pluginId] to [prompt], on [accountId] or the computer's
  /// login. A harness that only gets to start the run at [deadline] or later
  /// is never sent [prompt]; one that starts before it gets the time left.
  Future<String> summarize({
    required String pluginId,
    required String prompt,
    required String? accountId,
    required DateTime deadline,
  }) => _runtime.use(
    pluginId: pluginId,
    operation: _TranscriptSummaryOperation.summarize,
    body: (plugin) async {
      final left = deadline.difference(_clock.now());
      if (left <= Duration.zero) throw TimeoutException("The summary harness started too late", left);
      if (plugin case final TranscriptSummaryPluginApi api) {
        return await api.summarizeTranscript(prompt: prompt, accountId: accountId, timeout: left);
      }
      throw StateError("Plugin $pluginId declares summaries but does not implement TranscriptSummaryPluginApi");
    },
  );
}

enum _TranscriptSummaryOperation() {
  summarize,
}
