import "dart:async";

import "package:clock/clock.dart";
import "package:flutter/gestures.dart";
import "package:flutter_bloc/flutter_bloc.dart";
import "package:material_ui/material_ui.dart";
import "package:sesori_dart_core/sesori_dart_core.dart";
import "package:sesori_shared/sesori_shared.dart";
import "package:theme_prego/components/buttons/prego_buttons_solid.dart";
import "package:theme_prego/module_prego.dart";

import "../../extensions/build_context_x.dart";
import "../../platform/external_link_opener.dart";
import "../../widgets/pull_request_watch_look.dart";
import "../project_list/project_path_labels.dart";
import "../session_list/session_list_headings.dart";
import "pull_request_watch_detail.dart";

typedef OpenPullRequestWatchSession = void Function({
  required String projectId,
  required String? projectName,
  required String sessionId,
  required String? sessionTitle,
});

/// Shows the computer's watched pull requests over the current page, only
/// [sessionId]'s when it is set. A row opens its detail card, whose Go to
/// session closes both and opens the session; without [onOpenSession], from
/// inside the session, the card has no Go to session.
Future<void> showPullRequestWatchesSheet({
  required BuildContext context,
  required String? sessionId,
  required ExternalLinkOpener openExternalLink,
  required OpenPullRequestWatchSession? onOpenSession,
}) {
  final watches = context.read<PullRequestWatchListCubit>();
  final projects = context.read<ProjectListCubit>();
  return showPregoModal<void>(
    context: context,
    title: context.loc.pullRequestWatchesTitle,
    builder: (sheetContext) => MultiBlocProvider(
      providers: [
        BlocProvider.value(value: watches),
        BlocProvider.value(value: projects),
      ],
      child: PullRequestWatchesList(
        sessionId: sessionId,
        openExternalLink: openExternalLink,
        onOpenSession: switch (onOpenSession) {
          final open? => ({required projectId, required projectName, required sessionId, required sessionTitle}) {
            // ignore: no_slop_linter/avoid_navigator_of, pops the pageless sheet route this function pushed
            Navigator.of(sheetContext).pop();
            open(projectId: projectId, projectName: projectName, sessionId: sessionId, sessionTitle: sessionTitle);
          },
          null => null,
        },
      ),
    ),
  );
}

/// The watched pull requests in the modal, as tall as they need up to most of
/// the screen, then scrolling. The rows are built as they scroll into view.
class const PullRequestWatchesList({
  super.key,

  /// Lists only this session's watches when set.
  required final String? sessionId,
  required final ExternalLinkOpener openExternalLink,

  /// Opens a watch's session; null inside that session.
  required final OpenPullRequestWatchSession? onOpenSession,
}) extends StatelessWidget {
  static const double _maxHeightFraction = 0.7;

  @override
  Widget build(BuildContext context) => AnimatedSize(
    duration: context.isReducedMotion ? Duration.zero : pregoAnimatedListItemDuration,
    curve: Curves.easeOut,
    alignment: AlignmentDirectional.topStart,
    child: ConstrainedBox(
      constraints: BoxConstraints(maxHeight: MediaQuery.heightOf(context) * _maxHeightFraction),
      child: CustomScrollView(
        // The modal's own scroll view owns the primary controller.
        primary: false,
        shrinkWrap: true,
        slivers: [
          // Like the other modals' bodies, the list ends clear of the edge.
          SliverPadding(
            padding: const EdgeInsetsDirectional.only(bottom: PregoSpacing.xl),
            sliver: PullRequestWatchesSliver(
              sessionId: sessionId,
              openExternalLink: openExternalLink,
              onOpenSession: onOpenSession,
            ),
          ),
        ],
      ),
    ),
  );
}

