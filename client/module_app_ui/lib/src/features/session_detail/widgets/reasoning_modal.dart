import "dart:math" as math;

import "package:flutter_bloc/flutter_bloc.dart";
import "package:flutter_markdown_plus/flutter_markdown_plus.dart";
import "package:go_router/go_router.dart";
import "package:material_ui/material_ui.dart";
import "package:sesori_dart_core/sesori_dart_core.dart";
import "package:theme_prego/module_prego.dart";

import "../../../extensions/build_context_x.dart";
import "../../../platform/external_link_opener.dart";
import "../../../widgets/chat_link.dart";
import "../../../widgets/defer_until_route_open.dart";
import "../../../widgets/markdown_styles.dart";
import "follow_detach_scrollable.dart";
import "jump_to_edge_pill.dart";
import "scroll_follow_tracker.dart";

/// Modal body for displaying AI reasoning/thinking content.
///
/// Self-subscribes to [SessionDetailCubit] via [context.select] for
/// real-time streaming updates — replaces the stale ValueNotifier
/// pattern.
///
/// Scroll behaviour — "follow / detach":
///
/// - Uses a non-reversed `ListView`, so the latest streamed tokens
///   live at `maxScrollExtent`. While **following**, a single
///   coalesced post-frame `jumpTo(maxScrollExtent)` is scheduled per
///   rebuild (via [ScrollFollowTracker.scheduleJumpToEdge]) so
///   fast streaming updates never stack overlapping animations.
/// - Detach triggers (drag start, trackpad scroll, trackpad pan) are
///   wired through [FollowDetachScrollable]. While detached, live
///   updates keep arriving but the scroll position is left alone.
/// - The "Follow" button tap performs one explicit animated scroll to
///   the tail via [ScrollFollowTracker.animateToEdge].
class const ReasoningModal({
  super.key,
  required final String partId,
  required final String messageId,

  /// Status-bar inset captured from the presenting context. The modal route
  /// (`useSafeArea: false`) strips the top inset from BOTH `padding` and
  /// `viewPadding` in the sheet's own MediaQuery, so it must be measured
  /// before presenting and threaded through.
  required final double topInset,
  required final ExternalLinkOpener openExternalLink,
}) extends StatefulWidget {
  /// Opens the reasoning modal as a bottom sheet on touch, or a dialog on
  /// pointer, forwarding the presenting context's [SessionDetailCubit] into
  /// the modal's own route.
  ///
  /// Presents a [PregoModalSurface] (not via [showPregoModal]) because the
  /// title tracks the live streaming state.
  static Future<void> show(
    BuildContext context, {
    required String partId,
    required String messageId,
    required ExternalLinkOpener openExternalLink,
  }) {
    final cubit = context.read<SessionDetailCubit>();
    // Capture before presenting: inside the route the top inset reads as 0.
    final topInset = MediaQuery.paddingOf(context).top;
    return showPregoModalRoute<void>(
      context: context,
      routeSettings: null,
      builder: (_) => BlocProvider.value(
        value: cubit,
        child: ReasoningModal(
          partId: partId,
          messageId: messageId,
          topInset: topInset,
          openExternalLink: openExternalLink,
        ),
      ),
    );
  }

  @override
  State<ReasoningModal> createState() => _ReasoningModalState();
}

class _ReasoningModalState() extends State<ReasoningModal> {
  static const _kListViewKey = Key("reasoning-modal-list-view");
  static const _kFollowOutputKey = Key("reasoning-modal-follow-output");

  late final ScrollFollowTracker _follow;

  @override
  void initState() {
    super.initState();
    _follow = ScrollFollowTracker(edge: ScrollFollowEdge.max);
  }

  @override
  void dispose() {
    _follow.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final data = context.select<SessionDetailCubit, ({String text, bool isStreaming})>(
      (cubit) => cubit.state.resolvePartContent(
        partId: widget.partId,
        messageId: widget.messageId,
      ),
    );

    final onTapLink = buildMarkdownLinkTapHandler(context: context, openExternalLink: widget.openExternalLink);
    final prego = context.prego;
    final styleSheet = buildSessionMarkdownStyleSheet(
      prego: prego,
      paragraphStyle: prego.textTheme.textSm.regular.copyWith(color: prego.colors.textSecondary),
    );
    final loc = context.loc;
    final screenHeight = MediaQuery.heightOf(context);
    final keyboard = MediaQuery.viewInsetsOf(context).bottom;
    final bottomSafe = MediaQuery.paddingOf(context).bottom;
    // Size to content: short reasoning wraps, and the shrink-wrapped list
    // only starts scrolling once the sheet reaches the top of the screen.
    // The body runs to the sheet's bottom edge (handleBottomSafeArea: false)
    // so a capped list scrolls behind the home indicator instead of being
    // cut at the safe-area line; the list consumes the inset as scroll
    // padding below.
    final title = data.isStreaming ? loc.sessionDetailThinking : loc.sessionDetailThought;
    final maxBody =
        screenHeight -
        widget.topInset -
        PregoBottomSheet.contentTopInsetOf(context, title: title, subtitle: null, hasBack: false) -
        keyboard;

    // Coalesced post-frame tail-jump. Safe to call every rebuild;
    // repeated calls within a frame collapse into one jump. Gated on
    // isStreaming so a settled modal does not re-pin when the user
    // has scrolled into historical reasoning.
    if (data.isStreaming) {
      _follow.scheduleJumpToEdge();
    }

    return PregoModalSurface(
      anchorsTop: false,
      title: title,
      subtitle: null,
      onBack: null,
      topInset: widget.topInset,
      onClose: () => context.pop(),
      width: PregoModalWidth.reading,
      // Full-bleed body; the list pads itself (including the home-indicator
      // inset, taken as scroll padding rather than a hard bottom edge).
      handleBottomSafeArea: false,
      child: ConstrainedBox(
        // The body hosts its own scroll view (the follow/detach list needs to
        // own scrolling), so its height must be bounded.
        constraints: BoxConstraints(maxHeight: math.max(maxBody, screenHeight * 0.3)),
        child: FollowDetachScrollable(
          tracker: _follow,
          detachedOverlayBuilder: data.isStreaming
              ? (ctx) => JumpToEdgePill(
                  tapTargetKey: _kFollowOutputKey,
                  label: loc.sessionDetailFollowOutput,
                  onTap: () => _follow.animateToEdge(),
                  // No floating composer here, but the list runs to the
                  // screen's bottom edge, so lift the pill clear of the
                  // home indicator.
                  bottomInset: bottomSafe,
                )
              : null,
          child: ListView(
            key: _kListViewKey,
            controller: _follow.scrollController,
            // Wrap the content (a single markdown block, so laying it all out
            // is cheap) instead of filling the cap.
            shrinkWrap: true,
            // The home-indicator inset rides inside the scrollable: the last
            // line can scroll clear of the indicator while earlier content
            // stays visible behind it.
            padding: EdgeInsetsDirectional.fromSTEB(16, 16, 16, 16 + bottomSafe),
            children: [
              DeferUntilRouteOpen(
                // A streaming thought re-lays out on every token anyway, and
                // deferring it would leave the follow pin on the placeholder.
                contentLength: data.isStreaming ? 0 : data.text.length,
                child: PregoReadableSelectionArea(
                  child: MarkdownBody(
                    data: data.text,
                    selectable: false,
                    onTapLink: onTapLink,
                    builders: {"a": ChatLinkMarkdownBuilder(onTapLink: onTapLink, imageBuilder: null)},
                    styleSheet: styleSheet,
                    bulletBuilder: buildMarkdownBulletBuilder(styleSheet: styleSheet),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
