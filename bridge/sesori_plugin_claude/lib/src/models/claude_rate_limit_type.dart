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

  /// No kind, or one this build does not know.
  unknown;

  /// The model family this is the own limit of; null for the whole login's and
  /// for [unknown].
  String? get limitedModel => switch (this) {
    sevenDayOpus => "Opus",
    sevenDaySonnet => "Sonnet",
    fiveHour || sevenDay || sevenDayOverageIncluded || overage || unknown => null,
  };

  static ClaudeRateLimitType parse({required Object? raw}) => switch (raw) {
    "five_hour" => fiveHour,
    "seven_day" => sevenDay,
    "seven_day_opus" => sevenDayOpus,
    "seven_day_sonnet" => sevenDaySonnet,
    "seven_day_overage_included" => sevenDayOverageIncluded,
    "overage" => overage,
    _ => unknown,
  };
}