/// The watched pull requests under To merge, Agent on it, Waiting, Merges
/// automatically and Merged, as a sliver built lazily. Outside a session,
/// Merged holds only today's. While it stays
/// open a row keeps its group and place and only its content changes; once
/// nothing has touched or scrolled anything for a moment, rows whose stage
/// changed slide to their new groups. A tap on a row opens its detail card.
class const PullRequestWatchesSliver({
  super.key,

  /// Lists only this session's watches when set.
  required final String? sessionId,
  required final ExternalLinkOpener openExternalLink,

  /// Opens a watch's session; null inside that session.
  required final OpenPullRequestWatchSession? onOpenSession,
}) extends StatefulWidget {
  @override
  State<PullRequestWatchesSliver> createState() => _PullRequestWatchesSliverState();
}

class _PullRequestWatchesSliverState() extends State<PullRequestWatchesSliver> {
  /// How long nothing may touch or scroll before rows move to their groups.
  static const _regroupAfter = Duration(seconds: 2);

  /// The sections as this list last showed them.
  List<PullRequestWatchSection>? _shown;

  /// Whether a shown row's stage is no longer its group's, as when the open's
  /// own reload, or any later one, changed a status.
  bool _misgrouped = false;

  Timer? _regroup;

  /// The pointers on the screen, which hold the rows where they are.
  final Set<int> _pointers = {};

  ValueNotifier<bool>? _scrolling;

  @override
  void initState() {
    super.initState();
    GestureBinding.instance.pointerRouter.addGlobalRoute(_onPointer);
    unawaited(context.read<PullRequestWatchListCubit>().refresh());
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final scrolling = Scrollable.maybeOf(context)?.position.isScrollingNotifier;
    if (identical(scrolling, _scrolling)) return;
    _scrolling?.removeListener(_restartRegroup);
    _scrolling = scrolling?..addListener(_restartRegroup);
  }

  @override
  void dispose() {
    _regroup?.cancel();
    _scrolling?.removeListener(_restartRegroup);
    GestureBinding.instance.pointerRouter.removeGlobalRoute(_onPointer);
    super.dispose();
  }

  void _onPointer(PointerEvent event) {
    switch (event) {
      case PointerDownEvent(:final pointer) || PointerPanZoomStartEvent(:final pointer):
        _pointers.add(pointer);
      case PointerUpEvent(:final pointer) ||
          PointerCancelEvent(:final pointer) ||
          PointerPanZoomEndEvent(:final pointer):
        _pointers.remove(pointer);
      case PointerMoveEvent() || PointerPanZoomUpdateEvent() || PointerSignalEvent():
        break;
      // Hovering is not touching the list.
      default:
        return;
    }
    _restartRegroup();
  }

  /// Waits [_regroupAfter] from now to regroup, as long as nothing touches
  /// or scrolls meanwhile.
  void _restartRegroup() {
    _regroup?.cancel();
    _regroup = null;
    if (!_misgrouped || _pointers.isNotEmpty || (_scrolling?.value ?? false)) return;
    _regroup = Timer(_regroupAfter, () => setState(() => _shown = null));
  }

  @override
  Widget build(BuildContext context) {
    final loc = context.loc;
    return switch (context.watch<PullRequestWatchListCubit>().state) {
      PullRequestWatchListLoading() => const SliverToBoxAdapter(
        child: Padding(
          padding: EdgeInsets.all(PregoSpacing.xl),
          child: Center(child: PregoActivityIndicator(color: null)),
        ),
      ),
      PullRequestWatchListFailed() => SliverToBoxAdapter(
        child: PregoGroupedRows(
          children: [
            PregoGroupedRow(
              key: const Key("pull-request-watches-failed"),
              icon: TablerRegular.alert_circle,
              title: Text(loc.pullRequestWatchesLoadFailed),
              trailing: PregoButtonsSolid(
                label: loc.pullRequestWatchesRetry,
                hierarchy: PregoButtonsSolidHierarchy.secondary,
                size: PregoButtonsSolidSize.sm,
                onPressed: () => unawaited(context.read<PullRequestWatchListCubit>().retry()),
              ),
            ),
          ],
        ),
      ),
      PullRequestWatchListUnsupported() => SliverToBoxAdapter(
        child: _Note(key: const Key("pull-request-watches-unsupported"), text: loc.pullRequestWatchesUnsupported),
      ),
      PullRequestWatchListLoaded(:final watches, :final stopping) => _sections(
        context: context,
        watches: watches,
        stopping: stopping,
      ),
    };
  }

