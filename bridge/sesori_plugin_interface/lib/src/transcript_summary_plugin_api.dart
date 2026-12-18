/// Optional support for one-shot summaries. A plugin that implements it also
/// returns true from `BridgePluginDescriptor.supportsTranscriptSummaries`.
abstract interface class TranscriptSummaryPluginApi() {
  /// Runs [prompt] once through the harness's headless mode and returns the
  /// text of its reply. The run uses no tools and keeps no session where the
  /// CLI allows it, and nothing of it reaches the bridge's sessions or
  /// events. It runs on the harness's default model.
  ///
  /// Throws when the run fails, even after some text, when its reply is
  /// empty, or when it has not finished within [timeout], in which case its
  /// process is ended.
  Future<String> summarizeTranscript({
    required String prompt,

    /// The harness account to run on, or null for the computer's own login.
    /// Only a plugin declaring `PluginControlCapability.accounts` is ever
    /// sent a non-null id; others ignore it.
    required String? accountId,
    required Duration timeout,
  });
}
