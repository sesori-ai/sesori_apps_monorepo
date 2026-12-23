import "package:flutter_test/flutter_test.dart";
import "package:sesori_app_ui/src/features/session_detail/widgets/transcript_sticky_layout.dart";

void main() {
  /// The view of a pin at rest with [room] between the pin line and the controls.
  TranscriptPinView viewOf({required TranscriptPinHeights heights, required double room}) =>
      layOutTranscriptStickyPrompts(
        openers: const [(id: "prompt", place: TranscriptStickyAbove())],
        firstPending: null,
        previous: TranscriptStickyLayout.empty,
        heights: {"prompt": heights},
        cutOpenerIds: const {},
        pinTop: 60,
        viewportBottom: 60 + room,
      ).pinned.single.view;

  test("a pin showing its whole message never fades its first line, however little room is left", () {
    expect(viewOf(heights: (full: 82, compact: 82), room: 200), isA<TranscriptPinStart>());
    expect(viewOf(heights: (full: 82, compact: 82), room: 70), isA<TranscriptPinStart>());
  });

  test("a message cut to its pin and taller than the room left shows its end", () {
    expect(viewOf(heights: (full: 120, compact: 82), room: 70), isA<TranscriptPinEnd>());
  });
}