  Widget _sections({
    required BuildContext context,
    required List<PullRequestWatchListItem> watches,
    required Set<PullRequestWatchKey> stopping,
  }) {
    final sections = arrangePullRequestWatches(
      watches: watches,
      sessionId: widget.sessionId,
      now: clock.now(),
      shown: _shown,
    );
    _shown = sections;
    final misgrouped = pullRequestWatchesMisgrouped(sections: sections);
    if (misgrouped != _misgrouped) {
      _misgrouped = misgrouped;
      _restartRegroup();
    }
    final entries = [
      for (final section in sections) ...[
        _HeadingEntry(group: section.group),
        for (final (index, item) in section.watches.indexed)
          _RowEntry(item: item, isFirst: index == 0, isLast: index == section.watches.length - 1),
      ],
    ];
    // The list stays mounted when the last row leaves, so it closes before
    // the empty note fades in.
    return SliverMainAxisGroup(
      slivers: [
        PregoAnimatedSliverList<_Entry>(
          items: entries,
          // Rows move only when the list regroups; they slide there, and the
          // headings they pass slide under them.
          slidesWhenMoved: (_) => true,
          slidesBehind: (entry) => switch (entry) {
            _HeadingEntry() => true,
            _RowEntry() => false,
          },
          itemKey: (entry) => switch (entry) {
            _HeadingEntry(:final group) => ValueKey(group),
            _RowEntry(:final item) => ValueKey(item.key),
          },
          itemBuilder: (context, index, entry) => switch (entry) {
            _HeadingEntry(:final group) => _heading(context: context, group: group, isFirst: index == 0),
            _RowEntry(:final item, :final isFirst, :final isLast) => _CardSegment(
              isFirst: isFirst,
              isLast: isLast,
              child: _WatchRow(
                item: item,
                stopping: stopping.contains(item.key),
                openExternalLink: widget.openExternalLink,
                onOpenSession: widget.onOpenSession,
              ),
            ),
          },
        ),
        if (sections.isEmpty)
          SliverToBoxAdapter(
            // Fades in once departing rows have had time to close.
            child: TweenAnimationBuilder<double>(
              tween: Tween(begin: 0, end: 1),
              duration: context.isReducedMotion ? Duration.zero : pregoAnimatedListItemDuration * 2,
              curve: const Interval(0.5, 1),
              builder: (context, opacity, child) => Opacity(opacity: opacity, child: child),
              child: _Note(key: const Key("pull-request-watches-empty"), text: context.loc.pullRequestWatchesEmpty),
            ),
          ),
      ],
    );
  }

  /// A group's heading; To merge, the only group that needs the user, is
  /// green and leads with the merge glyph.
  static Widget _heading({required BuildContext context, required PullRequestWatchStage group, required bool isFirst}) {
    final loc = context.loc;
    final look = pullRequestWatchLook(context: context, stage: group);
    return SessionListHeading(
      heading: switch (group) {
        PullRequestWatchStage.waiting => loc.pullRequestWatchesGroupWaiting,
        PullRequestWatchStage.toMerge ||
        PullRequestWatchStage.agentOnIt ||
        PullRequestWatchStage.mergesAutomatically ||
        PullRequestWatchStage.merged => look.words,
      },
      isFirst: isFirst,
      action: null,
      accent: group == PullRequestWatchStage.toMerge ? (glyph: look.glyph, color: look.color) : null,
    );
  }
}

sealed class const _Entry();

final class const _HeadingEntry({required final PullRequestWatchStage group}) extends _Entry;

final class const _RowEntry({
  required final PullRequestWatchListItem item,
  required final bool isFirst,
  required final bool isLast,
}) extends _Entry;

