import "dart:async";
import "dart:math" as math;

import "package:flutter/foundation.dart" show setEquals;
import "package:flutter/gestures.dart" show Drag;
import "package:flutter_bloc/flutter_bloc.dart";
import "package:material_ui/material_ui.dart";
import "package:sesori_dart_core/sesori_dart_core.dart";
import "package:sesori_shared/sesori_shared.dart" show ProjectKind;
import "package:theme_prego/components/buttons/prego_buttons_solid.dart";
import "package:theme_prego/module_prego.dart";

import "../../extensions/build_context_x.dart";
import "../../widgets/list_search_field.dart";
import "../../widgets/project_launch_rows_builder.dart";
import "../../widgets/remote_failure_view.dart";
import "../project_list/project_path_labels.dart";
import "../session_detail/widgets/transcript_motion.dart";
import "pinned_row_drag.dart";
import "session_date_label.dart";
import "session_list_action_dispatcher.dart";
import "session_list_headings.dart";
import "session_tile.dart";

typedef AllSessionsRowOpenedCallback = void Function({required AllSessionsRow row});

/// Builds the [SessionActionsCubit] the rows' swipe and menu actions run on,
/// over [window], the list's own.
typedef SessionActionsCubitFactory = SessionActionsCubit Function({required SessionWindowService window});

/// The page, as a sliver, for a computer that is not connected, or null while
/// the surface knows it is about to connect: the list then shows its own
/// loading, which hands off to the rows like any load.
typedef AllSessionsDisconnectedBuilder = Widget? Function({
  required BuildContext context,
  required ProjectListBridgeDisconnected state,
});

/// The [AllSessionsCubit] list across projects, as one sliver: its rows under
/// date headings, in the cubit's order. Each row names its project unless the
/// list is filtered to one (D3).
///
/// The project list comes first: while it cannot load, or the computer is not
/// connected, the list shows that in place of its rows, unless the surface
/// calls the disconnection a load.
///
/// The active list adds the All / Running / Unread chips and every project's
/// launches leading Today. It leaves out the sessions inside an archive's Undo
/// window and those a launch still holds.
///
/// While older sessions follow, a loader row ends the list, and rows built
/// within reach of the end ask for the next page, which lands above it.
///
/// The rows' actions run on one [SessionActionsCubit] over the list's window,
/// built only once a swipe or menu needs it.
class const AllSessionsList({
  super.key,
  required final AllSessionsRowOpenedCallback onSessionTap,
  required final SessionListActionDispatcher actionDispatcher,
  required final SessionActionsCubitFactory createActions,

  /// The session a content pane beside the list shows, highlighted.
  required final String? selectedSessionId,
  required final AllSessionsDisconnectedBuilder disconnectedBuilder,

  /// Whether a failed project load shows its failure page here. False where a
  /// pane beside the list shows it already, as the desktop home does, so the
  /// list is left blank rather than repeating it.
  required final bool showsLoadFailure,

  /// False where a command palette beside the list searches sessions already.
  required final bool showsSearchField,

  /// Shown once the projects have loaded, when there are no sessions.
  required final Widget emptyState,

  /// Heads the list under its search field, such as the sidebar's project
  /// switcher (D4), whether or not there are sessions.
  required final Widget? header,

  /// Extra room under the last row, for a button floating over the list's
  /// end, such as the phone home's New session.
  required final double endClearance,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (context) => createActions(window: context.read<SessionWindowService>()),
    child: _content(context: context),
  );

  Widget _content({required BuildContext context}) => switch (context.watch<ProjectListCubit>().state) {
    ProjectListFailed() when !showsLoadFailure => const SliverToBoxAdapter(),
    ProjectListFailed(:final reason) => SliverFillRemaining(
      hasScrollBody: false,
      child: RemoteFailureView(
        reason: reason,
        title: context.loc.projectListErrorTitle,
        retryLabel: context.loc.projectListRetry,
        onRetry: () => context.read<ProjectListCubit>().retryLoadProjects(),
      ),
    ),
    final ProjectListBridgeDisconnected disconnected =>
      disconnectedBuilder(context: context, state: disconnected) ??
          _sessions(context: context, awaitingConnection: true),
    ProjectListLoading() || ProjectListLoaded() => _sessions(context: context, awaitingConnection: false),
  };

  /// The same subtree whether it waits on the computer or on its projects, so
  /// one loading skeleton stays from the one to the other.
  Widget _sessions({required BuildContext context, required bool awaitingConnection}) =>
      switch (context.read<AllSessionsCubit>().mode) {
        AllSessionsMode.active => _ActiveSessions(list: this, awaitingConnection: awaitingConnection),
        AllSessionsMode.archived => _Sessions(
          list: this,
          awaitingConnection: awaitingConnection,
          launchRows: const {},
          hiddenSessionIds: const {},
        ),
      };
}

class const _ActiveSessions({
  required final AllSessionsList list,
  required final bool awaitingConnection,
}) extends StatefulWidget {
  @override
  State<_ActiveSessions> createState() => _ActiveSessionsState();
}

class _ActiveSessionsState() extends State<_ActiveSessions> {
  Set<String> _hiddenSessionIds = const {};

  @override
  Widget build(BuildContext context) => ProjectLaunchRowsBuilder(
    initialRows: const {},
    builder: ({required context, required launchRows}) {
      final archiving = context.select((PendingSessionArchiveCubit cubit) => cubit.state.hiddenIds);
      final drawsLaunches = context.select((AllSessionsCubit cubit) => _drawsLaunches(state: cubit.state));
      final hidden = {
        ...archiving,
        ..._launchHeldSessionIds(launchRows: launchRows, drawsLaunches: drawsLaunches),
      };
      if (!setEquals(hidden, _hiddenSessionIds)) {
        _hiddenSessionIds = hidden;
        final sessions = context.read<AllSessionsCubit>();
        // Not during a build. Until the cubit follows, the rows below leave
        // these sessions out themselves; its counts follow a frame later.
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) sessions.setHiddenSessionIds(sessionIds: hidden);
        });
      }
      return _Sessions(
        list: widget.list,
        awaitingConnection: widget.awaitingConnection,
        launchRows: launchRows,
        hiddenSessionIds: archiving,
      );
    },
  );
}

/// Whether the list draws launching rows. A launching row has no title to
/// match, and is neither running nor unread yet, so a search or a chip hides
/// it.
bool _drawsLaunches({required AllSessionsState state}) =>
    state.query.trim().isEmpty && state.quickFilter == SessionListQuickFilter.all;

/// The sessions [launchRows] leave out of the list. With no launching rows
/// drawn, a session its launch has named shows as an ordinary row instead, so
/// a created session never leaves a list it belongs to; only a session that
/// may belong to a launch still waiting for its session stays out.
Set<String> _launchHeldSessionIds({required Map<String, LaunchRows> launchRows, required bool drawsLaunches}) => {
  for (final rows in launchRows.values)
    if (drawsLaunches)
      ...rows.heldSessionIds
    else
      ...rows.heldSessionIds.difference({for (final launch in rows.named.values) launch.sessionId}),
};

