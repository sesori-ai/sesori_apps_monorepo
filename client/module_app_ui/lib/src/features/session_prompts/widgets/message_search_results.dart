import "dart:async";
import "dart:math" as math;

import "package:material_ui/material_ui.dart";
import "package:sesori_dart_core/sesori_dart_core.dart";
import "package:sesori_shared/sesori_shared.dart" show SessionSearchAuthor, SessionSearchMatch;
import "package:theme_prego/module_prego.dart";

import "../../../extensions/build_context_x.dart";
import "fitted_excerpt_lead.dart";
import "prompt_day_header.dart";
import "prompt_pages_list.dart";

const double _kLoadAhead = 600;

typedef _Day = ({DateTime? day, List<SessionSearchMatch> matches});

/// The messages a search found, newest first, under their days.
class const MessageSearchResults({
  super.key,
  required final MessageSearchFound found,

  /// The message a tap is opening, whose row shows a spinner.
  required final String? loadingMessageId,

  /// Caps the rows' width, centred; null spans the pane.
  required final double? maxWidth,
  required final void Function({required SessionSearchMatch match}) onTap,
  required final VoidCallback onLoadOlder,
}) extends StatelessWidget {
  static List<_Day> _daysOf({required List<SessionSearchMatch> matches}) {
    final days = <_Day>[];
    for (final match in matches) {
      final day = switch (match.createdAt) {
        final createdAt? => DateUtils.dateOnly(DateTime.fromMillisecondsSinceEpoch(createdAt)),
        null => null,
      };
      if (days.lastOrNull case final last? when last.day == day) {
        last.matches.add(match);
      } else {
        days.add((day: day, matches: [match]));
      }
    }
    return days;
  }

  bool _onScroll(ScrollMetrics metrics) {
    // A failed page waits for its button, or it would be asked for in a loop.
    if (found.older == MessageSearchOlder.more && metrics.extentAfter < _kLoadAhead) onLoadOlder();
    return false;
  }

  @override
  Widget build(BuildContext context) {
    final loc = context.loc;
    final prego = context.prego;
    final padding = MediaQuery.paddingOf(context);
    final count = switch (found.total) {
      final total? => Text(
        loc.transcriptPromptsAllMatches(total),
        textAlign: TextAlign.center,
        style: prego.textTheme.textXs.regular.copyWith(color: prego.colors.textTertiary),
      ),
      // More may still join from the replies.
      null => PromptListEdge(isFailed: false, onRetry: onLoadOlder),
    };
    if (found.matches.isEmpty) return Center(child: count);
    final days = _daysOf(matches: found.matches);
    final hasTimes = days.any((day) => day.day != null);
    final headerExtent = promptDayHeaderExtent(textScaler: MediaQuery.textScalerOf(context));

    return LayoutBuilder(
      builder: (context, constraints) {
        final maxWidth = this.maxWidth;
        final inset = maxWidth == null ? 0.0 : math.max(0.0, (constraints.maxWidth - maxWidth) / 2);
        Widget rows({required List<SessionSearchMatch> matches}) => SliverList.builder(
          itemCount: matches.length,
          itemBuilder: (context, index) => _ResultRow(
            key: ValueKey(matches[index].messageId),
            match: matches[index],
            isLoading: matches[index].messageId == loadingMessageId,
            onTap: () => onTap(match: matches[index]),
          ),
        );

        // The metrics also tell of a first page too short to scroll.
        return NotificationListener<ScrollMetricsNotification>(
          onNotification: (notification) => _onScroll(notification.metrics),
          child: NotificationListener<ScrollUpdateNotification>(
            onNotification: (notification) => _onScroll(notification.metrics),
            child: CustomScrollView(
              slivers: [
                for (final (:day, :matches) in days)
                  SliverPadding(
                    padding: EdgeInsets.symmetric(horizontal: inset),
                    sliver: hasTimes
                        ? SliverMainAxisGroup(
                            slivers: [
                              SliverPersistentHeader(
                                pinned: true,
                                delegate: PromptDayHeaderDelegate(
                                  label: day == null ? loc.transcriptPromptsNoDate : context.formatDayLabel(day: day),
                                  extent: headerExtent,
                                  shown: 1,
                                ),
                              ),
                              rows(matches: matches),
                            ],
                          )
                        : rows(matches: matches),
                  ),
                SliverToBoxAdapter(
                  child: Container(
                    constraints: BoxConstraints(minHeight: kMinInteractiveDimension + padding.bottom),
                    padding: EdgeInsetsDirectional.only(top: PregoSpacing.md, bottom: PregoSpacing.md + padding.bottom),
                    alignment: Alignment.center,
                    child: switch (found.older) {
                      MessageSearchOlder.end => count,
                      MessageSearchOlder.more ||
                      MessageSearchOlder.loading => PromptListEdge(isFailed: false, onRetry: onLoadOlder),
                      MessageSearchOlder.failed => PromptListEdge(isFailed: true, onRetry: onLoadOlder),
                    },
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

/// Tells whether the user scrolls or holds the matches in [child].
class const MessageSearchReader({super.key, required final ValueChanged<bool> onBusy, required final Widget child})
    extends StatefulWidget {
  @override
  State<MessageSearchReader> createState() => _MessageSearchReaderState();
}

class _MessageSearchReaderState() extends State<MessageSearchReader> {
  int _pointers = 0;
  bool _isScrolling = false;

  // A scroll can end while its list lays out, when nothing may rebuild.
  void _tell() => scheduleMicrotask(() {
    if (mounted) widget.onBusy(_pointers > 0 || _isScrolling);
  });

  void _onPointerDown(PointerDownEvent _) {
    _pointers++;
    _tell();
  }

  void _onPointerGone(PointerEvent _) {
    _pointers--;
    _tell();
  }

  bool _onScroll(ScrollNotification notification) {
    switch (notification) {
      case ScrollStartNotification():
        _isScrolling = true;
        _tell();
      case ScrollEndNotification():
        _isScrolling = false;
        _tell();
    }
    return false;
  }

  @override
  Widget build(BuildContext context) => Listener(
    onPointerDown: _onPointerDown,
    onPointerUp: _onPointerGone,
    onPointerCancel: _onPointerGone,
    child: NotificationListener<ScrollNotification>(onNotification: _onScroll, child: widget.child),
  );
}

/// The most lines a found message's words take.
const _kExcerptLines = 2;

/// One found message: who wrote it and when, over the words around the match.
class const _ResultRow({
  super.key,
  required final SessionSearchMatch match,
  required final bool isLoading,
  required final VoidCallback onTap,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final loc = context.loc;
    final prego = context.prego;
    final colors = prego.colors;
    final author = switch (match.author) {
      SessionSearchAuthor.user => loc.transcriptSearchAuthorYou,
      SessionSearchAuthor.sesori => loc.settingsAppName,
      SessionSearchAuthor.unknown => null,
    };
    final time = switch (match.createdAt) {
      final createdAt? => context.formatTimeOfDay(createdAt),
      null => null,
    };
    final excerpt = match.excerpt;
    final excerptStyle = prego.textTheme.textSm.regular.copyWith(color: colors.textSecondary);
    final matchStyle = TextStyle(
      color: colors.textPrimary,
      fontWeight: FontWeight.w600,
      backgroundColor: colors.bgBrandSecondary,
    );
    // The row is a control: a page drag selects around it, never its text.
    return SelectionContainer.disabled(
      child: Semantics(
        container: true,
        button: true,
        label: [?author, "${excerpt.before}${excerpt.match}${excerpt.after}", ?time].join(", "),
        value: isLoading ? loc.transcriptPromptsLoading : null,
        liveRegion: isLoading,
        hint: loc.transcriptStickyPromptJumpHint,
        onTap: onTap,
        excludeSemantics: true,
        child: InkWell(
          mouseCursor: WidgetStateMouseCursor.clickable,
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: PregoSpacing.xl, vertical: PregoSpacing.lg),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: PregoSpacing.xxs,
              children: [
                Row(
                  spacing: PregoSpacing.lg,
                  children: [
                    Expanded(
                      child: Text(
                        author ?? "",
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: prego.textTheme.textSm.medium.copyWith(color: colors.textPrimary),
                      ),
                    ),
                    if (isLoading)
                      const SizedBox.square(dimension: PregoIconSize.sm, child: PregoActivityIndicator(color: null)),
                    if (time != null)
                      Text(time, style: prego.textTheme.textSm.regular.copyWith(color: colors.textTertiary)),
                  ],
                ),
                LayoutBuilder(
                  builder: (context, constraints) => Text.rich(
                    TextSpan(
                      children: [
                        TextSpan(
                          text: excerptLeadWithin(
                            context: context,
                            before: excerpt.before,
                            match: excerpt.match,
                            style: excerptStyle,
                            matchStyle: matchStyle,
                            maxWidth: constraints.maxWidth,
                            maxLines: _kExcerptLines,
                          ),
                        ),
                        TextSpan(text: excerpt.match, style: matchStyle),
                        TextSpan(text: excerpt.after),
                      ],
                    ),
                    maxLines: _kExcerptLines,
                    overflow: TextOverflow.ellipsis,
                    style: excerptStyle,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
