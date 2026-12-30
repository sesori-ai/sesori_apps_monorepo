import "package:sesori_plugin_interface/sesori_plugin_interface.dart";
// The zone database is process-wide and the bridge loads the full set, so load
// the same set: the smaller `latest.dart` would replace it and drop zones such
// as `UTC`.
import "package:timezone/data/latest_all.dart" as tz_data;
import "package:timezone/timezone.dart" as tz;

import "../../api/models/claude_rate_limit_info_dto.dart";
import "../../api/models/claude_stream_message.dart";
import "../../models/claude_rate_limit_status.dart";
import "../../models/claude_rate_limit_type.dart";
import "../claude_backend_catalog_repository.dart";
import "claude_content_mapper.dart";

/// Recognizes the tagged quota error observed in Claude Code transcripts, and
/// reads its limit from the last rate-limit frame before its own sentence.
/// Process-wide rate-limit warnings are not evidence of a failed root turn.
final class ClaudeQuotaInterruptionMapper({required final ClaudeContentMapper contentMapper}) {
  this {
    tz_data.initializeTimeZones();
  }

  // Claude Code names the limit (`5-hour`, `session`, `weekly`, `Opus`, ...),
  // joins the reset with `·` or `•`, and formats a reset more than a day away
  // as `Nov 19 at 6pm` or `Dec 16, 6pm`, with the year only when it differs:
  // `Jan 2, 2027 at 6pm`. The zone is left out when it is this computer's.
  // More can follow: ` · out of usage credits`, `. /model to switch models`.
  static final _limit = RegExp(r"^You've hit your (?:([\w-]+) )?limit\b");
  static final _reset = RegExp(
    r"^You've hit your (?:[\w-]+ )?limit [·•] resets "
    r"(?:([A-Z][a-z]{2}) (\d{1,2})(?:, (\d{4}))?(?: at|,) )?(\d{1,2})(?::(\d{2}))?(am|pm)(?: \(([^)]+)\))?(?=$| [·•] |\. )",
  );
  static const _months = ["Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov", "Dec"];

  PluginQuotaInterruption? map({
    required ClaudeAssistantMessage message,
    required ClaudeRateLimitEventMessage? lastRateLimit,
    required DateTime observedAt,
  }) {
    final id = message.messageId;
    if (message.parentToolUseId != null ||
        message.error != ClaudeAssistantError.rateLimit ||
        id == null ||
        id.isEmpty) {
      return null;
    }
    final text = [
      for (final block in contentMapper.map(content: message.message["content"]))
        if (block case ClaudeMappedTextContentBlock(:final text)) text,
    ].join("\n").trim();
    final limit = _limit.firstMatch(text);
    final observed = (message.timestamp ?? observedAt).toUtc();
    // A message can arrive late, so a reset that has passed by either clock is over.
    final now = observedAt.isAfter(observed) ? observedAt : observed;
    final rejected = _rejectedLimit(info: lastRateLimit?.info, now: now);
    if (limit == null && rejected == null) return null;
    final limitName = limit?[1];
    var limitedModel = _limitedModel(limitName: limitName);
    var reset = _parseReset(text: text, observedAt: observed);
    if (rejected != null) {
      final (:info, :resetAt) = rejected;
      final frameModel = info.rateLimitType.limitedModel;
      // A bare "You've hit your limit" doesn't say whose limit it is.
      if (limitName != null && frameModel?.toLowerCase() != limitedModel?.toLowerCase()) {
        Log.w(
          "[claude] the last rate-limit frame is about '${info.rawRateLimitType}', the error about '$limitName'; "
          "the error counts",
        );
      } else {
        if (resetAt != null) reset = PluginQuotaResetKnown(resetAt: resetAt);
        limitedModel = frameModel;
      }
    }
    return PluginQuotaInterruption(
      errorMessageId: id,
      observedAt: observed,
      reset: reset,
      limitedModel: limitedModel,
    );
  }

  /// [info] and its reset when it is a limit in force at [now]. It is sent only
  /// when the reading changes, so it may be about an earlier outage. Whose limit
  /// an unknown or missing kind is can't be said, so it is only logged.
  ({ClaudeRateLimitInfoDto info, DateTime? resetAt})? _rejectedLimit({
    required ClaudeRateLimitInfoDto? info,
    required DateTime now,
  }) {
    if (info == null || info.status != ClaudeRateLimitStatus.rejected) return null;
    final resetAt = resetTimeFromUnixSeconds(seconds: info.resetsAt, now: now);
    if (resetAt != null && !resetAt.isAfter(now)) return null;
    if (info.rateLimitType != ClaudeRateLimitType.unknown) return (info: info, resetAt: resetAt);
    Log.w("[claude] the usage limit '${info.rawRateLimitType}' is not one this bridge knows; not used");
    return null;
  }

