import "package:material_ui/material_ui.dart";
import "package:theme_prego/module_prego.dart";

import "../../extensions/build_context_x.dart";
import "../../l10n/app_localizations.dart";
import "../session_detail/widgets/transcript_motion.dart";
import "session_date_label.dart";

/// The heading a row sits under, without changing the list's order. A pinned
/// session sits under Pinned, which the list orders before every date. Below
/// it, [timestamp] must be the time the list sorts by (an archive list's
/// archive time, otherwise the last update), or headings would repeat out of
/// order. An unpinned running session is a row of Today, whatever its stored
/// time, and the row itself says it is running.
String sessionListHeading({
  required int? timestamp,
  required bool isRunning,
  required bool pinned,
  required DateTime now,
  required AppLocalizations loc,
}) {
  if (pinned) return loc.sessionListPinned;
  if (isRunning) return sessionDateLabel(date: now, now: now, loc: loc);

  return sessionDateLabel(
    date: timestamp == null ? null : DateTime.fromMillisecondsSinceEpoch(timestamp),
    now: now,
    loc: loc,
  );
}

/// The headings of a list's rows, kept with the rows list itself: a list
/// rebuilds far more often than its rows or the local day change.
class SessionListHeadingCache<T>() {
  final Expando<({DateTime day, String localeName, List<String> headings})> _byRows = Expando();

  /// [headingOf] each of [rows], in order. The same [rows] list, on the same
  /// local day and in the same locale, reuses the headings it had.
  List<String> headingsOf({
    required List<T> rows,
    required DateTime now,
    required AppLocalizations loc,
    required String Function(T row) headingOf,
  }) {
    final day = DateTime(now.year, now.month, now.day);
    if (_byRows[rows] case (day: final cachedDay, :final localeName, :final headings)
        when cachedDay == day && localeName == loc.localeName) {
      return headings;
    }
    final headings = [for (final row in rows) headingOf(row)];
    _byRows[rows] = (day: day, localeName: loc.localeName, headings: headings);
    return headings;
  }
}

/// One entry of a grouped session list: a heading or an item under it.
///
/// Headings are entries of their own, so removing the first item of a group
/// animates only that row; the heading leaves only with its last item.
sealed class const SessionListEntry<T>();

final class const SessionListHeadingEntry<T>({
  required final String heading,

  /// How many earlier groups share [heading]. Only a running session placed
  /// out of date order repeats a heading, and it must not repeat the key.
  required final int occurrence,
}) extends SessionListEntry<T> {
  Key get key => SessionListHeadingKey((heading, occurrence));
}

final class const SessionListItemEntry<T>({required final T item}) extends SessionListEntry<T>;

final class const SessionListHeadingKey(super.value) extends ValueKey<(String, int)>;

/// [items] in their given order, with a heading before each run that shares
/// one.
List<SessionListEntry<T>> groupUnderHeadings<T>({
  required Iterable<T> items,
  required String Function(T item) headingOf,
}) {
  final entries = <SessionListEntry<T>>[];
  final occurrences = <String, int>{};
  String? previousHeading;
  for (final item in items) {
    final heading = headingOf(item);
    if (heading != previousHeading) {
      final occurrence = occurrences.update(heading, (count) => count + 1, ifAbsent: () => 0);
      entries.add(SessionListHeadingEntry(heading: heading, occurrence: occurrence));
      previousHeading = heading;
    }
    entries.add(SessionListItemEntry(item: item));
  }
  return entries;
}

