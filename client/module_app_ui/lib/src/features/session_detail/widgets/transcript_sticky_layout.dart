import "dart:math";

import "package:flutter/foundation.dart";

/// Where a prompt turn's opener bubble is, in the transcript's box.
sealed class const TranscriptStickyPlace();

/// The opener's row is not built and lies above the built rows.
final class const TranscriptStickyAbove() extends TranscriptStickyPlace;

/// The opener's bubble is built and spans [top] to [bottom].
final class const TranscriptStickyBuilt({required final double top, required final double bottom})
    extends TranscriptStickyPlace;

/// The opener's row is not built and lies below the built rows.
final class const TranscriptStickyBelow() extends TranscriptStickyPlace;

typedef TranscriptStickyOpener = ({String id, TranscriptStickyPlace place});

/// Which part of its bubble a pin shows.
@immutable
sealed class const TranscriptPinView();

/// The bubble's start, cut where the pin ends: a message the reader saw whole
/// before it pinned.
final class const TranscriptPinStart() extends TranscriptPinView;

/// The bubble's end, cut where the pin starts: a tall message, which pins only
/// once the reader has scrolled to its end. [fade], from 0 to 1, is how far the cut top edge has faded in since.
final class const TranscriptPinEnd({required final double fade}) extends TranscriptPinView {
  /// How opaque the cut edge is, on the pin and on the bubble above it. It
  /// grows from nothing, so the pin takes over pixel for pixel, but fast, so
  /// the line under the cut never shows sliced through on both.
  double get cutOpacity => min(1, fade * 4);

  @override
  bool operator ==(Object other) => other is TranscriptPinEnd && other.fade == fade;

  @override
  int get hashCode => fade.hashCode;
}

/// A message painted over the transcript: its bubble spans [top] to
/// `top + height` of a bubble [fullHeight] tall, showing [view], with a halo
/// of [elevation].
typedef TranscriptPinnedPrompt = ({
  String openerId,
  double top,
  double height,
  double fullHeight,
  double elevation,
  TranscriptPinView view,
});

/// A pinnable message's [full] copy height, and the [compact] height its pin
/// keeps once rows slide under it, never more than [full].
typedef TranscriptPinHeights = ({double full, double compact});

/// What the pinned prompts paint, back to front, and the openers whose own
/// bubbles they stand in for, which must not paint.
@immutable
final class const TranscriptStickyLayout({
  required final List<TranscriptPinnedPrompt> pinned,
  required final Set<String> hiddenOpenerIds,
}) {
  static const empty = TranscriptStickyLayout(pinned: [], hiddenOpenerIds: {});

  @override
  bool operator ==(Object other) =>
      other is TranscriptStickyLayout &&
      listEquals(other.pinned, pinned) &&
      setEquals(other.hiddenOpenerIds, hiddenOpenerIds);

  @override
  int get hashCode => Object.hash(Object.hashAll(pinned), Object.hashAllUnordered(hiddenOpenerIds));
}

/// Space kept between a pinned prompt and the next opener pushing it out.
const double transcriptStickyGap = 8;

/// How far the halo reaches beyond the bubble: its blur plus its spread.
const double transcriptStickyHaloReach = 42;

/// How long the fade of a cut top edge is, on the pin and on the bubble above.
const double transcriptPinCutFade = 16;

/// The tallest bubble that pins its start. A fixed height, so opening the
/// keyboard swaps which part a pin shows only when the rows left are shorter
/// than the bubble.
const double transcriptStickyMaxStartHeight = 320;

/// The index in [openers] of the prompt being read: the last one at or above
/// the pin line at [pinTop]; -1 before any is.
int currentTranscriptStickyIndex({required List<TranscriptStickyOpener> openers, required double pinTop}) =>
    openers.lastIndexWhere(
      (opener) => switch (opener.place) {
        TranscriptStickyAbove() => true,
        TranscriptStickyBuilt(:final top) => top <= pinTop,
        TranscriptStickyBelow() => false,
      },
    );

