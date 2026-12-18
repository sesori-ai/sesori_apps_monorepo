import "package:sesori_bridge/src/repositories/trackers/sesori_message_hold_tracker.dart";
import "package:test/test.dart";

void main() {
  test("only the newest move's release frees the messages, and frees them for all", () {
    final holds = SesoriMessageHoldTracker();
    final first = holds.hold(profileId: "p");
    final second = holds.hold(profileId: "p");

    expect(holds.release(profileId: "p", hold: first), isFalse);
    expect(holds.isHeld(profileId: "p"), isTrue);
    expect(holds.release(profileId: "p", hold: second), isTrue);
    expect(holds.isHeld(profileId: "p"), isFalse);
  });

  test("a newer release ends the older holds, so their own release frees nothing", () {
    final holds = SesoriMessageHoldTracker();
    final first = holds.hold(profileId: "p");
    final second = holds.hold(profileId: "p");

    expect(holds.release(profileId: "p", hold: second), isTrue);
    expect(holds.release(profileId: "p", hold: first), isFalse);
    expect(holds.isHeld(profileId: "p"), isFalse);
  });

  test("an abandoned hold frees the messages only once no other move holds them", () {
    final holds = SesoriMessageHoldTracker();
    final first = holds.hold(profileId: "p");
    final second = holds.hold(profileId: "p");
    final other = holds.hold(profileId: "q");

    expect(holds.abandon(profileId: "p", hold: second), isFalse);
    expect(holds.isHeld(profileId: "p"), isTrue);
    expect(holds.abandon(profileId: "p", hold: first), isTrue);
    expect(holds.isHeld(profileId: "p"), isFalse);
    expect(holds.isHeld(profileId: "q"), isTrue);
    expect(holds.abandon(profileId: "q", hold: other), isTrue);
  });
}
