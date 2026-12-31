import "dart:async";
import "dart:math" as math;

import "package:material_ui/material_ui.dart";
import "package:sesori_dart_core/sesori_dart_core.dart";
import "package:theme_prego/module_prego.dart";

import "../../../extensions/build_context_x.dart";
import "../../session_detail/widgets/jump_to_edge_pill.dart";
import "prompt_day_header.dart";
import "prompt_spine_row.dart";

/// How close to an end the list comes before it asks for the page beyond.
const double _kLoadAhead = 600;
const _kFade = Duration(milliseconds: 200);

/// A run of prompts sharing one day, or every prompt when none has a time.
typedef _Group = ({DateTime? day, List<TranscriptPromptEntry> entries});

/// The fixed heights the list is laid out from.
typedef _Extents = ({double row, double header, double lead, double trailing});

/// The prompts of [pages], under their days, growing at either end as the
/// reader nears it. The reader's row stays where it is as earlier prompts join
/// above it, which the fixed row heights make a matter of arithmetic.
///
/// One list shows one jump's pages: give each jump its own key.
class const PromptPagesList({
  super.key,
  required final PromptPagesLoaded pages,

  /// The prompt the reader came from, tinted.
  required final String? anchorMessageId,

  /// Whether the list opens on that prompt, when it is among the first ones.
  required final bool opensOnAnchor,

  /// The prompt a tap is opening, whose row shows a spinner.
  required final String? loadingMessageId,

  /// Caps the rows' width, centred; null spans the pane.
  required final double? maxWidth,
  required final void Function({required TranscriptPromptEntry entry}) onTap,
  required final VoidCallback onLoadOlder,
  required final VoidCallback onLoadNewer,
  required final VoidCallback onJumpToLatest,

  /// Tells the day of the topmost prompt as the list moves.
  required final ValueChanged<DateTime?> onDayShown,
}) extends StatefulWidget {
  @override
  State<PromptPagesList> createState() => _PromptPagesListState();
}

class _PromptPagesListState() extends State<PromptPagesList> {
  ScrollController? _scrollController;
  _Extents? _extents;

