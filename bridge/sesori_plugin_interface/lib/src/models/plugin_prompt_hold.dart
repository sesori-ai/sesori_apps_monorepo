/// How a plugin that keeps an accepted prompt in its own queue tells the bridge
/// when its harness gets it; see `BridgePlugin.takePromptHold`. Until
/// [handOver] the harness has none of the prompt, so the bridge sends it again
/// after it stops for any reason.
abstract interface class PluginPromptHold() {
  /// Asked right before the harness gets the prompt. False when the bridge
  /// stops, no longer keeps the prompt or could not record it: the plugin then
  /// must not hand the prompt over, and reports it as dropped.
  Future<bool> handOver();

  /// After [handOver], the harness took none of the prompt after all, and the
  /// plugin keeps it.
  Future<void> takeBack();
}