/// One row's slice of its group's rounded card, so the card is built row by
/// row with the list.
class const _CardSegment({required final bool isFirst, required final bool isLast, required final Widget child})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final radius = Radius.circular(PregoGroupedRows.cornerRadiusOf(context));
    final borderRadius = BorderRadius.vertical(
      top: isFirst ? radius : Radius.zero,
      bottom: isLast ? radius : Radius.zero,
    );
    final edge = PregoGroupedRows.edgeOf(context);
    return PregoGroupedRowPosition(
      isLast: isLast,
      // Each slice draws its part of the card's edge, so the slices read as
      // one card.
      child: DecoratedBox(
        position: DecorationPosition.foreground,
        decoration: BoxDecoration(
          borderRadius: borderRadius,
          border: Border(
            left: edge,
            right: edge,
            top: isFirst ? edge : BorderSide.none,
            bottom: isLast ? edge : BorderSide.none,
          ),
        ),
        child: Material(
          color: context.prego.colors.bgSurface3,
          clipBehavior: Clip.antiAlias,
          borderRadius: borderRadius,
          child: child,
        ),
      ),
    );
  }
}

class const _Note({super.key, required final String text}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: PregoSpacing.xl),
    child: Text(
      text,
      textAlign: TextAlign.center,
      style: context.prego.textTheme.textSm.regular.copyWith(color: context.prego.colors.textSecondary),
    ),
  );
}

