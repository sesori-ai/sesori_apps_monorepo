import "package:sesori_shared/sesori_shared.dart";
import "package:test/test.dart";

void main() {
  group("CheckInSettings", () {
    test("the defaults are valid", () {
      expect(CheckInSettings.defaults.isValid, isTrue);
    });

    test("settings from earlier 2.0 apps and bridges continue after a quota reset", () {
      final settings = CheckInSettings.fromJson({"cadenceMinutes": 120, "quietHours": null, "dailyCheckInCap": 24});
      expect(settings.autoContinueAfterQuota, isTrue);
      expect(CheckInSettings.defaults.autoContinueAfterQuota, isTrue);
    });

    test("refuses a cadence or cap out of bounds and empty quiet hours", () {
      const valid = CheckInSettings.defaults;
      for (final invalid in [
        valid.copyWith(cadenceMinutes: CheckInSettings.minimumCadenceMinutes - 1),
        valid.copyWith(cadenceMinutes: CheckInSettings.maximumCadenceMinutes + 1),
        valid.copyWith(dailyCheckInCap: -1),
        valid.copyWith(dailyCheckInCap: CheckInSettings.maximumDailyCheckInCap + 1),
        valid.copyWith(quietHours: const CheckInQuietHours(startMinute: 600, endMinute: 600)),
        valid.copyWith(quietHours: const CheckInQuietHours(startMinute: 0, endMinute: 24 * 60)),
      ]) {
        expect(invalid.isValid, isFalse, reason: "$invalid");
      }
      expect(valid.copyWith(quietHours: null, dailyCheckInCap: 0).isValid, isTrue);
    });
  });

  group("CheckInQuietHours", () {
    test("a window across midnight holds the evening and the early morning", () {
      const quiet = CheckInQuietHours(startMinute: 20 * 60, endMinute: 8 * 60);

      expect(quiet.contains(minuteOfDay: 20 * 60), isTrue);
      expect(quiet.contains(minuteOfDay: 2 * 60), isTrue);
      expect(quiet.contains(minuteOfDay: 8 * 60 - 1), isTrue);
      expect(quiet.contains(minuteOfDay: 8 * 60), isFalse);
      expect(quiet.contains(minuteOfDay: 20 * 60 - 1), isFalse);
    });

    test("a window within one day holds only its own hours", () {
      const quiet = CheckInQuietHours(startMinute: 12 * 60, endMinute: 13 * 60);

      expect(quiet.contains(minuteOfDay: 12 * 60 + 30), isTrue);
      expect(quiet.contains(minuteOfDay: 13 * 60), isFalse);
      expect(quiet.contains(minuteOfDay: 11 * 60), isFalse);
    });
  });
}
