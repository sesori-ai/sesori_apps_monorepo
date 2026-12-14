/// Which plan rate limit a `rate_limit_event` frame measures.
enum ClaudeRateLimitType() {
  /// The weekly window across all models (`seven_day`).
  sevenDay,

  /// The five-hour window, a model-specific weekly window, overage, or a kind
  /// this build does not know.
  other;

  static ClaudeRateLimitType parse(Object? raw) => switch (raw) {
    "seven_day" => sevenDay,
    _ => other,
  };
}
