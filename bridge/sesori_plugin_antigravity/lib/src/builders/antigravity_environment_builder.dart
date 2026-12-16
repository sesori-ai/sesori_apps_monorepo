/// Builds the false-inheritance environment used by Antigravity processes.
///
/// Ambient Google, Gemini, Antigravity, browser and Python configuration is
/// removed before explicit process-specific values are added. This keeps
/// validation, live and sign-in processes on the same credential-isolation
/// policy; the isolated profile itself is passed as `--gemini-dir`.
class const AntigravityEnvironmentBuilder() {
  static const _removedPrefixes = ["GOOGLE_", "GEMINI_", "GCLOUD_", "CLOUDSDK_", "AGY_", "ANTIGRAVITY_", "PYTHON"];
  static const _removedKeys = {"BROWSER", "ELECTRON_RUN_AS_NODE", "GCP_PROJECT", "GCP_LOCATION"};

  Map<String, String> build({
    required Map<String, String> hostEnvironment,
    required Map<String, String> additions,
  }) => Map<String, String>.unmodifiable({
    for (final entry in hostEnvironment.entries)
      if (!_removedKeys.contains(entry.key.toUpperCase()) && !_removedPrefixes.any(entry.key.toUpperCase().startsWith))
        entry.key: entry.value,
    ...additions,
    // Keeps the token in the isolated profile instead of the OS keychain.
    "AGY_CLI_FORCE_FILE_TOKEN_STORAGE": "1",
    // Sesori pins and installs the release; the CLI must not replace itself.
    "AGY_CLI_DISABLE_AUTO_UPDATE": "1",
  });
}
