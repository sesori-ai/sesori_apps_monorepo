/// Which plan rate limit a `rate_limit_event` frame measures.
enum ClaudeRateLimitType() {
  fiveHour,

  /// The weekly window across all models.
  sevenDay,

  /// The weekly window of the Opus models alone.
  sevenDayOpus,

  /// The weekly window of the Sonnet models alone.
  sevenDaySonnet,
  sevenDayOverageIncluded,
  overage,

  /// A kind this build does not know.
  unknown;

  /// Whether only one model family is used up, not the whole login.
  bool get isOneModel => switch (this) {
    sevenDayOpus || sevenDaySonnet => true,
    fiveHour || sevenDay || sevenDayOverageIncluded || overage || unknown => false,
  };

  /// Null when the frame names no limit.
  static ClaudeRateLimitType? parse({required Object? raw}) => switch (raw) {
    null => null,
    "five_hour" => fiveHour,
    "seven_day" => sevenDay,
    "seven_day_opus" => sevenDayOpus,
    "seven_day_sonnet" => sevenDaySonnet,
    "seven_day_overage_included" => sevenDayOverageIncluded,
    "overage" => overage,
    _ => unknown,
  };
}