/// One item of the list: a session, a launch leading Today, or the loader
/// row at the end.
sealed class const _Item();

/// An item listed under a date heading.
sealed class const _HeadedItem() extends _Item;

final class const _SessionItem({required final AllSessionsRow row, required final String heading}) extends _HeadedItem;

final class const _LaunchItem({required final LaunchingSession launch}) extends _HeadedItem;

/// The row after the rows while more sessions follow, asking for them.
final class const _LoaderItem({required final SessionWindowLoadMore status}) extends _Item;

class const _Sessions({
  required final AllSessionsList list,

  /// Whether the list waits on a computer about to connect: a load, though
  /// nothing loads yet.
  required final bool awaitingConnection,
  required final Map<String, LaunchRows> launchRows,

  /// The sessions hidden besides those [launchRows] hold, which the rows of
  /// each state leave out by that state's own search and chip.
  required final Set<String> hiddenSessionIds,
}) extends StatefulWidget {
  @override
  State<_Sessions> createState() => _SessionsState();
}

class _SessionsState() extends State<_Sessions> with TickerProviderStateMixin {
  /// The hand-off from the loading skeleton to the first rows or the empty
  /// state: they fade in where the skeleton stood while it fades itself out
  /// over them, and the room no sessions take folds away. It runs backwards
  /// as a load replaces what the list shows, such as a computer switch's: it
  /// stays, fading out, as the skeleton fades in over it from where it will
  /// stand and the folded room opens. Complete at rest, so later updates show
  /// as they always do.
  late final AnimationController _handOff = AnimationController(
    vsync: this,
    duration: transcriptMotionDuration,
    value: 1,
  );
  // Backwards too it slows into rest instead of stopping at full speed.
  late final CurvedAnimation _contentOpacity = CurvedAnimation(
    parent: _handOff,
    curve: transcriptMotionCurve,
    reverseCurve: transcriptMotionCurve.flipped,
  );
  late final Animation<double> _skeletonArrival = ReverseAnimation(_contentOpacity);

  /// The chips' own fade in over their pills as they take over from them
  /// during a load: from where the hand-off stands as a load that has their
  /// counts starts replacing the rows, as a filter tapped meanwhile's, or from
  /// nothing as their counts arrive.
  late final AnimationController _chipsIn = AnimationController(
    vsync: this,
    duration: transcriptMotionDuration,
    value: 1,
  );
  late final CurvedAnimation _chipsOpacity = CurvedAnimation(parent: _chipsIn, curve: transcriptMotionCurve);

  /// Keeps the one skeleton, with its appearance delay and sheen, as it moves
  /// from its own place onto the content that replaces it.
  final GlobalKey _skeletonKey = GlobalKey(debugLabel: "all-sessions-skeleton");
  final SessionListHeadingCache<AllSessionsRow> _headings = SessionListHeadingCache();
  bool _wasLoading = false;

  /// Counts the content's fades in, so the rows of each start as a list of
  /// their own instead of moving in among the rows a load replaced.
  int _contentFades = 0;

  /// What the list last showed when not loading, kept through a load that
  /// replaces it.
  AllSessionsState? _lastShown;

  /// Whether what a load replaces still shows, fading out.
  bool get _replacing => _handOff.status == AnimationStatus.reverse;

  /// A skeleton waits before it shows, so a fast load never flashes it, but
  /// not over what it replaces, which leaves nothing blank to hide.
  Duration get _skeletonAppearDelay => _lastShown == null ? PregoShimmer.defaultAppearDelay : Duration.zero;

  /// Whether the loading skeleton stands under the Retry row: it leaves from
  /// under that row while the row is still listed.
  bool _skeletonUnderFailure = false;

  /// Whether the Retry row is on screen: while the sessions fail, and folding
  /// away where it stood once they no longer do.
  bool _failureRowShown = false;

  /// Whether the last frame listed sessions, and whether the search field and
  /// chips now fold away, as the list emptied at rest.
  bool _hadSessions = false;
  bool _roomFolding = false;

  /// Whether pills held the chips' places on the last frame.
  bool _heldChips = false;

  /// Whether the last frame showed the empty state, and whether it now fades
  /// out where it stood, as it stopped applying at rest.
  bool _showedEmptyState = false;
  bool _emptyStateLeaving = false;

  /// The note under the rows on the last frame, and whether it now fades out
  /// where it stood, as it stopped applying at rest.
  String? _note;
  bool _noteLeaving = false;

  /// The pinned rows' drag and drop, which places a dragged row ahead of the
  /// sessions' order. A held row scrolls the list as it meets the held
  /// Pinned heading.
  late final PinnedRowDragTracker _dragTracker = PinnedRowDragTracker(
    heldOverTop: () => switch (_heldHeading()) {
      (:final origin, :final height, coveredTop: _)? => origin.dy + height,
      null => null,
    },
  );

  /// Whether a touch list shows its pinned rows' handles, reordering them.
  bool _editingPinned = false;

  /// While editing, Pinned's heading, with Done, stays under the list's top
  /// as its pinned rows scroll on beneath it: a copy over the list takes
  /// over from the heading as it scrolls under the top, so nothing in the
  /// list moves, and fades out once editing ends.
  /// The list's own Pinned heading while the list lays it out.
  BuildContext? _pinnedHeading;
  final OverlayPortalController _heldHeadingPortal = OverlayPortalController()..show();
  late final AnimationController _heldFade = AnimationController(vsync: this, duration: transcriptMotionDuration);
  late final CurvedAnimation _heldOpacity = CurvedAnimation(
    parent: _heldFade,
    curve: transcriptMotionCurve,
    reverseCurve: transcriptMotionCurve.flipped,
  );
  ScrollableState? _scrollable;

  /// A finger scrolling the list from the held heading, which takes every
  /// touch on it so none reaches a handle beneath.
  Drag? _heldHeadingDrag;

  @override
  void initState() {
    super.initState();
    // The faded skeleton or pills leave the tree.
    void rebuildOnEnd(AnimationStatus status) {
      if (status.isCompleted) setState(() {});
    }

    _handOff.addStatusListener(rebuildOnEnd);
    _chipsIn.addStatusListener(rebuildOnEnd);
    _dragTracker.addListener(_onDragTracker);
  }

  void _onDragTracker() => setState(() {});

