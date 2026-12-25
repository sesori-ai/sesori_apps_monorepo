class const BridgeConfig({
  required final String relayURL,
  required final String authBackendURL,

  /// How long a disconnected phone's SSE replay cursor stays valid.
  required final Duration sseReplayWindow,

  /// Whether permission requests are approved at the bridge instead of being
  /// forwarded to clients.
  required final bool yolo,

  /// Whether this install updates itself, so that it follows the release
  /// track in the bridge settings.
  required final bool updatesItself,

  /// Whether this is an install Sesori ships: the managed one, or the one
  /// inside the desktop app.
  required final bool isOfficialInstall,
});
