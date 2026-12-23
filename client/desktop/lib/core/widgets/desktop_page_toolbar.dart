import "package:material_ui/material_ui.dart";
import "package:sesori_app_ui/sesori_app_ui.dart";
import "package:theme_prego/module_prego.dart";

import "desktop_session_signals.dart";

/// The page a toolbar's title sits under, such as the project that holds a
/// session. Pressing it opens that page.
typedef DesktopBreadcrumb = ({String label, VoidCallback onPressed});

/// The one toolbar anatomy of a desktop page: what the page is on the left,
/// what it can do on the right, over the page's scroll-edge fade. Every page starts its content
/// at the same left edge; a pushed page goes back with Cmd/Ctrl+[, not a
/// toolbar arrow.
///
/// At its resting height it is as tall as the band the app root lets drag the macOS window, so its
/// empty background moves the window and its controls keep their clicks.
class const DesktopPageToolbar({
  super.key,

  /// Null on a page with nothing above it.
  required final DesktopBreadcrumb? breadcrumb,

  /// Leads the title in a status slot, such as a session waiting
  /// for an answer; null leaves the title at the left edge.
  required final Widget? status,
  required final String title,

  /// Quiet context on the title's line, such as a session's project and harness.
  /// It takes only the room the title leaves.
  required final String? titleDetail,

  /// A second, quieter line under the title; null leaves the title alone.
  required final Widget? subtitle,

  /// Kept whole when a long [title] or breadcrumb label ending with it is cut,
  /// such as a fork's " (fork)"; null cuts them at their end.
  required final String? keptSuffix,
  required final List<Widget> actions,
}) extends StatelessWidget {
  static const double height = PregoTopNavigation.barHeight;

  /// Keeps the content that fades out behind the bar off [child].
  static Widget _haloed({required Widget child}) => PregoPageHalo(radius: PregoRadius.sm, child: child);

  @override
  Widget build(BuildContext context) {
    final prego = context.prego;
    final breadcrumb = this.breadcrumb;
    final status = this.status;
    final subtitle = this.subtitle;
    final titleDetail = this.titleDetail;
    final titleText = PregoKeptSuffixText(
      text: title,
      keptSuffix: keptSuffix,
      style: prego.textTheme.textMd.bold.copyWith(color: prego.colors.textPrimary),
    );
    final tertiary = prego.colors.textTertiary;
    // Outside the band, which takes every press, so the halos never hold back
    // dragging the window.
    return PregoPageHaloLayer(
      child: DesktopToolbarBand(
        child: Row(
          spacing: PregoSpacing.md,
          children: [
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      if (breadcrumb != null) ...[
                        // A long project name gives way to the title rather than sharing the row with it,
                        // and shrinks with it when the actions leave the row little room.
                        Flexible(
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(maxWidth: 360),
                            child: _haloed(
                              child: InkWell(
                                mouseCursor: WidgetStateMouseCursor.clickable,
                                key: const Key("desktop-page-breadcrumb"),
                                onTap: breadcrumb.onPressed,
                                borderRadius: BorderRadius.circular(PregoRadius.sm),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(TablerRegular.chevron_left, size: 16, color: prego.colors.textSecondary),
                                    Flexible(
                                      child: PregoKeptSuffixText(
                                        text: breadcrumb.label,
                                        keptSuffix: keptSuffix,
                                        style: prego.textTheme.textMd.medium.copyWith(
                                          color: prego.colors.textSecondary,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                        // One size and baseline with the title, so a text slash lines up where an icon would not.
                        ExcludeSemantics(
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: PregoSpacing.sm),
                            child: Text("/", style: prego.textTheme.textMd.regular.copyWith(color: tertiary)),
                          ),
                        ),
                      ],
                      if (status != null)
                        SizedBox(
                          width: DesktopSessionSignals.width,
                          child: Center(child: _haloed(child: status)),
                        ),
                      if (titleDetail == null)
                        Flexible(
                          child: Semantics(
                            header: true,
                            label: title,
                            excludeSemantics: true,
                            child: _haloed(child: titleText),
                          ),
                        )
                      else
                        Expanded(
                          child: LayoutBuilder(
                            builder: (context, constraints) {
                              final painter = TextPainter(
                                text: TextSpan(
                                  text: title,
                                  style: withTextSpacingOverrides(
                                    context: context,
                                    style: titleText.style ?? const TextStyle(),
                                  ),
                                ),
                                maxLines: 1,
                                textDirection: Directionality.of(context),
                                textScaler: MediaQuery.textScalerOf(context),
                              )..layout();
                              final titleWidth = painter.width.ceilToDouble();
                              painter.dispose();
                              final room = constraints.maxWidth - titleWidth - PregoSpacing.md;
                              return Row(
                                crossAxisAlignment: CrossAxisAlignment.baseline,
                                textBaseline: TextBaseline.alphabetic,
                                children: [
                                  SizedBox(
                                    width: titleWidth.clamp(0, constraints.maxWidth),
                                    child: Semantics(
                                      header: true,
                                      label: title,
                                      excludeSemantics: true,
                                      child: _haloed(child: titleText),
                                    ),
                                  ),
                                  // Under a name's worth of room, a clipped fragment would say nothing.
                                  if (room >= 80) ...[
                                    const SizedBox(width: PregoSpacing.md),
                                    Flexible(
                                      child: _haloed(
                                        child: Text(
                                          titleDetail,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: prego.textTheme.textXs.regular.copyWith(color: tertiary),
                                        ),
                                      ),
                                    ),
                                  ],
                                ],
                              );
                            },
                          ),
                        ),
                    ],
                  ),
                  if (subtitle != null) _haloed(child: subtitle),
                ],
              ),
            ),
            for (final action in actions) _haloed(child: action),
          ],
        ),
      ),
    );
  }
}

/// The band of a desktop page's toolbar around a page's own [child], for a
/// page whose title is a control rather than text. It is transparent: its page
/// lays it over the content with a [PregoTopBarOverlay].
class const DesktopToolbarBand({super.key, required final Widget child}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Container(
    // A floor, not a fixed slot: scaled-up text grows the bar instead of spilling out of it.
    constraints: const BoxConstraints(minHeight: DesktopPageToolbar.height),
    // Its content's middle is the title line, one point above the bar's.
    padding: const EdgeInsetsDirectional.fromSTEB(PregoSpacing.xl, 0, PregoSpacing.xl, 2),
    // The band is the window's drag area: a drag on its title or breadcrumb
    // moves the window rather than selecting the text.
    child: SelectionContainer.disabled(
      child: TopBarLeadingClearance.clear(context: context, child: child),
    ),
  );
}
