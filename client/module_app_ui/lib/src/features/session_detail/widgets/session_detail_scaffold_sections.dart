import "package:liquid_glass_widgets/liquid_glass_widgets.dart";
import "package:material_ui/material_ui.dart";
import "package:sesori_dart_core/sesori_dart_core.dart";
import "package:theme_prego/components/buttons/prego_buttons_solid.dart";
import "package:theme_prego/module_prego.dart";

import "../../../extensions/build_context_x.dart";
import "../../../widgets/remote_failure_view.dart";

/// A pale amber card docked above the composer while the session waits on
/// the user for a question or permission: amber means it needs you. It names
/// what is pending, shows the first request's opening line, and a tap
/// anywhere on it, like its button, opens the existing modal.
class const SessionDetailNeedsYouCard({
  super.key,
  required final IconData icon,
  required final String label,
  required final String request,
  required final String action,

  /// Whether this card's action leads. Under a pointer, with two cards, only
  /// the first one does.
  required final bool leads,
  required final VoidCallback onPressed,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final prego = context.prego;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    // ignore: no_slop_linter/avoid_interaction_mode_reads, pending: variant
    final pointer = PregoInteractionScope.of(context) == PregoInteractionMode.pointer;
    const radius = PregoRadius.x2l;
    return Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(16, 0, 16, PregoSpacing.md),
      child: PregoPageHalo(
        radius: radius,
        reachesLayerBottom: false,
        child: SelectionContainer.disabled(
          child: MouseRegion(
            cursor: SystemMouseCursors.click,
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: onPressed,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  // The light token reads cream; its dark twin is a heavy brown.
                  color: isDark ? prego.colors.fgWarningPrimary.withValues(alpha: 0.07) : prego.colors.bgWarningPrimary,
                  borderRadius: BorderRadius.circular(radius),
                  border: Border.all(color: prego.colors.fgWarningPrimary.withValues(alpha: 0.24)),
                ),
                child: Padding(
                  // The button sits 8 pt into this 16 pt corner.
                  padding: const EdgeInsetsDirectional.fromSTEB(
                    PregoSpacing.lg,
                    PregoSpacing.md,
                    PregoSpacing.md,
                    PregoSpacing.md,
                  ),
                  child: Row(
                    spacing: PregoSpacing.lg,
                    children: [
                      Icon(icon, size: 16, color: prego.colors.fgWarningPrimary),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              label,
                              style: prego.textTheme.textXs.medium.copyWith(color: prego.colors.smallWarningText),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            Text(
                              request,
                              style: prego.textTheme.textSm.medium.copyWith(color: prego.colors.textPrimary),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                        ),
                      ),
                      ConstrainedBox(
                        // Stacked cards' actions share a left edge.
                        constraints: const BoxConstraints(minWidth: 72),
                        child: PregoButtonsSolid(
                          label: action,
                          // Under a pointer only the leading card's action is solid; on the
                          // phone every card's action stays bright, a white pill in both themes.
                          hierarchy: pointer
                              ? (leads ? PregoButtonsSolidHierarchy.primaryAlt : PregoButtonsSolidHierarchy.secondary)
                              : (isDark ? PregoButtonsSolidHierarchy.primaryAlt : PregoButtonsSolidHierarchy.secondary),
                          size: PregoButtonsSolidSize.sm,
                          onPressed: onPressed,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Explains why an archived session shows no composer: archiving is permanent,
/// so the session is readable but can never be prompted or reopened again.
/// Says the session is archived, with a link to its side chats once they are
/// counted. The link fades in on a row of its own, so the notice's words stay
/// where they are.
class const SessionDetailArchivedNotice({
  super.key,
  required final int sideChatCount,

  /// Null where the shell has no side chat to open.
  required final VoidCallback? onOpenSideChats,
}) extends StatelessWidget {
  /// Finds the side-chats link in widget and integration tests.
  static const sideChatsLinkKey = ValueKey("archivedNotice.sideChats");

  /// Where the tile's title starts: its inset, the leading icon slot and gap.
  static const double _titleInset = 16 + 28 + 12;

  @override
  Widget build(BuildContext context) {
    final prego = context.prego;
    final onOpenSideChats = this.onOpenSideChats;
    final link = onOpenSideChats == null || sideChatCount == 0
        ? const SizedBox(width: double.infinity)
        : Padding(
            key: sideChatsLinkKey,
            padding: const EdgeInsetsDirectional.fromSTEB(_titleInset, 0, 16, 12),
            child: Align(
              alignment: AlignmentDirectional.centerStart,
              child: PregoButtonsSolid(
                label: context.loc.sessionDetailArchivedSideChats(sideChatCount),
                hierarchy: PregoButtonsSolidHierarchy.link,
                size: PregoButtonsSolidSize.sm,
                onPressed: onOpenSideChats,
              ),
            ),
          );
    final reducedMotion = context.isReducedMotion;
    return Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(16, 8, 16, 0),
      child: GlassContainer(
        useOwnLayer: true,
        clipBehavior: Clip.antiAlias,
        padding: EdgeInsets.zero,
        shape: const LiquidRoundedSuperellipse(borderRadius: 20),
        settings: LiquidGlassSettings(glassColor: prego.colors.bgSecondary.withValues(alpha: 0.6)),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            GlassListTile(
              leading: Icon(TablerRegular.archive, size: PregoIconSize.md, color: prego.colors.textSecondary),
              title: Text(context.loc.sessionDetailArchivedNotice),
              titleStyle: prego.textTheme.textSm.regular.copyWith(color: prego.colors.textSecondary),
            ),
            // Reduced motion keeps only the fade; a zero-duration AnimatedSize
            // would re-dirty itself mid-layout.
            if (reducedMotion)
              AnimatedSwitcher(duration: const Duration(milliseconds: 200), child: link)
            else
              AnimatedSize(
                duration: const Duration(milliseconds: 200),
                curve: Curves.easeOutCubic,
                alignment: AlignmentDirectional.topStart,
                child: AnimatedSwitcher(duration: const Duration(milliseconds: 200), child: link),
              ),
          ],
        ),
      ),
    );
  }
}

/// Explains why the harness can no longer continue this session while its
/// stored history stays readable. [message] is the harness's own explanation,
/// shown as-is.
class const SessionDetailCannotContinueNotice({super.key, required final String message}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final prego = context.prego;
    return Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(16, 8, 16, 0),
      child: GlassContainer(
        useOwnLayer: true,
        clipBehavior: Clip.antiAlias,
        padding: EdgeInsets.zero,
        shape: const LiquidRoundedSuperellipse(borderRadius: 20),
        settings: LiquidGlassSettings(glassColor: prego.colors.bgSecondary.withValues(alpha: 0.6)),
        child: GlassListTile(
          leading: Icon(TablerRegular.alert_triangle, size: PregoIconSize.md, color: prego.colors.textWarningPrimary),
          title: Text(context.loc.sessionDetailCannotContinueTitle),
          titleStyle: prego.textTheme.textSm.medium.copyWith(color: prego.colors.textPrimary),
          subtitle: Text(message, maxLines: 3, overflow: TextOverflow.ellipsis),
          subtitleStyle: prego.textTheme.textSm.regular.copyWith(color: prego.colors.textSecondary),
        ),
      ),
    );
  }
}

class const SessionDetailErrorView({
  super.key,
  required final RemoteFailureReason reason,
  required final VoidCallback onRetry,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final loc = context.loc;
    return RemoteFailureView(
      reason: reason,
      title: loc.sessionDetailErrorTitle,
      retryLabel: loc.sessionDetailRetry,
      onRetry: onRetry,
    );
  }
}
