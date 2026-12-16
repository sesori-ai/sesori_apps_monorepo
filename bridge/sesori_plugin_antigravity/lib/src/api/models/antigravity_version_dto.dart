/// Parsed response from the Antigravity CLI's inert `--version` command.
final class const AntigravityVersionDto({
  required final int exitCode,

  /// The semantic version printed on the first line, such as `1.5.29`.
  required final String? version,
});