  /// Where the held Pinned heading stands, globally, and the top of the
  /// list's uncovered part, above which it is cut off: at that top once its
  /// own heading scrolls under it, pushed up by the last pinned row, and
  /// nowhere while its heading shows or the pinned rows have scrolled away.
  /// Read as it paints, once the list has laid out.
  ({Offset origin, double height, double coveredTop})? _heldHeading() {
    final scrollable = _scrollable;
    if (_heldFade.isDismissed || scrollable == null || !scrollable.mounted) return null;
    final RenderBox viewport;
    switch (scrollable.context.findRenderObject()) {
      case final RenderBox box when box.attached && box.hasSize:
        viewport = box;
      case _:
        return null;
    }
    final viewportOrigin = viewport.localToGlobal(Offset.zero);
    final coveredTop = pinnedListUncoveredTop(listContext: scrollable.context, viewportTop: viewportOrigin.dy);
    if (_pinnedHeading?.findRenderObject() case final RenderBox heading
        when heading.attached && heading.hasSize && heading.localToGlobal(Offset.zero).dy >= coveredTop) {
      return null;
    }
    final pinnedBottom = _dragTracker.pinnedBottom();
    if (pinnedBottom == null) return null;
    final height = SessionListHeadingSkeleton.heightOf(context: context, isFirst: true);
    return (
      origin: Offset(viewportOrigin.dx, math.min(coveredTop, pinnedBottom - height)),
      height: height,
      coveredTop: coveredTop,
    );
  }