/// One watched pull request: its stage glyph, its title, its repository,
/// number and stage with the agent's reasons or a quiet auto-merge mark, and
/// the session watching it. A tap opens its detail card.
class const _WatchRow({
  required final PullRequestWatchListItem item,
  required final bool stopping,
  required final ExternalLinkOpener openExternalLink,
  required final OpenPullRequestWatchSession? onOpenSession,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => KeyedSubtree(
    key: Key("pull-request-watch-${item.sessionId}-${item.watch.repository}#${item.watch.number}"),
    child: _content(context: context),
  );

  Widget _content({required BuildContext context}) {
    final prego = context.prego;
    final loc = context.loc;
    final watch = item.watch;
    final stage = PullRequestWatchStage.of(status: watch.status);
    final look = pullRequestWatchLook(context: context, stage: stage);
    final words = switch (stage) {
      PullRequestWatchStage.waiting when watch.autoMerge => loc.pullRequestWatchStageWaitingThenMerges,
      _ => look.words,
    };
    final reasons = pullRequestWatchAgentReasons(context: context, status: watch.status);
    final strong = switch (stage) {
      PullRequestWatchStage.toMerge || PullRequestWatchStage.agentOnIt => true,
      PullRequestWatchStage.waiting ||
      PullRequestWatchStage.mergesAutomatically ||
      PullRequestWatchStage.merged => false,
    };
    // Waiting says it in words, and merging automatically already means it.
    // A merged row is marked only when the bridge's own auto-merge merged it.
    final String? autoMergeMark = switch ((stage, watch.status)) {
      (_, PullRequestWatchStatusMerged(autoMerged: true)) => loc.pullRequestWatchAutoMergedMark,
      (PullRequestWatchStage.toMerge || PullRequestWatchStage.agentOnIt, _) when watch.autoMerge =>
        loc.pullRequestWatchAutoMergeMark,
      _ => null,
    };
    final duration = context.isReducedMotion ? Duration.zero : pregoAnimatedListItemDuration;
    final secondary = prego.colors.textSecondary;
    final tertiary = prego.colors.textTertiary;
    return PregoGroupedRow(
      leading: SizedBox(
        width: 20,
        child: AnimatedSwitcher(
          duration: duration,
          child: stopping
              ? const SizedBox.square(
                  key: ValueKey("stopping"),
                  dimension: 20,
                  child: PregoActivityIndicator(color: null),
                )
              : Icon(look.glyph, key: ValueKey(stage), size: 20, color: look.color),
        ),
      ),
      leadingWidth: 20,
      title: Text(watch.title, maxLines: 2, overflow: TextOverflow.ellipsis),
      // A stage's words can wrap differently; the row eases to its new height
      // rather than snapping the rows below.
      subtitle: AnimatedSize(
        duration: duration,
        curve: Curves.easeOut,
        alignment: AlignmentDirectional.topStart,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              spacing: PregoSpacing.xs,
              children: [
                Flexible(
                  child: Text.rich(
                    TextSpan(
                      children: [
                        TextSpan(text: "${watch.repository}#${watch.number} · "),
                        TextSpan(
                          text: words,
                          style: TextStyle(color: look.color, fontWeight: strong ? FontWeight.w500 : null),
                        ),
                        if (reasons != null) TextSpan(text: " · $reasons"),
                      ],
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                AnimatedSize(
                  duration: duration,
                  curve: Curves.easeOut,
                  child: AnimatedSwitcher(
                    duration: duration,
                    child: switch (autoMergeMark) {
                      final mark? => Row(
                        key: const Key("pull-request-watch-auto-merge-mark"),
                        mainAxisSize: MainAxisSize.min,
                        spacing: PregoSpacing.xxs,
                        children: [
                          Icon(TablerRegular.arrows_join, size: PregoIconSize.sm, color: tertiary),
                          Text(mark, style: TextStyle(color: tertiary)),
                        ],
                      ),
                      null => const SizedBox.shrink(),
                    },
                  ),
                ),
              ],
            ),
            Row(
              spacing: PregoSpacing.xs,
              children: [
                Icon(TablerRegular.message_circle, size: PregoIconSize.sm, color: secondary),
                Flexible(
                  child: Text(
                    item.sessionTitle ?? loc.sessionListUntitled,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
      onTap: () => unawaited(
        showPullRequestWatchDetail(
          context: context,
          item: item,
          openExternalLink: openExternalLink,
          onOpenSession: switch (onOpenSession) {
            final open? => () => open(
              projectId: item.projectId,
              projectName: switch (_listedProject(context: context, projectId: item.projectId)) {
                final project? => projectDisplayName(loc: loc, project: project),
                null => null,
              },
              sessionId: item.sessionId,
              sessionTitle: item.sessionTitle,
            ),
            null => null,
          },
          onSetAutoMerge: (enabled) => unawaited(_setAutoMerge(context: context, enabled: enabled)),
          onStop: () => unawaited(_stop(context: context)),
        ),
      ),
    );
  }

  Future<void> _setAutoMerge({required BuildContext context, required bool enabled}) async {
    final presenter = PregoPopupAlertPresenter.of(context);
    final loc = context.loc;
    switch (await context.read<PullRequestWatchListCubit>().setAutoMerge(item: item, enabled: enabled)) {
      case PullRequestAutoMergeChanged():
        break;
      case PullRequestAutoMergeChangeFailed():
        presenter.show(title: loc.pullRequestWatchAutoMergeFailed, variant: PregoPopupAlertsNotificationsVariant.error);
      case PullRequestAutoMergeNotMerged(:final reason, :final detail):
        presenter.show(
          title: loc.pullRequestWatchMergeFailed,
          variant: PregoPopupAlertsNotificationsVariant.error,
          content: PregoPopupAlertContent(
            message: switch (reason) {
              PullRequestMergeFailureReason.refused => detail ?? loc.pullRequestWatchMergeRefused,
              PullRequestMergeFailureReason.headMoved => loc.pullRequestWatchMergeHeadMoved,
              PullRequestMergeFailureReason.unconfirmed => loc.pullRequestWatchMergeUnconfirmed,
              PullRequestMergeFailureReason.unknown => detail ?? loc.pullRequestWatchMergeOtherReason,
            },
          ),
        );
    }
  }

  Future<void> _stop({required BuildContext context}) async {
    final presenter = PregoPopupAlertPresenter.of(context);
    final message = context.loc.sessionPullRequestWatchStopFailed;
    final stopped = await context.read<PullRequestWatchListCubit>().stop(item: item);
    if (!stopped) presenter.show(title: message, variant: PregoPopupAlertsNotificationsVariant.error);
  }

  static ProjectSummary? _listedProject({required BuildContext context, required String projectId}) =>
      switch (context.read<ProjectListCubit>().state) {
        ProjectListLoaded(:final projects) => projects.where((project) => project.id == projectId).firstOrNull,
        ProjectListLoading() || ProjectListFailed() || ProjectListBridgeDisconnected() => null,
      };
}
