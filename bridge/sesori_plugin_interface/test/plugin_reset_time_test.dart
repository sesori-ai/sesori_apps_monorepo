import "package:sesori_plugin_interface/sesori_plugin_interface.dart";
import "package:test/test.dart";

void main() {
  final now = DateTime.utc(2026, 12, 30, 2, 2);
  final seconds = now.millisecondsSinceEpoch ~/ 1000;

  test("reads Unix seconds up to 32 days ahead, and past ones", () {
    for (final offset in [const Duration(hours: 2), const Duration(days: 32), const Duration(days: -40)]) {
      expect(resetTimeFromUnixSeconds(seconds: seconds + offset.inSeconds, now: now), now.add(offset));
    }
    expect(resetTimeFromUnixSeconds(seconds: seconds.toDouble(), now: now), now);
  });

  test("a missing, damaged or millisecond value is no time, and never throws", () {
    for (final value in <num?>[
      null,
      double.nan,
      double.infinity,
      double.negativeInfinity,
      -1,
      0,
      seconds * 1000,
      99999999999999,
      1e300,
      seconds + const Duration(days: 32).inSeconds + 1,
    ]) {
      expect(
        resetTimeFromUnixSeconds(seconds: value, now: now),
        isNull,
        reason: "$value",
      );
    }
  });
}