  /// Whether the newest prompts are out of view.
  final _isAway = ValueNotifier(false);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _followScroll());
  }

  @override
  void dispose() {
    _scrollController?.dispose();
    _isAway.dispose();
    super.dispose();
  }

  static List<_Group> _groupsOf({required TranscriptPromptList list}) {
    if (!list.hasTimes) return [(day: null, entries: list.entries)];
    final groups = <_Group>[];
    for (final entry in list.entries) {
      if (groups.lastOrNull case final group? when group.day == entry.dayKey) {
        group.entries.add(entry);
      } else {
        groups.add((day: entry.dayKey, entries: [entry]));
      }
    }
    return groups;
  }

  static double _leadOf({required PromptPagesLoaded pages, required _Extents extents}) =>
      pages.older == PromptPageEdge.end ? 0 : extents.lead;

  /// Each prompt with its row's top in the scrolling list, in order.
  static Iterable<({TranscriptPromptEntry entry, double top})> _rowsOf({
    required PromptPagesLoaded pages,
    required _Extents extents,
  }) sync* {
    var top = _leadOf(pages: pages, extents: extents);
    for (final group in _groupsOf(list: pages.list)) {
      if (pages.list.hasTimes) top += extents.header;
      for (final entry in group.entries) {
        yield (entry: entry, top: top);
        top += extents.row;
      }
    }
  }

  static double _heightOf({required PromptPagesLoaded pages, required _Extents extents}) =>
      switch (_rowsOf(pages: pages, extents: extents).lastOrNull) {
        final last? => last.top + extents.row,
        null => _leadOf(pages: pages, extents: extents),
      } +
      extents.trailing;

  /// The scroll offset at the end of the list; zero for one that fits [viewport].
  static double _endOf({required PromptPagesLoaded pages, required _Extents extents, required double viewport}) =>
      math.max(0, _heightOf(pages: pages, extents: extents) - viewport);

  /// The first prompt reaching below the pinned heading, and its row's top.
  static ({TranscriptPromptEntry entry, double top})? _readerRow({
    required PromptPagesLoaded pages,
    required _Extents extents,
    required double pixels,
  }) {
    final top = pixels + (pages.list.hasTimes ? extents.header : 0);
    return _rowsOf(pages: pages, extents: extents).where((row) => row.top + extents.row > top).firstOrNull;
  }

  /// Keeps the reader's row where it is on screen as prompts join above it.
  @override
  void didUpdateWidget(PromptPagesList oldWidget) {
    super.didUpdateWidget(oldWidget);
    final extents = _extents;
    final controller = _scrollController;
    if (identical(oldWidget.pages, widget.pages) || extents == null) return;
    if (controller == null || !controller.hasClients) return;
    final position = controller.position;
    final reader = _readerRow(pages: oldWidget.pages, extents: extents, pixels: position.pixels);
    if (reader == null) return;
    final after = _rowsOf(
      pages: widget.pages,
      extents: extents,
    ).where((row) => row.entry.messageId == reader.entry.messageId).firstOrNull;
    // A running fling goes on from the corrected offset, as the list's new
    // height restarts it.
    if (after != null) position.correctPixels(position.pixels + after.top - reader.top);
    WidgetsBinding.instance.addPostFrameCallback((_) => _followScroll());
  }

  /// Keeps a list resting on its end there as the keyboard changes its height,
  /// so the newest prompts rise and sink with the keyboard.
  void _keepEnd({required _Extents before, required _Extents extents, required double viewport}) {
    final controller = _scrollController;
    if (controller == null || !controller.hasClients) return;
    final position = controller.position;
    if (!position.hasContentDimensions || !position.hasViewportDimension || position.extentAfter > 0.5) return;
    if (position.viewportDimension == viewport && extents.trailing == before.trailing) return;
    position.correctPixels(_endOf(pages: widget.pages, extents: extents, viewport: viewport));
  }

  /// Asks for the pages the reader nears, and notes where the reader is.
  void _followScroll() {
    final extents = _extents;
    final controller = _scrollController;
    if (!mounted || extents == null || controller == null || !controller.hasClients) return;
    final position = controller.position;
    final pages = widget.pages;
    // A failed page waits for its button, or it would be asked for in a loop.
    if (pages.older == PromptPageEdge.more && position.extentBefore < _kLoadAhead) widget.onLoadOlder();
    if (pages.newer == PromptPageEdge.more && position.extentAfter < _kLoadAhead) widget.onLoadNewer();
    _isAway.value = pages.newer != PromptPageEdge.end || position.extentAfter > position.viewportDimension;
    widget.onDayShown(_readerRow(pages: pages, extents: extents, pixels: position.pixels)?.entry.dayKey);
  }

  void _jumpToLatest() {
    final position = _scrollController?.position;
    if (widget.pages.newer != PromptPageEdge.end || position == null) return widget.onJumpToLatest();
    if (context.isReducedMotion) return position.jumpTo(position.maxScrollExtent);
    unawaited(position.animateTo(position.maxScrollExtent, duration: _kFade, curve: Curves.easeOutCubic));
  }

  double _initialOffset({required _Extents extents, required double viewport}) {
    final pages = widget.pages;
    final maxOffset = _endOf(pages: pages, extents: extents, viewport: viewport);
    final opensOn = pages.targetMessageId ?? (widget.opensOnAnchor ? widget.anchorMessageId : null);
    final row = _rowsOf(pages: pages, extents: extents).where((row) => row.entry.messageId == opensOn).firstOrNull;
    if (row == null) return maxOffset;
    return (row.top - (pages.list.hasTimes ? extents.header : 0)).clamp(0.0, maxOffset);
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final loc = context.loc;
      final prego = context.prego;
      final padding = MediaQuery.paddingOf(context);
      final textScaler = MediaQuery.textScalerOf(context);
      final pages = widget.pages;
      final edgeExtent = math.max(kMinInteractiveDimension, textScaler.scale(20) + PregoSpacing.xl);
      final before = _extents;
      final extents = _extents = (
        row: promptRowExtent(textScaler: textScaler),
        header: promptDayHeaderExtent(textScaler: textScaler),
        lead: edgeExtent + PregoSpacing.md,
        trailing: edgeExtent + PregoSpacing.xs + padding.bottom,
      );
      final controller = _scrollController ??= ScrollController(
        initialScrollOffset: _initialOffset(extents: extents, viewport: constraints.maxHeight),
      )..addListener(_followScroll);
      if (before != null) _keepEnd(before: before, extents: extents, viewport: constraints.maxHeight);
      final maxWidth = widget.maxWidth;
      final inset = maxWidth == null ? 0.0 : math.max(0.0, (constraints.maxWidth - maxWidth) / 2);

      Widget rows({required List<TranscriptPromptEntry> entries}) => SliverFixedExtentList.builder(
        itemExtent: extents.row,
        itemCount: entries.length,
        itemBuilder: (context, index) {
          final entry = entries[index];
          return PromptSpineRow(
            key: ValueKey(entry.messageId),
            entry: entry,
            showsTime: pages.list.hasTimes,
            highlighted: entry.messageId == widget.anchorMessageId,
            excerpt: null,
            grown: 0,
            loading: entry.messageId == widget.loadingMessageId,
            onTap: () => widget.onTap(entry: entry),
          );
        },
      );

      return Stack(
        children: [
          Positioned.fill(
            child: CustomScrollView(
              controller: controller,
              slivers: [
                if (pages.older != PromptPageEdge.end)
                  SliverToBoxAdapter(
                    child: SizedBox(
                      height: extents.lead,
                      child: PromptListEdge(
                        isFailed: pages.older == PromptPageEdge.failed,
                        onRetry: widget.onLoadOlder,
                      ),
                    ),
                  ),
                for (final group in _groupsOf(list: pages.list))
                  SliverPadding(
                    padding: EdgeInsets.symmetric(horizontal: inset),
                    sliver: pages.list.hasTimes
                        ? SliverMainAxisGroup(
                            slivers: [
                              SliverPersistentHeader(
                                pinned: true,
                                delegate: PromptDayHeaderDelegate(
                                  label: switch (group.day) {
                                    final day? => context.formatDayLabel(day: day),
                                    null => loc.transcriptPromptsNoDate,
                                  },
                                  extent: extents.header,
                                  shown: 1,
                                ),
                              ),
                              rows(entries: group.entries),
                            ],
                          )
                        : rows(entries: group.entries),
                  ),
                SliverToBoxAdapter(
                  child: Container(
                    height: extents.trailing,
                    padding: EdgeInsetsDirectional.only(bottom: padding.bottom),
                    child: AnimatedSwitcher(
                      duration: _kFade,
                      child: pages.newer == PromptPageEdge.end
                          ? Center(
                              child: Text(
                                loc.transcriptPromptsCount(pages.total),
                                textAlign: TextAlign.center,
                                style: prego.textTheme.textXs.regular.copyWith(color: prego.colors.textTertiary),
                              ),
                            )
                          : PromptListEdge(
                              isFailed: pages.newer == PromptPageEdge.failed,
                              onRetry: widget.onLoadNewer,
                            ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          Positioned.fill(
            child: ValueListenableBuilder(
              valueListenable: _isAway,
              builder: (context, isAway, _) => ExcludeSemantics(
                excluding: !isAway,
                child: IgnorePointer(
                  ignoring: !isAway,
                  child: AnimatedOpacity(
                    opacity: isAway ? 1 : 0,
                    duration: _kFade,
                    child: Stack(
                      children: [
                        JumpToEdgePill(
                          tapTargetKey: const Key("session-prompts-jump-to-latest"),
                          label: loc.sessionDetailJumpToLatest,
                          onTap: _jumpToLatest,
                          bottomInset: padding.bottom,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      );
    },
  );
}

/// An end of a list with more to load: a spinner, or a button that asks again
/// once loading failed.
class const PromptListEdge({super.key, required final bool isFailed, required final VoidCallback onRetry})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) => AnimatedSwitcher(
    duration: _kFade,
    child: Center(
      key: ValueKey(isFailed),
      child: isFailed
          ? TextButton(onPressed: onRetry, child: Text(context.loc.transcriptPromptsSearchRetry))
          : const SizedBox.square(dimension: PregoIconSize.md, child: PregoActivityIndicator(color: null)),
    ),
  );
}
