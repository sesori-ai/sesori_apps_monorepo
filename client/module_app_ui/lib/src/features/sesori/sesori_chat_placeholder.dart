import "package:material_ui/material_ui.dart";
import "package:theme_prego/module_prego.dart";

import "../../extensions/build_context_x.dart";

/// Sesori's chat before it is live, in the chat's own shape: shimmering
/// message rows over a composer, so the chat that replaces it cross-fades in
/// place. A [status], such as the computer being offline, shows over the
/// rows or in their place. The composer takes no input yet; a tap on it says
/// why, with [blockedNote], rather than doing nothing.
class const SesoriChatPlaceholder({
  super.key,

  /// Why the composer takes no input yet, said when it is tapped.
  required final String blockedNote,

  /// What the chat says over its rows, such as that the computer is
  /// offline, or null while it only loads.
  required final Widget? status,

  /// Whether the rows shimmer under [status]. A status that explains what is
  /// wrong takes their place; one that only adds to a load, such as a start
  /// running long, leaves them.
  required final bool showsRows,

  /// The widest the rows and the composer grow, as the live chat's columns.
  required final double transcriptWidth,
  required final double composerWidth,

  /// How long the rows wait before they show, so a chat that is live at once
  /// never flashes them. [Duration.zero] for a placeholder that takes over from
  /// one already showing.
  required final Duration appearDelay,
}) extends StatelessWidget {
  /// Finds the composer stand-in in widget and integration tests.
  static const composerKey = ValueKey("sesoriChatPlaceholder.composer");

  @override
  Widget build(BuildContext context) {
    final status = this.status;
    return Column(
      children: [
        Expanded(
          child: Stack(
            fit: StackFit.expand,
            children: [
              // A short page, such as a phone in landscape, shows the rows'
              // bottom and clips the rest, as a scrolled transcript would.
              SafeArea(
                top: false,
                bottom: false,
                child: ClipRect(
                  child: OverflowBox(
                    alignment: Alignment.bottomCenter,
                    minHeight: 0,
                    maxHeight: double.infinity,
                    child: ConstrainedBox(
                      constraints: BoxConstraints(maxWidth: transcriptWidth),
                      child: PregoShimmer(
                        appearDelay: appearDelay,
                        leaving: !showsRows,
                        semanticLabel: context.loc.sesoriChatPlaceholderSemantics,
                        child: const _Rows(),
                      ),
                    ),
                  ),
                ),
              ),
              // The composer below already keeps clear of the bottom.
              MediaQuery.removePadding(
                context: context,
                removeBottom: true,
                child: PregoCentredSafeArea(
                  child: AnimatedSwitcher(
                    duration: context.isReducedMotion ? Duration.zero : const Duration(milliseconds: 220),
                    child: status ?? const SizedBox.shrink(),
                  ),
                ),
              ),
            ],
          ),
        ),
        SafeArea(
          top: false,
          minimum: const EdgeInsets.only(bottom: PregoSpacing.lg),
          child: ConstrainedBox(
            constraints: BoxConstraints(maxWidth: composerWidth),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: PregoSpacing.lg),
              child: _Composer(note: blockedNote),
            ),
          ),
        ),
      ],
    );
  }
}

/// A short exchange: the user's message on the trailing side, the reply's
/// lines on the leading one.
class const _Rows() extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    Widget reply({required List<double> widths}) => Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: PregoSpacing.sm,
      children: [
        for (final width in widths) FractionallySizedBox(widthFactor: width, child: const PregoSkeletonBar(height: 12)),
      ],
    );
    Widget message({required double width}) => Align(
      alignment: AlignmentDirectional.centerEnd,
      child: FractionallySizedBox(widthFactor: width, child: const PregoSkeletonBar(height: 36)),
    );
    return Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(PregoSpacing.xl, 0, PregoSpacing.xl, PregoSpacing.x2l),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: PregoSpacing.x2l,
        children: [
          message(width: 0.55),
          reply(widths: const [0.92, 0.84, 0.6]),
          message(width: 0.4),
          reply(widths: const [0.88, 0.7]),
        ],
      ),
    );
  }
}

/// The composer's resting shape, dimmed. A tap says why it takes no input.
/// Its hint joins no page selection, as the live composer's does not.
class const _Composer({required final String note}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final prego = context.prego;
    // ignore: no_slop_linter/avoid_interaction_mode_reads, pending: metrics
    final radius = BorderRadius.circular(prego.isDesktopScale ? PregoRadius.x2l : PregoRadius.full);
    return SelectionContainer.disabled(
      child: Semantics(
        button: true,
        hint: note,
        child: InkWell(
          key: SesoriChatPlaceholder.composerKey,
          mouseCursor: WidgetStateMouseCursor.clickable,
          borderRadius: radius,
          onTap: () => PregoPopupAlertPresenter.of(context).show(title: note),
          child: DecoratedBox(
            decoration: pregoComposerSurfaceDecoration(
              prego: prego,
              style: PregoComposerSurfaceStyle.subtle,
              borderRadius: radius,
            ),
            child: Padding(
              padding: const EdgeInsetsDirectional.fromSTEB(
                PregoSpacing.xl,
                PregoSpacing.sm,
                PregoSpacing.sm,
                PregoSpacing.sm,
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      context.loc.sessionDetailPromptHint,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: prego.textTheme.textMd.regular.copyWith(color: prego.colors.textQuaternary),
                    ),
                  ),
                  Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(color: prego.colors.bgQuaternary, shape: BoxShape.circle),
                    child: Icon(TablerRegular.arrow_up, size: PregoIconSize.sm, color: prego.colors.fgQuaternary),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