/// A heading row of a session list: Pinned or a date.
///
/// A heading that becomes or stops being the first, as Today does when Pinned
/// arrives above it or leaves, eases into its new room instead of jumping.
class const SessionListHeading({
  super.key,
  required final String heading,
  required final bool isFirst,

  /// A text button at the heading's end, on its line, as Pinned's Edit;
  /// changing or removing it cross-fades it.
  required final ({String label, VoidCallback onTap})? action,

  /// Tints the heading and leads it with a glyph in its line, as the pull
  /// requests' To merge.
  required final ({IconData glyph, Color color})? accent,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final duration = context.isReducedMotion ? Duration.zero : pregoAnimatedListItemDuration;
    final padding = _paddingOf(context: context, isFirst: isFirst);
    final style = _styleOf(context: context);
    return SizedBox(
      // Filling the width keeps the text at the start inset under a parent that
      // loosens its constraints and centres what it holds, as the animated
      // list's rows do.
      width: double.infinity,
      child: Stack(
        children: [
          AnimatedPadding(
            duration: duration,
            curve: transcriptMotionCurve,
            padding: padding,
            child: switch (accent) {
              (:final glyph, :final color)? => Text.rich(
                TextSpan(
                  children: [
                    WidgetSpan(
                      alignment: PlaceholderAlignment.middle,
                      child: Padding(
                        padding: const EdgeInsetsDirectional.only(end: PregoSpacing.xs),
                        child: Icon(glyph, size: style.fontSize, color: color),
                      ),
                    ),
                    TextSpan(text: heading),
                  ],
                ),
                style: style.copyWith(color: color),
              ),
              null => Text(heading, style: style),
            },
          ),
          // Over the heading's end, the full height of it, so it moves nothing.
          PositionedDirectional(
            top: 0,
            bottom: 0,
            end: 0,
            child: AnimatedSwitcher(
              duration: context.isReducedMotion ? Duration.zero : transcriptMotionDuration,
              layoutBuilder: (current, previous) => Stack(
                alignment: AlignmentDirectional.centerEnd,
                children: [...previous, ?current],
              ),
              child: switch (action) {
                (:final label, :final onTap)? => Semantics(
                  key: ValueKey(label),
                  button: true,
                  child: SelectionContainer.disabled(
                    child: MouseRegion(
                      cursor: SystemMouseCursors.click,
                      child: GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: onTap,
                        child: AnimatedPadding(
                          duration: duration,
                          curve: transcriptMotionCurve,
                          padding: padding,
                          child: Text(label, style: style.copyWith(color: context.prego.colors.textBrandSecondary)),
                        ),
                      ),
                    ),
                  ),
                ),
                null => const SizedBox.shrink(),
              },
            ),
          ),
        ],
      ),
    );
  }
}

/// A heading's loading placeholder: the heading's insets and line box, with a
/// bar of [width] where the heading's text starts.
class const SessionListHeadingSkeleton({super.key, required final bool isFirst, required final double width})
    extends StatelessWidget {
  /// As tall as a heading under [context]'s pointer or touch, at its text size.
  static double heightOf({required BuildContext context, required bool isFirst}) =>
      _paddingOf(context: context, isFirst: isFirst).vertical + context.lineHeightOf(_styleOf(context: context));

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: _paddingOf(context: context, isFirst: isFirst),
      child: SizedBox(
        height: context.lineHeightOf(_styleOf(context: context)),
        child: Align(
          alignment: AlignmentDirectional.centerStart,
          child: PregoSkeletonBar(height: 12, width: width),
        ),
      ),
    );
  }
}

/// The first heading carries the list's top breathing room, so removing the
/// row below it leaves the heading where it is.
EdgeInsetsDirectional _headingPadding({required bool isFirst}) =>
    EdgeInsetsDirectional.fromSTEB(16, 16, 16, isFirst ? 20 : 12);

/// A pointer list's tighter heading, on the row titles' start edge.
EdgeInsetsDirectional _pointerHeadingPadding({required bool isFirst}) =>
    EdgeInsetsDirectional.fromSTEB(14, isFirst ? 8 : 14, 14, 4);

EdgeInsetsDirectional _paddingOf({required BuildContext context, required bool isFirst}) =>
    // ignore: no_slop_linter/avoid_interaction_mode_reads, pending: metrics
    PregoInteractionScope.of(context) == PregoInteractionMode.pointer
    ? _pointerHeadingPadding(isFirst: isFirst)
    : _headingPadding(isFirst: isFirst);

/// A heading's text: the scale's smallest under a pointer, 14/20 under a finger.
TextStyle _styleOf({required BuildContext context}) =>
    // ignore: no_slop_linter/avoid_interaction_mode_reads, pending: metrics
    (PregoInteractionScope.of(context) == PregoInteractionMode.pointer
            ? context.prego.textTheme.textXs
            : context.prego.textTheme.textSm)
        .medium
        .copyWith(color: context.prego.colors.textTertiary);
