import "dart:math" as math;

import "package:material_ui/material_ui.dart";

import "../../interactions/prego_interaction_scope.dart";
import "../../theme/prego_theme.dart";
import "../../utils/text_growth.dart";
import "../prego_single_child_scroll_view.dart";
import "prego_modal.dart";

/// A floating, content-sized sheet for a short decision flow.
///
/// Unlike the navigation bottom sheet, this has no header controls or grabber.
/// The caller owns route presentation and dismissal. Long content scrolls above
/// the action slot, keeping the decision controls visible. Compact viewports and
/// enlarged text use one scrollable flow so fixed actions cannot overflow, in
/// the sheet and the dialog alike.
///
/// Under a pointer [PregoInteractionScope] it is a [PregoModalWidth.request]
/// dialog instead, whose close button pops its route; present it with
/// [showPregoModalRoute].
class const PregoActionSheet({
  super.key,
  required final String title,
  required final Widget child,
  required final Widget actions,

  /// Capture from the presenting context before a modal route removes it.
  required final double topInset,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final prego = context.prego;
    // ignore: no_slop_linter/avoid_interaction_mode_reads, the adaptive action sheet, a sheet on touch and a dialog under a pointer
    if (PregoInteractionScope.of(context) == PregoInteractionMode.pointer) {
      return PregoModalSurface(
        anchorsTop: true,
        title: title,
        subtitle: null,
        onBack: null,
        // ignore: no_slop_linter/avoid_navigator_of, design module has no go_router dep; the caller's route owns this sheet
        onClose: () => Navigator.maybePop(context),
        width: PregoModalWidth.request,
        handleBottomSafeArea: true,
        topInset: topInset,
        child: _DecisionFlow(
          padding: EdgeInsetsDirectional.fromSTEB(prego.spacing.xl, 0, prego.spacing.xl, prego.spacing.xl),
          content: child,
          actions: actions,
        ),
      );
    }
    final media = MediaQuery.of(context);
    final bottomInset = media.viewInsets.bottom > 0 ? media.viewInsets.bottom : media.padding.bottom;
    final outerBottom = math.max(bottomInset, prego.spacing.xl);

    return SafeArea(
      top: false,
      bottom: false,
      // At least the usual margin, and clear of a cutout or, on a foldable, the
      // clock beside the page.
      minimum: EdgeInsets.fromLTRB(prego.spacing.xl, 0, prego.spacing.xl, outerBottom),
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: math.max(0, media.size.height - topInset - prego.spacing.xl - outerBottom),
        ),
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: prego.colors.bgSurface2,
            borderRadius: BorderRadius.circular(PregoRadius.x8l),
            boxShadow: prego.shadows.xl,
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(PregoRadius.x8l),
            child: _DecisionFlow(
              // Figma's floating Sheet has a 26px top inset, not a spacing token.
              padding: EdgeInsetsDirectional.fromSTEB(prego.spacing.xl, 26, prego.spacing.xl, prego.spacing.xl),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Semantics(
                    header: true,
                    child: Text(title, style: prego.textTheme.textMd.medium),
                  ),
                  SizedBox(height: prego.spacing.xl),
                  child,
                ],
              ),
              actions: actions,
            ),
          ),
        ),
      ),
    );
  }
}

/// The content above the actions. Long content scrolls above them; a viewport
/// too short for that scrolls the whole flow, so the actions never overflow.
class const _DecisionFlow({
  required final EdgeInsetsGeometry padding,
  required final Widget content,
  required final Widget actions,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final prego = context.prego;
    final textScaler = MediaQuery.textScalerOf(context);
    return LayoutBuilder(
      builder: (context, constraints) {
        // Below a comfortable 400px decision viewport, prefer a single
        // scrollable flow. Scale the breakpoint for accessibility text;
        // it is a layout policy, not a measurement of the action slot.
        final scrollAll = constraints.maxHeight < 400 * textScaler.growthOf(style: prego.textTheme.textSm.regular);
        final body = Padding(
          padding: padding,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (scrollAll) content else Flexible(child: _ScrollWithMoreHint(child: content)),
              SizedBox(height: prego.spacing.xl),
              actions,
            ],
          ),
        );
        return scrollAll ? PregoSingleChildScrollView(controller: null, child: body) : body;
      },
    );
  }
}

/// Scrolls [child] with its scrollbar always in sight and, while more follows
/// below, a fade at the lower edge, so a cut-off request never looks complete.
class const _ScrollWithMoreHint({required final Widget child}) extends StatefulWidget {
  @override
  State<_ScrollWithMoreHint> createState() => _ScrollWithMoreHintState();
}

class _ScrollWithMoreHintState() extends State<_ScrollWithMoreHint> {
  final ScrollController _controller = ScrollController();
  bool _moreBelow = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  bool _update({required ScrollMetrics metrics}) {
    final moreBelow = metrics.extentAfter > 0;
    if (moreBelow != _moreBelow) setState(() => _moreBelow = moreBelow);
    return false;
  }

  @override
  Widget build(BuildContext context) {
    final color = context.prego.colors.bgSurface2;
    return NotificationListener<ScrollMetricsNotification>(
      onNotification: (notification) => notification.depth == 0 && _update(metrics: notification.metrics),
      child: NotificationListener<ScrollUpdateNotification>(
        onNotification: (notification) => notification.depth == 0 && _update(metrics: notification.metrics),
        child: Stack(
          children: [
            Scrollbar(
              controller: _controller,
              thumbVisibility: true,
              child: ScrollConfiguration(
                behavior: ScrollConfiguration.of(context).copyWith(scrollbars: false),
                child: PregoSingleChildScrollView(controller: _controller, child: widget.child),
              ),
            ),
            if (_moreBelow)
              Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                height: context.prego.spacing.x4l,
                child: IgnorePointer(
                  child: DecoratedBox(
                    key: const Key("action-sheet-more-below"),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [color.withValues(alpha: 0), color],
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
