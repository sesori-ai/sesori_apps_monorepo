import "package:sesori_dart_core/sesori_dart_core.dart";
import "package:test/test.dart";

void main() {
  final now = DateTime.utc(2026, 5, 4, 10);
  List<Duration> choices({required Duration? left}) => secretTimeChoices(
    deletedAt: left == null ? null : now.add(left).millisecondsSinceEpoch,
    now: now,
  );

  test("the times to pick from end with the secret itself", () {
    expect(choices(left: null), const [Duration(hours: 1), Duration(hours: 4), Duration(days: 1), Duration(days: 7)]);
    expect(choices(left: const Duration(hours: 23, minutes: 50)), const [
      Duration(hours: 1),
      Duration(hours: 4),
      Duration(hours: 23),
    ]);
    expect(choices(left: const Duration(minutes: 40, seconds: 30)), const [Duration(minutes: 40)]);
    expect(choices(left: const Duration(seconds: 59)), isEmpty);
    expect(choices(left: const Duration(seconds: -1)), isEmpty);
  });
}