  /// [limitName] when it is a model's own limit; every other one counts as the
  /// whole login's.
  String? _limitedModel({required String? limitName}) {
    switch (limitName) {
      case null || "session" || "weekly" || "5-hour" || "usage":
        return null;
      case final name when ClaudeBackendCatalogRepository.modelFamilies.contains(name.toLowerCase()):
        return name;
      case final name:
        Log.w("[claude] the usage limit '$name' is not one this bridge knows; counted as the whole login's");
        return null;
    }
  }

  PluginQuotaReset _parseReset({required String text, required DateTime observedAt}) {
    final match = _reset.firstMatch(text);
    final hourText = match?[4];
    if (match == null || hourText == null) return const PluginQuotaResetUnknown();
    final hour = int.parse(hourText);
    final minute = int.parse(match[5] ?? "0");
    if (hour < 1 || hour > 12 || minute > 59) return const PluginQuotaResetUnknown();
    final zoneName = match[7];
    final tz.Location? location;
    try {
      location = zoneName == null ? null : tz.getLocation(zoneName);
    } on tz.LocationNotFoundException {
      return const PluginQuotaResetUnknown();
    }
    final local = location == null ? observedAt.toLocal() : tz.TZDateTime.from(observedAt, location);
    final hour24 = hour % 12 + (match[6] == "pm" ? 12 : 0);
    final monthText = match[1];
    final dayText = match[2];
    final DateTime wallTime;
    if (monthText == null || dayText == null) {
      // Claude Code leaves the date out only for a reset within a day: the
      // next occurrence of that time, today or tomorrow.
      final today = DateTime.utc(local.year, local.month, local.day, hour24, minute);
      final todayReset = _toUtc(wallTime: today, location: location);
      if (todayReset == null) return const PluginQuotaResetUnknown();
      if (todayReset.isAfter(observedAt)) return PluginQuotaResetKnown(resetAt: todayReset);
      wallTime = today.add(const Duration(days: 1));
    } else {
      final month = _months.indexOf(monthText) + 1;
      final day = int.parse(dayText);
      if (month == 0) return const PluginQuotaResetUnknown();
      final yearText = match[3];
      // Without a year, a date earlier than the observed local date is a Dec->Jan rollover.
      final year = yearText != null
          ? int.parse(yearText)
          : month < local.month || (month == local.month && day < local.day)
          ? local.year + 1
          : local.year;
      wallTime = DateTime.utc(year, month, day, hour24, minute);
      // `DateTime` normalizes overflow such as Feb 30 into another date.
      if (wallTime.month != month || wallTime.day != day) return const PluginQuotaResetUnknown();
    }
    final resetAt = _toUtc(wallTime: wallTime, location: location);
    if (resetAt == null || !resetAt.isAfter(observedAt)) return const PluginQuotaResetUnknown();
    return PluginQuotaResetKnown(resetAt: resetAt);
  }

  /// The UTC instant of [wallTime]'s fields in [location], or this computer's
  /// zone when null. Null for a wall time that a DST change skips, or that a
  /// named zone repeats: do not guess one side of it.
  DateTime? _toUtc({required DateTime wallTime, required tz.Location? location}) {
    if (location == null) {
      final local = DateTime(wallTime.year, wallTime.month, wallTime.day, wallTime.hour, wallTime.minute);
      final sameWallTime = local.day == wallTime.day && local.hour == wallTime.hour && local.minute == wallTime.minute;
      return sameWallTime ? local.toUtc() : null;
    }
    final candidates = <DateTime>{};
    for (final offset in location.zones.map((zone) => zone.offset).toSet()) {
      final candidate = wallTime.subtract(offset);
      final zoned = tz.TZDateTime.from(candidate, location);
      if (zoned.year == wallTime.year &&
          zoned.month == wallTime.month &&
          zoned.day == wallTime.day &&
          zoned.hour == wallTime.hour &&
          zoned.minute == wallTime.minute &&
          zoned.second == 0) {
        candidates.add(candidate);
      }
    }
    return candidates.length == 1 ? candidates.single : null;
  }
}
