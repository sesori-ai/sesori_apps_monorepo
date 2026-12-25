/// The tokens one ended turn used, for the anonymous token growth metric.
///
/// The counts never overlap: [inputTokens] excludes cache reads and writes, and
/// [outputTokens] includes reasoning. A cache count the harness doesn't report
/// is null, never 0.
final class const PluginTurnUsage({
  required final int inputTokens,
  required final int? cacheReadTokens,
  required final int? cacheWriteTokens,
  required final int outputTokens,
});
