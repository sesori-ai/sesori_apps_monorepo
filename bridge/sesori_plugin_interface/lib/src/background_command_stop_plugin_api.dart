/// Optional support for stopping one background command without touching the
/// session's turn or its other background work. A plugin that implements it
/// marks the commands it can stop `PluginBackgroundCommand.stoppable`.
abstract interface class BackgroundCommandStopPluginApi() {
  /// Stops the background command [commandId] of [sessionId]. Completes once
  /// the harness stopped it, or when it had already ended. Throws
  /// `PluginRefusalException` with a sentence for the user when the harness
  /// refuses the stop or does not answer it.
  Future<void> stopBackgroundCommand({required String sessionId, required String commandId});
}