  /// Fades the content in where the skeleton stands, timed from the next
  /// frame: this one mounts the content and can be slow enough to use up the
  /// whole fade.
  void _fadeContentIn() {
    _contentFades++;
    _handOff.value = 0;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _handOff.forward();
    });
  }

  @override
  void dispose() {
    _dragTracker
      ..removeListener(_onDragTracker)
      ..dispose();
    _heldOpacity.dispose();
    _heldFade.dispose();
    _contentOpacity.dispose();
    _handOff.dispose();
    _chipsOpacity.dispose();
    _chipsIn.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final _Sessions(:list, :awaitingConnection, :launchRows, :hiddenSessionIds) = widget;
    final loc = context.loc;
    final prego = context.prego;
    final cubit = context.read<AllSessionsCubit>();
    final current = context.watch<AllSessionsCubit>().state;
    final now = DateTime.now();
    // The list's bottom breathing room collapses with its last row, which
    // rests above the home indicator and anything floating there.
    final endPadding = 8 + MediaQuery.paddingOf(context).bottom + list.endClearance;
    List<LaunchingSession> launchesOf(AllSessionsState state) => !_drawsLaunches(state: state)
        ? const <LaunchingSession>[]
        : [
            for (final MapEntry(key: projectId, value: rows) in launchRows.entries)
              if (state.projectId == null || state.projectId == projectId) ...rows.placeholders,
          ];
    // ignore: no_slop_linter/avoid_interaction_mode_reads, pending: variant
    final pointer = PregoInteractionScope.of(context) == PregoInteractionMode.pointer;
    List<SessionListEntry<_Item>> entriesOf(AllSessionsState state) {
      final headings = _headings.headingsOf(
        rows: state.rows,
        now: now,
        loc: loc,
        // Only the archived mode lists archived rows, and it sorts them by
        // archive time alone, running or not.
        headingOf: (row) => sessionListHeading(
          timestamp: row.session.time?.archived ?? row.session.time?.updated,
          isRunning: row.isRunning && row.session.time?.archived == null,
          pinned: row.session.pinned,
          now: now,
          loc: loc,
        ),
      );
      final hidden = {
        ...hiddenSessionIds,
        ..._launchHeldSessionIds(
          launchRows: launchRows,
          drawsLaunches: _drawsLaunches(state: state),
        ),
      };
      // Only a still-unarchived session hides, as on every list.
      final sessions = [
        for (final (index, row) in state.rows.indexed)
          if (row.session.time?.archived != null || !hidden.contains(row.session.id))
            _SessionItem(row: row, heading: headings[index]),
      ];
      // Pinned rows lead the list, so launches lead Today right below them.
      final pinnedCount = sessions.takeWhile((item) => item.row.session.pinned).length;
      final pinned = sessions.take(pinnedCount).toList();
      if (identical(state, current)) {
        _dragTracker.showPinned(sessionIds: [for (final item in pinned) item.row.session.id]);
      }
      // A dragged row stands where it was dragged until the rows show it there.
      if (_dragTracker.place case (:final sessionId, :final afterSessionId)?) {
        final at = pinned.indexWhere((item) => item.row.session.id == sessionId);
        final anchor = pinned.indexWhere((item) => item.row.session.id == afterSessionId);
        if (at >= 0 && (afterSessionId == null || anchor >= 0)) {
          final dragged = pinned.removeAt(at);
          pinned.insert(afterSessionId == null ? 0 : (anchor > at ? anchor : anchor + 1), dragged);
        }
      }
      return groupUnderHeadings<_HeadedItem>(
        items: [
          ...pinned,
          for (final launch in launchesOf(state)) _LaunchItem(launch: launch),
          ...sessions.skip(pinnedCount),
        ],
        headingOf: (item) => switch (item) {
          // A launch is the newest running thing, so it leads Today.
          _LaunchItem() => sessionDateLabel(date: now, now: now, loc: loc),
          _SessionItem(:final heading) => heading,
        },
      );
    }

    final currentEntries = entriesOf(current);
    final currentlyLoading = (awaitingConnection || current.isLoading) && currentEntries.isEmpty;
    final loadStarts = !_wasLoading && currentlyLoading;
    final replaceStarts = loadStarts && _lastShown != null && !context.isReducedMotion;
    if (_wasLoading && !currentlyLoading && !context.isReducedMotion) {
      // Rows still fading out finish first, so the content follows the
      // skeleton they leave.
      if (!_replacing) _fadeContentIn();
    } else if (replaceStarts) {
      // The rows glide to the top as they fade, where the skeleton they
      // leave stands with nothing to scroll.
      final position = Scrollable.maybeOf(context)?.position;
      if (position != null && position.pixels > 0) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) {
            unawaited(position.animateTo(0, duration: transcriptMotionDuration, curve: transcriptMotionCurve));
          }
        });
      }
      unawaited(
        _handOff.reverse().then((_) {
          if (!mounted) return;
          // Its Retry row faded out with the rest, leaving none to fold, and
          // so did an empty state or note fading out where it stood.
          _failureRowShown = false;
          _emptyStateLeaving = false;
          _noteLeaving = false;
          // Back at rest as the load goes on, or on to the content that
          // ended it while the rows faded out.
          if (_wasLoading) {
            _handOff.value = 1;
          } else {
            setState(_fadeContentIn);
          }
        }),
      );
    }
    _wasLoading = currentlyLoading;
    if (currentlyLoading) _skeletonUnderFailure = current.failure != null;
    final state = (_replacing ? _lastShown : null) ?? current;
    final entries = identical(state, current) ? currentEntries : entriesOf(state);
    final shownBefore = _lastShown != null;
    if (!currentlyLoading && !_replacing) _lastShown = current;
    final searching = state.query.trim().isNotEmpty;
    // A launching row counts, so the search field and chips are already in
    // place when a first session takes its row. Until the bridge answers a
    // new key, such as a cleared search, the counts are the previous key's,
    // so the list keeps what it showed rather than folding the room away.
    final hasSessions =
        (state.awaitingAnswer && _hadSessions) || state.counts.all > 0 || launchesOf(state).isNotEmpty || searching;
    final isLoading = awaitingConnection || state.isLoading;
    final loading = isLoading && entries.isEmpty;
    final isActive = cubit.mode == AllSessionsMode.active;
    // Searched or narrowed to running or unread rows, the pinned rows shown
    // are too few to place one among.
    final reorders = isActive && !searching && state.quickFilter == SessionListQuickFilter.all;
    final pinnedShown = entries
        .where(
          (entry) => switch (entry) {
            SessionListItemEntry(item: _SessionItem(:final row)) => row.session.pinned,
            _ => false,
          },
        )
        .length;
    // Reordering ends where it stops applying, and as the list's screen is
    // left.
    if (pointer || !reorders || pinnedShown < 2 || !(ModalRoute.isCurrentOf(context) ?? true)) {
      _editingPinned = false;
    }
    // The skeleton fades out where it stood, or in where it will stand:
    // hanging from the Retry row it stands under, else from the room above
    // that row. At most one place holds it.
    final handingOff = !loading && !_handOff.isCompleted;
    // Resting on what it already showed, the list eases in what arrives by
    // itself, rather than at once as on its first frame or with a hand-off.
    final atRest = shownBefore && !loading && !handingOff;
    final heldUnderFailure = handingOff && state.failure != null && _skeletonUnderFailure;
    final heldAboveFailure = handingOff && !heldUnderFailure;
    final motion = context.isReducedMotion ? Duration.zero : transcriptMotionDuration;
    _scrollable = Scrollable.maybeOf(context);
    _heldFade.duration = motion;
    if (_editingPinned && !_heldFade.isForwardOrCompleted) {
      _heldFade.forward();
    } else if (!_editingPinned && _heldFade.isForwardOrCompleted) {
      _heldFade.reverse();
    }
    // Pinned's Edit, or Done, on a touch list with rows to reorder.
    final pinnedAction = !pointer && reorders && pinnedShown >= 2
        ? (
            label: _editingPinned ? loc.sessionListPinnedEditDone : loc.sessionListPinnedEdit,
            onTap: () => setState(() => _editingPinned = !_editingPinned),
          )
        : null;
    // Rows narrowed to a new search or chip may still be joined by the
    // bridge's answer, so their emptiness says nothing yet.
    final settled = !isLoading && !state.awaitingAnswer && state.failure == null && entries.isEmpty;
    final note = switch (settled) {
      false => null,
      true when searching => loc.listSearchNoMatches,
      // Unsearched, All can only be empty while its last session hides.
      true when state.counts.all > 0 && state.quickFilter != SessionListQuickFilter.all => loc.sessionListFilterEmpty,
      true => null,
    };
    final emptyStateApplies = settled && !hasSessions;
    // Once it stops applying at rest, the empty state or a note fades out
    // where it stands, and what takes its place waits for it: the rows, a
    // Retry row, the search field and chips the empty state folded away, and
    // the note or empty state that follows the other. A load that starts
    // meanwhile fades it out with the rest of the list.
    _emptyStateLeaving =
        !context.isReducedMotion &&
        (_emptyStateLeaving ? !emptyStateApplies || _replacing : _showedEmptyState && !emptyStateApplies && atRest);
    _noteLeaving =
        !context.isReducedMotion &&
        (_noteLeaving ? note == null || _replacing : _note != null && note == null && atRest);
    final waiting = _emptyStateLeaving || _noteLeaving;
    final emptyStateShown = emptyStateApplies && !waiting;
    _showedEmptyState = emptyStateShown;
    final shownNote = _noteLeaving ? _note : (waiting ? null : note);
    _note = shownNote;
    final shownEntries = waiting
        ? const <SessionListEntry<_Item>>[]
        : [
            ...entries,
            if ((state.loadMore, entries.isNotEmpty) case (final status?, true))
              SessionListItemEntry<_Item>(item: _LoaderItem(status: status)),
          ];
    final sessionsShown = waiting ? _hadSessions : hasSessions;
    // The search field shows from a load's first frame, so nothing under it
    // moves when the rows arrive. A load that ends with nothing to search
    // folds it and the chips' room away as the empty state fades in, and so
    // does a list that empties at rest.
    _roomFolding = !sessionsShown && atRest && !context.isReducedMotion && (_roomFolding || _hadSessions);
    _hadSessions = sessionsShown;
    final roomShown = sessionsShown || _roomFolding;
    final searchShown = roomShown || loading || handingOff;
    final roomFolds = handingOff && !sessionsShown;
    // The chips show counts, so until a load has some, a skeleton pill holds
    // each chip's place, as the load first finds them. Through the hand-off
    // it fades out where it stands as the chip fades in over it, one that
    // never showed staying hidden; chips that showed their counts through
    // the load stay as they are. So do chips a load already has counts for
    // as it starts, and those of a filter tapped as it starts, which changes
    // none of them, as when a filter tapped while a project loads leaves no
    // rows: they show the tapped filter at once. Chips that take over from
    // their pills while a load runs, as their counts arrive, or still fading
    // in as one starts, fade in by themselves from where they stood.
    final filterTapped = (_lastShown?.quickFilter ?? current.quickFilter) != current.quickFilter;
    final bool chipsHeld;
    if (loadStarts) {
      chipsHeld = current.counts.all == 0 && !filterTapped;
    } else if (loading) {
      chipsHeld = _heldChips && state.counts.all == 0;
    } else {
      chipsHeld = handingOff && _heldChips;
    }
    final chipsShown = loading ? !chipsHeld : roomShown;
    if (_heldChips && !chipsHeld && (loading || replaceStarts) && !context.isReducedMotion) {
      _chipsIn
        ..value = replaceStarts ? _handOff.value : 0
        ..forward();
    }
    _heldChips = chipsHeld;
    // Chips fading out with the rows a load replaces show what those rows did.
    final chipsReplaced = _replacing && chipsHeld;
    final chipsState = chipsReplaced ? state : current;
    final chipsArriving = _chipsIn.isAnimating;
    Widget folding({required Widget child}) => TweenAnimationBuilder<double>(
      // Its start is read once, when it first builds: arriving at rest, it
      // opens, as it folds away when the list empties at rest.
      tween: Tween(begin: atRest ? 0 : 1, end: _roomFolding ? 0 : 1),
      duration: motion,
      curve: transcriptMotionCurve,
      onEnd: () {
        if (_roomFolding) setState(() => _roomFolding = false);
      },
      builder: (_, open, child) => ListenableBuilder(
        listenable: _contentOpacity,
        // The fade's ease-out, run backwards: an ease-in fold, as a transcript row's.
        builder: (_, child) {
          final size = (roomFolds ? 1 - _contentOpacity.value : 1.0) * open;
          return _sized(
            size: size,
            child: Opacity(opacity: size, child: child),
          );
        },
        child: child,
      ),
      child: child,
    );
    // Once the sessions no longer fail, the Retry row folds away where it
    // stood.
    final failing = state.failure != null;
    _failureRowShown = (failing && !waiting) || (_failureRowShown && !failing && !context.isReducedMotion);
    final searchField = ListSearchField(
      query: state.query,
      hintText: loc.sessionListSearchHint,
      autofocus: false,
      padding: EdgeInsets.zero,
      onChanged: (query) => cubit.setQuery(query: query),
    );
    String chipLabel({required SessionListQuickFilter filter, required SessionListChipCounts counts}) =>
        switch (filter) {
          SessionListQuickFilter.all => loc.sessionListFilterAll(counts.all),
          SessionListQuickFilter.running => loc.sessionListFilterRunning(counts.running),
          SessionListQuickFilter.unread => loc.sessionListFilterUnread(counts.unread),
        };
    Widget chip({required SessionListQuickFilter filter, required Key? key, required SessionListChipCounts counts}) =>
        Semantics(
          toggled: chipsState.quickFilter == filter,
          child: pointer
              ? _PointerFilterChip(
                  key: key,
                  label: chipLabel(filter: filter, counts: counts),
                  selected: chipsState.quickFilter == filter,
                  onPressed: () => cubit.setQuickFilter(filter: filter),
                )
              : PregoButtonsSolid(
                  key: key,
                  label: chipLabel(filter: filter, counts: counts),
                  hierarchy: chipsState.quickFilter == filter
                      ? PregoButtonsSolidHierarchy.primaryAlt
                      : PregoButtonsSolidHierarchy.secondary,
                  size: PregoButtonsSolidSize.sm,
                  onPressed: () => cubit.setQuickFilter(filter: filter),
                ),
        );
    Widget chips({required Widget Function(SessionListQuickFilter filter) each}) => Padding(
      padding: pointer
          ? const EdgeInsetsDirectional.fromSTEB(6, PregoSpacing.xs, 6, 0)
          : const EdgeInsetsDirectional.fromSTEB(16, 12, 16, 0),
      child: Wrap(
        spacing: pointer ? PregoSpacing.xxs : PregoSpacing.md,
        runSpacing: pointer ? PregoSpacing.xxs : PregoSpacing.md,
        children: [for (final filter in SessionListQuickFilter.values) each(filter)],
      ),
    );
    // The empty state or a note, arriving or leaving at rest, fading by itself:
    // in once what leaves above it has gone, so only where it will stand.
    Widget fadingInPlace({required bool leaving, required VoidCallback onLeft, required Widget child}) =>
        TweenAnimationBuilder<double>(
          tween: Tween(begin: atRest ? 0 : 1, end: leaving ? 0 : 1),
          duration: leaving || context.isReducedMotion ? motion : _arrivalDuration,
          curve: leaving ? transcriptMotionCurve : _arrivalCurve,
          onEnd: () {
            // One a load replaces fades out with the rest.
            if (leaving && !_replacing) setState(onLeft);
          },
          builder: (_, opacity, child) => Opacity(opacity: opacity, child: child),
          child: child,
        );

    return SliverMainAxisGroup(
      slivers: [
        if (!pointer && isActive)
          SliverToBoxAdapter(
            key: const ValueKey("all-sessions-held-heading"),
            child: OverlayPortal(
              controller: _heldHeadingPortal,
              overlayChildBuilder: (_) => FloatAt(
                origin: () => _heldHeading()?.origin,
                repaint: Listenable.merge([?_scrollable?.position, _heldFade, _dragTracker, _dragTracker.liftedTop]),
                // ponytail: a phone list spans the screen.
                width: MediaQuery.sizeOf(context).width,
                interactive: true,
                clipAbove: () => _heldHeading()?.coveredTop ?? double.negativeInfinity,
                // Only Done takes a tap; a drag scrolls the list beneath, as
                // from any row.
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onVerticalDragStart: (details) => _heldHeadingDrag = _scrollable?.position.drag(
                    details,
                    () => _heldHeadingDrag = null,
                  ),
                  onVerticalDragUpdate: (details) => _heldHeadingDrag?.update(details),
                  onVerticalDragEnd: (details) => _heldHeadingDrag?.end(details),
                  onVerticalDragCancel: () => _heldHeadingDrag?.cancel(),
                  child: FadeTransition(
                    opacity: _heldOpacity,
                    child: ColoredBox(
                      color: Theme.of(context).scaffoldBackgroundColor,
                      child: SessionListHeading(
                        heading: loc.sessionListPinned,
                        isFirst: true,
                        action: pinnedAction,
                        accent: null,
                      ),
                    ),
                  ),
                ),
              ),
              child: const SizedBox.shrink(),
            ),
          ),
        // Keyed, so the header keeps its state as the boxes around it come and go.
        if (searchShown && list.showsSearchField)
          SliverToBoxAdapter(
            key: const ValueKey("all-sessions-search"),
            child: _holding(
              // The archived list's last box above the Retry row: only the
              // active list has a header.
              skeleton: heldAboveFailure && !isActive,
              child: folding(
                child: Padding(padding: _searchFieldPadding, child: searchField),
              ),
            ),
          ),
        if (list.header case final header?)
          SliverToBoxAdapter(key: const ValueKey("all-sessions-header"), child: header),
        if (isActive && (chipsShown || chipsHeld))
          SliverToBoxAdapter(
            key: const ValueKey("all-sessions-chips"),
            child: _holding(
              // The active list's last box above the Retry row.
              skeleton: heldAboveFailure,
              child: folding(
                // The arriving counts can wrap the chips onto another line;
                // the room eases to it rather than snapping what is below.
                child: _easedSize(
                  context: context,
                  child: SizedBox(
                    width: double.infinity,
                    child: Stack(
                      fit: StackFit.passthrough,
                      children: [
                        if (chipsShown)
                          FadeTransition(
                            key: const ValueKey("content"),
                            opacity: chipsArriving
                                ? _chipsOpacity
                                : chipsHeld
                                ? _contentOpacity
                                : kAlwaysCompleteAnimation,
                            child: IgnorePointer(
                              ignoring: chipsReplaced,
                              child: chips(
                                each: (filter) => chip(
                                  filter: filter,
                                  key: Key("session-list-filter-${filter.name}"),
                                  counts: chipsState.counts,
                                ),
                              ),
                            ),
                          ),
                        // Held at the loading counts, so the pills fade out
                        // where they stood, or in with the list's skeleton.
                        if (chipsHeld || chipsArriving)
                          IgnorePointer(
                            key: const ValueKey("skeleton"),
                            child: FadeTransition(
                              opacity: chipsReplaced ? _skeletonArrival : kAlwaysCompleteAnimation,
                              child: PregoShimmer(
                                leaving: chipsArriving || (!loading && !_replacing),
                                appearDelay: _skeletonAppearDelay,
                                child: chips(
                                  each: (filter) => _barOver(
                                    shape: chip(filter: filter, key: null, counts: _noCounts),
                                  ),
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        if (_failureRowShown)
          SliverToBoxAdapter(
            key: const ValueKey("all-sessions-failure"),
            child: _holding(
              skeleton: heldUnderFailure,
              // Shown as soon as the sessions fail. Read once, when it first
              // builds: one failing while the skeleton shows opens over it,
              // easing it down, as one failing at rest opens over the rows,
              // while one arriving with the hand-off only fades in alongside
              // the first rows, so nothing moves under them.
              child: TweenAnimationBuilder<double>(
                tween: Tween(begin: loading || atRest ? 0 : 1, end: failing ? 1 : 0),
                duration: motion,
                curve: transcriptMotionCurve,
                onEnd: () {
                  if (!failing) setState(() => _failureRowShown = false);
                },
                builder: (_, size, child) => _sized(size: size, child: child),
                child: TweenAnimationBuilder<double>(
                  tween: Tween(begin: 0, end: failing ? 1 : 0),
                  duration: motion,
                  curve: transcriptMotionCurve,
                  builder: (_, opacity, child) => Opacity(
                    opacity: opacity,
                    // It fades out with the rows a load replaces.
                    child: IgnorePointer(
                      ignoring: _replacing,
                      child: FadeTransition(
                        opacity: _replacing ? _contentOpacity : kAlwaysCompleteAnimation,
                        child: child,
                      ),
                    ),
                  ),
                  child: Padding(
                    padding: const EdgeInsetsDirectional.fromSTEB(16, 12, 16, 0),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            loc.allSessionsFailed,
                            style: prego.textTheme.textSm.regular.copyWith(color: prego.colors.textSecondary),
                          ),
                        ),
                        PregoButtonsSolid(
                          label: loc.sessionListRetry,
                          hierarchy: PregoButtonsSolidHierarchy.secondary,
                          size: PregoButtonsSolidSize.sm,
                          onPressed: () => unawaited(cubit.retry()),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        if (loading)
          // Only the room left in the viewport, cut off at its bottom edge, so
          // a loading list has nothing to scroll and its scroll range does not
          // shrink as the rows arrive.
          SliverLayoutBuilder(
            builder: (context, constraints) => SliverToBoxAdapter(
              child: SizedBox(
                height: math.max(0, constraints.viewportMainAxisExtent - constraints.precedingScrollExtent),
                child: ClipRect(
                  child: OverflowBox(
                    alignment: Alignment.topCenter,
                    maxHeight: double.infinity,
                    child: _skeleton(context: context, leaving: false),
                  ),
                ),
              ),
            ),
          )
        else
          // Mounted with the first rows at full size, which fade in with the
          // hand-off. It stays mounted when the list becomes empty, giving the
          // final removed row time to close before the empty state settles in.
          SliverFadeTransition(
            key: ValueKey(_contentFades),
            opacity: _contentOpacity,
            sliver: PregoAnimatedSliverList<SessionListEntry<_Item>>(
              items: shownEntries,
              // Pinned rows slide as the user drags one among them, or as
              // another surface reorders them.
              slidesWhenMoved: (entry) => switch (entry) {
                SessionListItemEntry(item: _SessionItem(:final row)) => row.session.pinned,
                _ => false,
              },
              slidesBehind: (_) => false,
              itemKey: (entry) => switch (entry) {
                final SessionListHeadingEntry<_Item> heading => heading.key,
                SessionListItemEntry(item: _LaunchItem(:final launch)) => ValueKey<Object>(launch.launchId),
                SessionListItemEntry(item: _LoaderItem()) => const ValueKey<Object>("all-sessions-loader"),
                // A session that took a launch's place keeps that row's key.
                // A recurring task's row keeps its key as a new run takes it
                // over, so it updates in place.
                SessionListItemEntry(item: _SessionItem(:final row)) => ValueKey<Object>(
                  launchRows[row.project.id]?.rowKeys[row.session.id] ??
                      switch (row.taskFold) {
                        AllSessionsTaskFold(:final taskId) => ("recurring-task", taskId),
                        null => (row.project.id, row.session.id),
                      },
                ),
              },
              itemBuilder: (_, index, entry) {
                // Rows built near the end ask for the next page before it
                // shows; a failed one waits for its Retry.
                if (state.loadMore == SessionWindowLoadMore.idle &&
                    !_replacing &&
                    index >= shownEntries.length - _loadMoreReach) {
                  unawaited(cubit.loadMore());
                }
                final bottomPadding = index == shownEntries.length - 1 ? endPadding : 0.0;
                return switch (entry) {
                  SessionListHeadingEntry(:final heading)
                      when index + 1 < shownEntries.length &&
                          switch (shownEntries[index + 1]) {
                            SessionListItemEntry(item: _SessionItem(:final row)) => row.session.pinned,
                            _ => false,
                          } =>
                    _LaidOut(
                      onChanged: (heading) => _pinnedHeading = heading,
                      child: SessionListHeading(
                        heading: heading,
                        isFirst: index == 0,
                        action: pinnedAction,
                        accent: null,
                      ),
                    ),
                  SessionListHeadingEntry(:final heading) => SessionListHeading(
                    heading: heading,
                    isFirst: index == 0,
                    action: null,
                    accent: null,
                  ),
                  SessionListItemEntry(item: _LaunchItem(:final launch)) => IgnorePointer(
                    ignoring: _replacing,
                    child: _launchRowSettling(
                      context: context,
                      launching: true,
                      child: Padding(
                        padding: EdgeInsetsDirectional.only(bottom: bottomPadding),
                        child: PendingSessionLaunchTile(launch: launch),
                      ),
                    ),
                  ),
                  SessionListItemEntry(item: _SessionItem(:final row)) => _sessionRow(
                    context: context,
                    row: row,
                    bottomPadding: bottomPadding,
                    tookLaunchRow: launchRows[row.project.id]?.rowKeys.containsKey(row.session.id) ?? false,
                    reorders: reorders && row.session.pinned,
                    pointer: pointer,
                    // Across every project each row names its own, a "No project"
                    // session's as "No project", as its session header does.
                    labelsProject: state.projectId == null,
                  ),
                  SessionListItemEntry(item: _LoaderItem(:final status)) => IgnorePointer(
                    ignoring: _replacing,
                    child: _loaderRow(context: context, status: status, bottomPadding: bottomPadding),
                  ),
                };
              },
            ),
          ),
        if (shownNote != null)
          SliverFadeTransition(
            opacity: _contentOpacity,
            sliver: SliverToBoxAdapter(
              child: fadingInPlace(
                leaving: _noteLeaving,
                onLeft: () {
                  _noteLeaving = false;
                  _note = null;
                },
                child: Padding(
                  padding: const EdgeInsets.all(PregoSpacing.x3l),
                  // A note whose text changes, as a cleared query's, cross-fades
                  // where it stands, easing the room if the two wrap differently.
                  child: _easedSize(
                    context: context,
                    child: AnimatedSwitcher(
                      duration: motion,
                      switchInCurve: transcriptMotionCurve,
                      switchOutCurve: transcriptMotionCurve.flipped,
                      layoutBuilder: (current, previous) => Stack(
                        alignment: Alignment.topCenter,
                        children: [...previous, ?current],
                      ),
                      child: Text(
                        shownNote,
                        key: ValueKey(shownNote),
                        textAlign: TextAlign.center,
                        style: prego.textTheme.textSm.regular.copyWith(color: prego.colors.textTertiary),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        if (emptyStateShown || _emptyStateLeaving)
          SliverFillRemaining(
            hasScrollBody: false,
            child: FadeTransition(
              opacity: _contentOpacity,
              child: fadingInPlace(
                leaving: _emptyStateLeaving,
                onLeft: () => _emptyStateLeaving = false,
                child: list.emptyState,
              ),
            ),
          ),
      ],
    );
  }

  Widget _skeleton({required BuildContext context, required bool leaving}) => FadeTransition(
    opacity: _replacing ? _skeletonArrival : kAlwaysCompleteAnimation,
    child: SessionListSkeleton(key: _skeletonKey, leaving: leaving, appearDelay: _skeletonAppearDelay),
  );

  /// [child], with the skeleton, if it holds the [skeleton], fading out over
  /// what follows, or in over the rows a load replaces, hanging from its
  /// bottom without taking room.
  Widget _holding({required bool skeleton, required Widget child}) => Stack(
    fit: StackFit.passthrough,
    clipBehavior: Clip.none,
    children: [
      child,
      if (skeleton)
        PositionedDirectional(
          bottom: 0,
          start: 0,
          end: 0,
          height: 0,
          child: OverflowBox(
            alignment: Alignment.topCenter,
            maxHeight: double.infinity,
            child: IgnorePointer(
              child: ExcludeSemantics(
                child: _skeleton(context: context, leaving: !_replacing),
              ),
            ),
          ),
        ),
    ],
  );

  /// The row after the rows while more sessions follow: the sparkle while
  /// the next page is on its way or about to be asked for, or Retry once it
  /// failed. Both stand in the same room, so nothing moves as they swap.
  Widget _loaderRow({
    required BuildContext context,
    required SessionWindowLoadMore status,
    required double bottomPadding,
  }) => Padding(
    padding: EdgeInsetsDirectional.only(bottom: bottomPadding),
    child: SizedBox(
      height: _loaderRowHeight,
      child: Center(
        child: AnimatedSwitcher(
          duration: context.isReducedMotion ? Duration.zero : transcriptMotionDuration,
          switchInCurve: transcriptMotionCurve,
          switchOutCurve: transcriptMotionCurve.flipped,
          child: switch (status) {
            SessionWindowLoadMore.failed => PregoButtonsSolid(
              key: const ValueKey("retry"),
              label: context.loc.sessionListRetry,
              hierarchy: PregoButtonsSolidHierarchy.secondary,
              size: PregoButtonsSolidSize.sm,
              onPressed: () => unawaited(context.read<AllSessionsCubit>().loadMore()),
            ),
            SessionWindowLoadMore.idle || SessionWindowLoadMore.loading => Semantics(
              key: const ValueKey("loader"),
              label: context.loc.sessionListLoadingMoreSemantics,
              child: PregoAiLoader(fillMode: .outline, color: context.prego.colors.textSecondary),
            ),
          },
        ),
      ),
    ),
  );

  Widget _sessionRow({
    required BuildContext context,
    required AllSessionsRow row,
    required double bottomPadding,
    required bool tookLaunchRow,
    required bool labelsProject,
    required bool reorders,
    required bool pointer,
  }) {
    final list = widget.list;
    final dispatcher = list.actionDispatcher;
    // Actions run against the list's context, not the row's: a delete
    // unmounts the row before its follow-ups run.
    SessionActionsCubit actions() => context.read<SessionActionsCubit>();
    // A session without a project names none: its row just has no project part.
    final namesProject = labelsProject && row.project.kind != ProjectKind.scratch;
    final tile = SessionTile(
      session: row.session,
      projectLabel: namesProject ? projectDisplayName(loc: context.loc, project: row.project) : null,
      isArchived: row.session.time?.archived != null,
      isRunning: row.isRunning,
      unseen: row.isUnseen,
      selected: list.selectedSessionId == row.session.id,
      awaitingInput: row.isAwaitingInput,
      isRetrying: row.isRetrying,
      isInterrupted: row.isInterrupted,
      backgroundTaskCount: row.backgroundTaskCount,
      sending: row.sending,
      scheduledMark: row.scheduledMark,
      onTap: () => list.onSessionTap(row: row),
      menuEntries: () => dispatcher.sessionMenuEntries(
        context: context,
        actions: actions(),
        session: row.session,
        isRunning: row.isRunning,
        readEntry: SessionReadMenuToggle(unseen: row.isUnseen),
        surfaceEntries: const [],
        archivesAlongside: row.taskFold?.foldedRuns ?? const [],
      ),
      onArchive: () => dispatcher.handleSessionArchive(
        context: context,
        session: row.session,
        isRunning: row.isRunning,
        archivesAlongside: row.taskFold?.foldedRuns ?? const [],
      ),
      onDelete: () => dispatcher.handleSessionDelete(context: context, actions: actions(), session: row.session),
      onToggleUnread: () => dispatcher.handleSessionToggleUnread(
        context: context,
        actions: actions(),
        session: row.session,
        unseen: row.isUnseen,
      ),
    );
    // The list's end room stays below a row, not part of what lifts.
    final placed = Padding(
      padding: EdgeInsetsDirectional.only(bottom: bottomPadding),
      child: reorders
          ? PinnedRowDrag(
              sessionId: row.session.id,
              tracker: _dragTracker,
              editing: _editingPinned,
              onMove: ({required sessionId, required afterSessionId}) =>
                  actions().movePin(sessionId: sessionId, afterSessionId: afterSessionId),
              onMoveRefused: () => PregoPopupAlertPresenter.of(context).show(
                title: context.loc.sessionListPinMoveFailed,
                variant: PregoPopupAlertsNotificationsVariant.error,
              ),
              borderRadius: pointer ? BorderRadius.circular(PregoRadius.sm) : BorderRadius.zero,
              liftedColor: pointer ? context.prego.colors.pointerPanelFill : Theme.of(context).scaffoldBackgroundColor,
              child: tile,
            )
          : tile,
    );
    // A row a load replaces fades out without taking taps.
    return IgnorePointer(
      ignoring: _replacing,
      child: tookLaunchRow ? _launchRowSettling(context: context, launching: false, child: placed) : placed,
    );
  }
}

const EdgeInsetsGeometry _searchFieldPadding = EdgeInsetsDirectional.fromSTEB(16, 8, 16, 0);

/// How many entries from the end a built row asks for the next page: about a
/// screenful or two, so a steady scroll rarely reaches the loader row.
const int _loadMoreReach = 30;

/// Room for the loader row's sparkle or its Retry button.
const double _loaderRowHeight = 56;

/// The empty state or a note arriving at rest first waits out the rows, search
/// field and chips, or Retry row leaving above it, a row's the longest, then
/// fades in.
final Duration _arrivalDuration = pregoAnimatedListItemDuration + transcriptMotionDuration;
final Curve _arrivalCurve = Interval(
  pregoAnimatedListItemDuration.inMicroseconds / _arrivalDuration.inMicroseconds,
  1,
  curve: transcriptMotionCurve,
);

/// [child] at [size] of its height, folded from its bottom: the same widgets
/// at rest and in motion, so it keeps its state, and clipped only while it
/// moves.
Widget _sized({required double size, required Widget? child}) => ClipRect(
  clipBehavior: size < 1 ? Clip.hardEdge : Clip.none,
  child: Align(alignment: AlignmentDirectional.topStart, heightFactor: size, child: child),
);

/// The session list's loading placeholder, shaped like the grouped list it
/// stands for: a date heading over a few rows, in groups of 3, 2 and 4 rows
/// repeated until the screen's height is covered, for the list to cut off at
/// its viewport's bottom edge. The pattern is fixed, so the groups never
/// reshuffle as it rebuilds.
class const SessionListSkeleton({
  super.key,
  required final bool leaving,

  /// See [PregoShimmer.appearDelay].
  required final Duration appearDelay,
}) extends StatelessWidget {
  static const List<int> _groupSizes = [3, 2, 4];

  /// Close to the widths of "Today", "Yesterday" and a weekday.
  static const List<double> _headingWidths = [40, 64, 56];
  static const List<double> _titleWidths = [0.72, 0.5, 0.84, 0.6, 0.44, 0.78, 0.56, 0.66, 0.48];

  /// Close to the widths of project names.
  static const List<double> _detailsWidths = [88, 64, 76];

  @override
  Widget build(BuildContext context) {
    final screenHeight = MediaQuery.sizeOf(context).height;
    final rowHeight = SessionTileSkeleton.heightOf(context: context);
    final children = <Widget>[];
    var height = 0.0;
    var row = 0;
    for (var group = 0; height < screenHeight; group++) {
      final isFirst = group == 0;
      children.add(SessionListHeadingSkeleton(isFirst: isFirst, width: _headingWidths[group % _headingWidths.length]));
      height += SessionListHeadingSkeleton.heightOf(context: context, isFirst: isFirst);
      for (var index = 0; index < _groupSizes[group % _groupSizes.length]; index++, row++) {
        children.add(
          SessionTileSkeleton(
            titleWidthFraction: _titleWidths[row % _titleWidths.length],
            detailsWidth: _detailsWidths[row % _detailsWidths.length],
          ),
        );
        height += rowHeight;
      }
    }
    return PregoShimmer(
      semanticLabel: context.loc.sessionListLoadingSemantics,
      leaving: leaving,
      appearDelay: appearDelay,
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: children),
    );
  }
}

/// A quick filter in a pointer list's compact filter line: a plain label that
/// fills while it is the one selected.
class const _PointerFilterChip({
  super.key,
  required final String label,
  required final bool selected,
  required final VoidCallback onPressed,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final prego = context.prego;
    final shape = BorderRadius.circular(PregoRadius.sm);
    return Material(
      color: selected ? prego.colors.pointerSelectionFill : Colors.transparent,
      borderRadius: shape,
      child: SelectionContainer.disabled(
        child: InkWell(
          mouseCursor: WidgetStateMouseCursor.clickable,
          onTap: onPressed,
          borderRadius: shape,
          hoverColor: prego.colors.bgSecondaryHover.withValues(alpha: 0.5),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: PregoSpacing.md, vertical: PregoSpacing.xs),
            child: Text(
              label,
              maxLines: 1,
              style: prego.textTheme.textXs.medium.copyWith(
                color: selected ? prego.colors.textPrimary : prego.colors.textSecondary,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// A load holds the chips' placeholders only while it has no counts.
const _noCounts = SessionListChipCounts(all: 0, running: 0, unread: 0);

/// [child], easing between its heights; at once with reduced motion, where a
/// zero-length [AnimatedSize] would re-dirty itself mid-layout.
Widget _easedSize({required BuildContext context, required Widget child}) => context.isReducedMotion
    ? child
    : AnimatedSize(
        duration: transcriptMotionDuration,
        curve: transcriptMotionCurve,
        alignment: AlignmentDirectional.topStart,
        clipBehavior: Clip.none,
        child: child,
      );

/// [shape] laid out unseen, holding its room under a skeleton bar of its
/// size.
Widget _barOver({required Widget shape}) => Stack(
  fit: StackFit.passthrough,
  children: [
    Visibility(visible: false, maintainState: true, maintainAnimation: true, maintainSize: true, child: shape),
    const Positioned.fill(child: PregoSkeletonBar(height: double.infinity)),
  ],
);

/// A launching row and the session row that takes its place share one list
/// item, so the change cross-fades in place rather than collapsing one row and
/// opening another.
Widget _launchRowSettling({required BuildContext context, required bool launching, required Widget child}) =>
    AnimatedSwitcher(
      duration: prefersReducedMotion(context) ? Duration.zero : _settleDuration,
      child: KeyedSubtree(key: ValueKey(launching), child: child),
    );

const Duration _settleDuration = Duration(milliseconds: 200);

/// Hands [onChanged] its context while the list lays it out, and null once
/// the list sets it aside, as it scrolls away.
class const _LaidOut({required final ValueSetter<BuildContext?> onChanged, required final Widget child})
    extends StatefulWidget {
  @override
  State<_LaidOut> createState() => _LaidOutState();
}

class _LaidOutState() extends State<_LaidOut> {
  @override
  void initState() {
    super.initState();
    widget.onChanged(context);
  }

  @override
  void activate() {
    super.activate();
    widget.onChanged(context);
  }

  @override
  void deactivate() {
    widget.onChanged(null);
    super.deactivate();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