/// Pins the message being read at [pinTop], as a header that compacts with
/// the scroll. Every position follows from the messages' current bubbles
/// alone, so the pin tracks the rows in the frame they move and a reversed
/// scroll retraces it exactly.
///
/// The current message is the last one at or above the pin line. While its
/// bubble reaches below the compact height, the pin's top holds at the line
/// and its bottom rides the bubble's; from there it keeps its compact height
/// from [heights]. Where it takes
/// over, the pin covers its bubble exactly, which then stops painting. The
/// next message pushes it up and out, [transcriptStickyGap] above itself, and
/// then pins the same way. The halo shows only while rows slide under the
/// compact pin, and drains as the next message arrives or the bubble returns.
/// The first message still on its way, at [firstPending] after every opener,
/// pushes the last one out like that too, but never pins itself.
///
/// A bubble taller than [transcriptStickyMaxStartHeight], or than the rows
/// between the pin line and [viewportBottom], would hide lines the reader can
/// only get back by scrolling away from them, so it scrolls on as a row and
/// pins its end only once just the compact height of it is left below the
/// line. That pin covers the bubble's end exactly, and the bubble keeps
/// painting its rest, which scrolls away above the line without that end.
///
/// [openers] are in transcript order; [heights] holds each pinnable message's
/// copy height, its whole bubble's but for [cutOpenerIds]: copies holding only
/// the end of a pasted document, whose bubble can be far taller, and which so
/// always pin their end. It holds the height each compacts to as well, as a
/// card keeps its whole header where a bubble keeps a few lines.
///
/// A far move can outrun the current message's copy. Until that is built,
/// [previous]'s pins hold where they are, so a pin never blinks, and only the
/// bubbles those pins stand in for stay hidden.
TranscriptStickyLayout layOutTranscriptStickyPrompts({
  required List<TranscriptStickyOpener> openers,
  required TranscriptStickyPlace? firstPending,
  required TranscriptStickyLayout previous,
  required Map<String, TranscriptPinHeights> heights,
  required Set<String> cutOpenerIds,
  required double pinTop,
  required double viewportBottom,
}) {
  final current = currentTranscriptStickyIndex(openers: openers, pinTop: pinTop);
  if (current < 0) return TranscriptStickyLayout.empty;
  if (!heights.containsKey(openers[current].id)) {
    return TranscriptStickyLayout(
      pinned: previous.pinned,
      hiddenOpenerIds: {
        for (final pin in previous.pinned)
          if (pin.view is TranscriptPinStart) pin.openerId,
      },
    );
  }
  final maxStartHeight = min(transcriptStickyMaxStartHeight, viewportBottom - pinTop);
  bool showsEnd({required TranscriptStickyOpener opener}) {
    final pinHeights = heights[opener.id];
    if (pinHeights == null) return cutOpenerIds.contains(opener.id);
    // A pin that shows its message whole has no cut edge to fade, however
    // little room the controls leave.
    return pinHeights.full > pinHeights.compact &&
        (cutOpenerIds.contains(opener.id) || pinHeights.full > maxStartHeight);
  }

  final pinned = <TranscriptPinnedPrompt>[];
  for (final index in [current - 1, current]) {
    if (index < 0) continue;
    final opener = openers[index];
    final pinHeights = heights[opener.id];
    if (pinHeights == null) continue;
    final (:full, :compact) = pinHeights;
    final end = showsEnd(opener: opener);
    // A tall bubble is still being read until its end reaches the pin.
    if (opener.place case TranscriptStickyBuilt(:final bottom) when end && bottom - pinTop > compact) continue;
    final (height, underElevation) = switch (opener.place) {
      TranscriptStickyBuilt(:final bottom) => (
        max(compact, bottom - pinTop),
        ((pinTop + compact - bottom) / 28).clamp(0.0, 1.0),
      ),
      TranscriptStickyAbove() || TranscriptStickyBelow() => (compact, 1.0),
    };
    final nextTop = switch (openers.elementAtOrNull(index + 1)?.place ?? firstPending) {
      TranscriptStickyAbove() => double.negativeInfinity,
      TranscriptStickyBuilt(:final top) => top,
      TranscriptStickyBelow() || null => double.infinity,
    };
    final top = min(pinTop, nextTop - transcriptStickyGap - height);
    if (top + height <= -transcriptStickyHaloReach) continue;
    final pushElevation = ((nextTop - transcriptStickyGap - pinTop - height) / 40).clamp(0.0, 1.0);
    pinned.add((
      openerId: opener.id,
      top: top,
      height: height,
      fullHeight: full,
      elevation: underElevation * pushElevation,
      view: end ? TranscriptPinEnd(fade: underElevation) : const TranscriptPinStart(),
    ));
  }
  return TranscriptStickyLayout(
    pinned: pinned,
    hiddenOpenerIds: {
      for (final opener in openers.take(current + 1))
        if (opener.place is TranscriptStickyBuilt && !showsEnd(opener: opener)) opener.id,
    },
  );
}
