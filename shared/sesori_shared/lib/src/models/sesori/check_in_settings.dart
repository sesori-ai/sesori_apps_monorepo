import "package:freezed_annotation/freezed_annotation.dart";

import "../../converters/strict_int_json_converter.dart";

part "check_in_settings.freezed.dart";
part "check_in_settings.g.dart";

/// How often Sesori checks in by itself, and the limits on every proactive
/// turn: Sesori's check-ins and its agents' wake-ups. One setting for the
/// whole computer, shared by every profile.
@Freezed(fromJson: true, toJson: true)
sealed class const CheckInSettings._() with _$CheckInSettings {
  static const int minimumCadenceMinutes = 15;
  static const int maximumCadenceMinutes = 24 * 60;
  static const int maximumDailyCheckInCap = 1000;

  /// Every two hours, quiet from 20:00 to 08:00, at most 24 a day.
  static const CheckInSettings defaults = CheckInSettings(
    cadenceMinutes: 120,
    quietHours: CheckInQuietHours(startMinute: 20 * 60, endMinute: 8 * 60),
    dailyCheckInCap: 24,
    autoContinueAfterQuota: true,
  );

  const factory({
    /// How long Sesori waits between check-ins, and the shortest time between
    /// two wake-ups of one agent.
    @strictIntJsonConverter required int cadenceMinutes,

    /// When no check-in or agent wake-up runs, in the bridge computer's
    /// local time; null when they may run at any hour.
    required CheckInQuietHours? quietHours,

    /// How many check-ins and agent wake-ups may run in one local day, across
    /// every profile on the computer. Zero turns them all off.
    @strictIntJsonConverter required int dailyCheckInCap,

    /// Whether Sesori and its agents send "Continue." by themselves once a
    /// model's usage limit resets. Other sessions keep their own switch.
    // COMPATIBILITY 2026-12-15 (v2.0.0): Earlier 2.0 apps and bridges, and bridge config files written by them, omit
    // this, which reads as on. Require it once the minimum supported app and bridge always send it.
    @Default(true) bool autoContinueAfterQuota,
  }) = _CheckInSettings;

  factory fromJson(Map<String, dynamic> json) => _$CheckInSettingsFromJson(json);

  /// Whether the bridge accepts these settings.
  bool get isValid =>
      cadenceMinutes >= minimumCadenceMinutes &&
      cadenceMinutes <= maximumCadenceMinutes &&
      dailyCheckInCap >= 0 &&
      dailyCheckInCap <= maximumDailyCheckInCap &&
      (quietHours?.isValid ?? true);
}

/// A daily quiet window in local time, from [startMinute] up to [endMinute],
/// each counted in minutes after midnight. A window whose end is before its
/// start runs past midnight, as 20:00 to 08:00 does.
@Freezed(fromJson: true, toJson: true)
sealed class const CheckInQuietHours._() with _$CheckInQuietHours {
  static const int minutesPerDay = 24 * 60;

  const factory({
    @strictIntJsonConverter required int startMinute,
    @strictIntJsonConverter required int endMinute,
  }) = _CheckInQuietHours;

  factory fromJson(Map<String, dynamic> json) => _$CheckInQuietHoursFromJson(json);

  bool get isValid =>
      startMinute >= 0 &&
      startMinute < minutesPerDay &&
      endMinute >= 0 &&
      endMinute < minutesPerDay &&
      startMinute != endMinute;

  /// Whether the local time [minuteOfDay] falls inside the window.
  bool contains({required int minuteOfDay}) => startMinute < endMinute
      ? minuteOfDay >= startMinute && minuteOfDay < endMinute
      : minuteOfDay >= startMinute || minuteOfDay < endMinute;
}
