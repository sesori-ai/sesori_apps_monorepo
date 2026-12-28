import "dart:async";
import "dart:math" as math;

import "package:cue/cue.dart";
import "package:flutter/gestures.dart" show kSecondaryButton;
import "package:liquid_glass_widgets/liquid_glass_widgets.dart";
import "package:material_ui/material_ui.dart";

import "../../icons/tabler_icons.g.dart";
import "../../interactions/prego_interaction_scope.dart";
import "../../motion/prego_pointer_motion.dart";
import "../../motion/prego_reduced_motion.dart";
import "../../theme/prego_glass.dart";
import "../../theme/prego_theme.dart";
import "../navigation/prego_nav_subtitle.dart";
import "anchored_flat_panel.dart";
import "anchored_spotlight_backdrop.dart";

/// A single entry in a [PregoAnchorMenu].
///
/// Entries are plain data, not pre-built widgets, so one call site renders
/// either the liquid-glass items ([GlassMenuItem] et al. on iOS) or flat
/// Material rows (Android) without the caller knowing which path is active.
sealed class const PregoMenuEntry();

/// A non-interactive section header, in spaced capitals on every path.
class const PregoMenuLabel({required final String text}) extends PregoMenuEntry {
  /// The look of every menu and picker section heading. A heading built
  /// outside a label, such as a menu title with an action beside it, takes this
  /// style and uppercases its text.
  static TextStyle textStyle(PregoDesignSystem prego) =>
      prego.textTheme.textXs.medium.copyWith(color: prego.colors.textSecondary, letterSpacing: 0.8);
}

/// A tappable menu row with a [title], optional [subtitle], an optional
/// leading glyph or widget, and an optional [trailing] mark or selected check.
/// Tapping runs [onTap] and dismisses the menu.
class const PregoMenuItem({
  required final String title,
  required final String? subtitle,
  required final bool isSelected,
  required final VoidCallback onTap,

  /// The key binding that runs the same action, as the host formats it for its
  /// platform (`⌘N`, `Ctrl+N`). Only a pointer menu draws it, and only a host
  /// with a real binding passes one.
  required final String? shortcutLabel,

  /// Identifies the rendered row, on whichever path builds it.
  final Key? key,

  /// Optional glyph shown before the title. Rendered identically on the glass
  /// and flat paths (muted to the secondary text colour).
  final IconData? leadingIcon,

  /// Optional caller-built mark shown before the title, for rows led by
  /// artwork a glyph cannot express (a brand logo). Occupies the same slot as
  /// [leadingIcon]; the caller sizes it.
  final Widget? leading,

  /// Optional caller-built mark at the trailing end of the row, for a value the
  /// row carries rather than an action it offers (a session's "+12 −2"). It
  /// takes the selected check's slot, so a row shows one or the other.
  final Widget? trailing,

  /// Whether the row can be picked. A disabled row keeps its place in the menu
  /// — so the reader still learns the option exists — but dims and ignores
  /// taps. Pair it with a [subtitle] saying why.
  final bool isEnabled = true,

  /// Gives an enabled row the dimmed title and leading mark of a disabled one
  /// while it stays tappable, and keeps its [subtitle] at full contrast: for an
  /// option that cannot be picked but answers a tap, for example with where to
  /// fix it. Pair it with a [subtitle] saying why.
  final bool looksUnavailable = false,

  /// Marks an action that destroys something the user cannot get back (delete,
  /// not archive). Tints the title and glyph with the error colour on both
  /// paths. Reach for it sparingly — a menu where several rows shout stops any
  /// of them being heard.
  final bool isDestructive = false,

  /// Marks a choice that trades safety for speed (approve everything). Tints
  /// the title and glyph with the warning colour on both paths.
  final bool isWarning = false,
}) extends PregoMenuEntry {
  this
    : assert(
        leadingIcon == null || leading == null,
        "A row leads with either a glyph or a custom widget, not both.",
      ),
      assert(!(isDestructive && isWarning), "A row is either destructive or a warning, not both."),
      assert(isEnabled || !looksUnavailable, "A disabled row already dims as a whole."),
      assert(trailing == null || !isSelected, "A row ends with either its own mark or the selected check, not both.");
}

/// A tappable menu row whose subtitle reports a [status] — a computer that is
/// online or not: the [PregoStatusLabel] dot before the [statusText]. Laid out
/// like a [PregoMenuItem] with a leading glyph and a subtitle; tapping runs
/// [onTap] and dismisses the menu.
///
/// Only a flat menu ([PregoAnchorMenu.flat]) can draw it: [GlassMenuItem]
/// takes its subtitle as plain text, with no room for the dot.
class const PregoMenuStatusItem({
  /// Identifies the rendered row.
  required final Key? key,
  required final String title,
  required final PregoNavStatus status,

  /// The [status] in words, which the dot only repeats.
  required final String statusText,
  required final IconData leadingIcon,
  required final bool isSelected,
  required final VoidCallback onTap,

  /// Shown at the row's end, before the selection check, such as a count.
  required final Widget? trailing,
}) extends PregoMenuEntry;

/// A thin separator line between entries.
class const PregoMenuDivider() extends PregoMenuEntry;

/// An escape hatch for a custom row (e.g. a search affordance pinned at the top
/// of the menu).
///
/// [builder] receives a `close` callback that dismisses the menu — use it to
/// collapse the popup before, say, raising a full-screen sheet.
class const PregoMenuCustom({
  required final Widget Function(BuildContext context, VoidCallback close) builder,

  /// The row's rendered height, which the caller must state.
  ///
  /// The glass popup lays itself out from declared row heights rather than by
  /// measuring (see [_glassItemHeight]), and it cannot measure a widget it did
  /// not build. Getting this wrong under-sizes the popup, so keep it in step
  /// with what [builder] returns. The flat path measures for real and ignores
  /// it.
  required final double height,
}) extends PregoMenuEntry;

/// Builds the trigger that opens the menu. [toggle] opens (or, on the glass
/// path, toggles) the popup — wire it to the trigger's tap handler.
typedef PregoMenuTriggerBuilder = Widget Function(BuildContext context, VoidCallback toggle);

/// Blurs and dims the page behind an open [PregoAnchorMenu], cutting a sharp
/// hole around the trigger so it stays legible and reads as lifted out of the
/// blur — the iOS context-menu treatment for a long-pressed list row.
///
/// Only the flat path can spotlight. The glass path's [GlassMenu] hides its own
/// trigger while the popup is up and morphs the popup out of the trigger's
/// bounds, so there is nothing left to keep sharp; [PregoAnchorMenu] asserts the
/// pairing rather than letting the option silently do nothing.
class const PregoMenuSpotlight({
  /// Corner radius of the sharp cut-out.
  required final double borderRadius,

  /// Shrinks the cut-out relative to the trigger's bounds. A full-width list row
  /// insets horizontally so the sharp region reads as a lifted card rather than
  /// a full-bleed band running into the screen edges.
  final EdgeInsets inset = EdgeInsets.zero,
}) {
  /// The region to keep sharp for a trigger occupying [triggerRect].
  ///
  /// An [inset] larger than the trigger would flip the rect inside out and hand
  /// a negative-size rect to the backdrop's cut-out and outline; the trigger's
  /// raw bounds win over the inset in that case.
  Rect resolveRect({required Rect triggerRect}) {
    final deflated = inset.deflateRect(triggerRect);
    return (deflated.width < 0 || deflated.height < 0) ? triggerRect : deflated;
  }

  /// The treatment for a long-pressed full-width list row: the cut-out is inset
  /// from the screen edges so the sharp region reads as a lifted card rather
  /// than a full-bleed band. One shared preset so every long-pressable row gets
  /// the identical spotlight.
  static const listRow = PregoMenuSpotlight(
    borderRadius: 16,
    inset: EdgeInsets.symmetric(horizontal: 8),
  );
}

/// Where a flat [PregoAnchorMenu] opens against its trigger. A secondary click
/// under [PregoInteractionMode.pointer] drops it from the pointer either way.
enum PregoMenuPlacement() {
  /// Centred on the trigger, a gap away from it toward whichever side has more
  /// room.
  besideTrigger,

  /// Right edges aligned, a gap below the trigger, flipping above only when it
  /// does not fit: a menu hung off a "⋯" button at a row's end.
  belowRightAligned,
}

/// A popup menu that anchors to its trigger, rendered platform-appropriately.
///
/// On Apple platforms it is the `liquid_glass_widgets` [GlassMenu] — the
/// iOS-26 liquid-glass popup that morphs out of the trigger. On Android, where
/// the glass shader + backdrop blur jank, it falls back to a flat Material panel
/// anchored to the trigger and animated with the `cue` package's spring physics
/// (a [CueModalTransition]) — same anchored-popup behaviour, zero shader cost.
///
/// The same [entriesBuilder] and [triggerBuilder] drive both paths; only the
/// rendering differs. See [glassEffectsEnabled] for the platform switch. Set [flat] to
/// force the flat/`cue` path on every platform (including Apple) — for a menu
/// paired with a flat trigger, where a glass popup would look out of place.
///
/// Under [PregoInteractionMode.pointer] the flat menu is a desktop one: compact
/// rows with their shortcuts, no [spotlight], and opened by a secondary click
/// it drops from the pointer instead of hanging off the trigger.
class const PregoAnchorMenu({
  super.key,

  /// Builds the tappable trigger. The provided callback opens the menu.
  required final PregoMenuTriggerBuilder triggerBuilder,

  /// Builds the menu contents, top to bottom. A builder rather than a list so
  /// a trigger hosted in a frequently-rebuilding row (a live-updating list
  /// tile) pays nothing for a closed menu: the flat path calls it only when the
  /// menu opens. The glass path materialises it at build time — [GlassMenu]
  /// takes its items up front.
  required final List<PregoMenuEntry> Function() entriesBuilder,

  /// Width of the open menu.
  final double menuWidth = 240,

  /// Caps how tall the open menu may grow; beyond it the rows scroll. Null (the
  /// default) lets the menu grow with its content, which both paths still bound
  /// to the room they have — the screen on the glass path, the space beside the
  /// trigger on the flat one.
  ///
  /// The menu measures its own rows, so a cap is a product decision ("don't let
  /// this swallow the screen"), never a guess at how tall the rows are. A menu
  /// shorter than its cap is sized exactly to its content, not padded out to it.
  final double? menuMaxHeight,

  /// Corner radius of the open menu.
  final double menuBorderRadius = 24,

  /// Minimum gap kept between the menu and the screen edges.
  final EdgeInsets menuScreenPadding = const EdgeInsets.all(12),

  /// Forces the flat/`cue` path on every platform when `true`. When `false`
  /// (the default) the path follows [glassEffectsEnabled] — glass on Apple,
  /// flat on Android.
  final bool flat = false,

  /// Where the flat menu opens against its trigger. Requires [flat] for
  /// anything but [PregoMenuPlacement.besideTrigger]; the glass menu places
  /// itself.
  final PregoMenuPlacement placement = PregoMenuPlacement.besideTrigger,

  /// Starts a scrollable flat menu at the bottom, keeping the last entries
  /// visible when the rows do not fit. Entries still render top to bottom in
  /// [entriesBuilder] order. Requires [flat]; the glass menu owns its scroll.
  final bool reverseScroll = false,

  /// When set, the open menu blurs and dims the page behind it while keeping the
  /// trigger sharp. Null (the default) leaves the backdrop untouched — right for
  /// a menu hung off a button, where the page behind it is not the subject.
  /// Requires [flat]; see [PregoMenuSpotlight].
  final PregoMenuSpotlight? spotlight,

  /// Where on the screen the reader sees what a flat menu acts on, read as it
  /// opens: for a trigger only part of which shows, or that shows elsewhere by
  /// then. The menu and its [spotlight] stand at the trigger's own bounds when
  /// this is null or answers null.
  final Rect? Function()? anchorRect,

  /// Called as a flat menu opens and closes, for a trigger that marks what the
  /// menu acts on.
  final ValueChanged<bool>? onOpenChanged,
}) extends StatefulWidget {
  this
    : assert(
        spotlight == null || flat,
        "A spotlight needs the flat path (flat: true): GlassMenu hides its trigger while the "
        "popup is up, so there is no trigger left to keep sharp.",
      ),
      assert(!reverseScroll || flat, "Reverse scrolling requires the flat menu path (flat: true)."),
      assert(
        placement == PregoMenuPlacement.besideTrigger || flat,
        "Only the flat menu path (flat: true) takes a placement; the glass menu places itself.",
      );

  @override
  State<PregoAnchorMenu> createState() => _PregoAnchorMenuState();
}

class _PregoAnchorMenuState() extends State<PregoAnchorMenu> {
  /// Drives the glass popup imperatively so a [PregoMenuCustom] entry can close
  /// the menu before escalating (e.g. into a full-screen sheet). `late` so it is
  /// only constructed when the glass path actually reads it — never on Android.
  late final GlassMenuController _glassController = GlassMenuController();

  /// Where the secondary click that is opening a pointer menu landed. Null for
  /// every other way in (a button press, the keyboard), which anchors the menu
  /// to its trigger.
  Offset? _secondaryPress;

  /// What [PregoAnchorMenu.anchorRect] answered as the menu opened.
  Rect? _anchorRect;

  @override
  Widget build(BuildContext context) {
    final useGlass = !widget.flat && glassEffectsEnabled();
    return useGlass ? _buildGlass(context) : _buildFlat(context);
  }

  // ── Glass path (Apple) ─────────────────────────────────────────────────────

  Widget _buildGlass(BuildContext context) {
    final entries = widget.entriesBuilder();
    return GlassMenu(
      controller: _glassController,
      menuWidth: widget.menuWidth,
      menuHeight: _glassHeight(context, entries: entries),
      menuBorderRadius: widget.menuBorderRadius,
      autoAdjustToScreen: true,
      // This bounded menu can scroll; dragging must not start the touch glow.
      glowOnTapOnly: true,
      menuPadding: widget.menuScreenPadding,
      settings: LiquidGlassSettings(glassColor: context.prego.colors.buttonGlassPrimaryBackground),
      triggerBuilder: widget.triggerBuilder,
      items: [for (final entry in entries) _glassEntry(context, entry: entry)],
    );
  }

  /// The fixed height to pin the glass popup at, or null to let it grow with its
  /// rows.
  ///
  /// [GlassMenu] has no notion of a maximum: a height either pins it (and it
  /// scrolls inside) or is absent (and it wraps its rows, bounded by the
  /// screen). [menuMaxHeight] is honoured by pinning it only once the rows
  /// actually outgrow the cap — below that the popup wraps them exactly, with no
  /// dead glass at the bottom.
  double? _glassHeight(BuildContext context, {required List<PregoMenuEntry> entries}) {
    final cap = widget.menuMaxHeight;
    if (cap == null) return null;
    // GlassMenu's own column chrome: 12px above the first row, 12px below the
    // last, 2px between neighbours.
    var natural = 24.0 + math.max(0, entries.length - 1) * 2.0;
    for (final entry in entries) {
      natural += _glassEntryHeight(context, entry: entry);
    }
    return natural > cap ? cap : null;
  }

  Widget _glassEntry(BuildContext context, {required PregoMenuEntry entry}) {
    final prego = context.prego;
    switch (entry) {
      case PregoMenuLabel(:final text):
        // GlassMenuLabel uppercases the title itself; we only supply the style.
        return GlassMenuLabel(
          title: text,
          style: PregoMenuLabel.textStyle(prego),
          height: _glassLabelHeight(context),
        );
      case PregoMenuItem(
        :final key,
        :final title,
        :final subtitle,
        :final isSelected,
        :final onTap,
        :final leadingIcon,
        :final leading,
        :final trailing,
        :final isEnabled,
        :final looksUnavailable,
        :final isDestructive,
        :final isWarning,
      ):
        return GlassMenuItem(
          key: key,
          title: title,
          subtitle: subtitle,
          isSelected: isSelected,
          enabled: isEnabled,
          height: _glassItemHeight(context, hasSubtitle: subtitle != null),
          // GlassMenuItem would paint a destructive row in Cupertino's system
          // red; the explicit style below keeps it on the design system's error
          // token instead. The flag still drives its press feedback.
          isDestructive: isDestructive,
          icon: _dimmedIf(
            dim: looksUnavailable,
            mark:
                leading ??
                (leadingIcon == null
                    ? null
                    : Icon(
                        leadingIcon,
                        size: PregoIconSize.md,
                        color: _iconColor(prego, isDestructive: isDestructive, isWarning: isWarning),
                      )),
          ),
          titleStyle: _dimmedStyleIf(
            dim: looksUnavailable,
            style: _titleStyle(prego, isDestructive: isDestructive, isWarning: isWarning),
          ),
          subtitleStyle: _subtitleStyle(prego),
          trailing: trailing ?? (isSelected ? _selectedCheck(prego) : null),
          onTap: onTap,
        );
      case PregoMenuStatusItem():
        throw UnsupportedError("A status row needs the flat menu path (flat: true).");
      case PregoMenuDivider():
        return const GlassMenuDivider(height: _glassDividerHeight);
      case PregoMenuCustom(:final builder, :final height):
        // Hosted in a GlassMenuLabel — the one non-interactive row GlassMenu
        // will take a height from. Handed back raw, the row would be budgeted at
        // GlassMenu's 44px fallback for widgets it does not recognise, which
        // under-sizes the popup. The label is pure chrome here (no title, no
        // padding of its own), so the custom widget renders unchanged.
        return GlassMenuLabel(
          height: height,
          horizontalPadding: 0,
          child: builder(context, _glassController.close),
        );
    }
  }

  // ── Flat path (Android) ────────────────────────────────────────────────────

  Widget _buildFlat(BuildContext context) {
    // ignore: no_slop_linter/avoid_interaction_mode_reads, pending: wrapper
    final pointer = PregoInteractionScope.of(context) == PregoInteractionMode.pointer;
    // Dimming the window to lift one row is a touch idiom.
    final spotlight = pointer ? null : widget.spotlight;
    // `cue` still imports the SDK Material library and reads its localizations.
    return PregoMenuOpenMotion(
      // ignore: deprecated_member_use
      builder: (context, instant, open) => MaterialUiCompatibilityBridge(
        child: CueModalTransition(
          barrierColor: Colors.transparent,
          motion: switch ((pointer, instant || prefersReducedMotion(context))) {
            (true, true) => CueMotion.none,
            (true, false) => const CueMotion.curved(pregoPointerEnterDuration, curve: pregoPointerEnterCurve),
            (false, _) => const Spring.smooth(),
          },
          reverseMotion: switch ((pointer, instant || prefersReducedMotion(context))) {
            (true, true) => CueMotion.none,
            (true, false) => const CueMotion.easeOut(Duration(milliseconds: 90)),
            (false, _) => const Spring.snappy(),
          },
          // No alignment: the panel positions itself from the trigger rect so it can
          // clamp to the screen edges, mirroring GlassMenu.autoAdjustToScreen.
          triggerBuilder: (context, showModal) {
            final trigger = widget.triggerBuilder(context, () {
              widget.onOpenChanged?.call(true);
              open(() {
                _anchorRect = widget.anchorRect?.call();
                unawaited(
                  showModal().whenComplete(() {
                    _secondaryPress = null;
                    widget.onOpenChanged?.call(false);
                  }),
                );
              });
            });
            if (!pointer) return trigger;
            return Listener(
              onPointerDown: (event) => _secondaryPress = event.buttons & kSecondaryButton != 0 ? event.position : null,
              child: trigger,
            );
          },
          builder: (context, triggerBounds) {
            final triggerRect = _anchorRect ?? triggerBounds;
            final panel = _flatPanel(context, triggerRect: triggerRect, compact: pointer);
            if (spotlight == null) return panel;
            // The backdrop is stacked here rather than passed as CueModalTransition's
            // `backdrop`, which is a plain widget and so cannot see the trigger rect
            // it must cut its hole around. Both children fill the route; the panel
            // paints last, over the blur.
            return Stack(
              fit: StackFit.expand,
              children: [
                AnchoredSpotlightBackdrop(
                  spotlightRect: spotlight.resolveRect(triggerRect: triggerRect),
                  borderRadius: spotlight.borderRadius,
                ),
                panel,
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _flatPanel(BuildContext context, {required Rect triggerRect, required bool compact}) {
    final entries = widget.entriesBuilder();
    final secondaryPress = _secondaryPress;
    final edgePadding = compact
        // Compact rows round their own highlight inside an even margin.
        ? const EdgeInsetsDirectional.all(_compactPanelPadding)
        : EdgeInsetsDirectional.only(
            top: entries.isEmpty || !_isItem(entries.first) ? 6 : 0,
            bottom: entries.isEmpty || !_isItem(entries.last) ? 6 : 0,
          );
    return AnchoredFlatPanel(
      triggerRect: secondaryPress == null ? triggerRect : secondaryPress & Size.zero,
      placement: secondaryPress != null
          ? AnchoredPanelPlacement.atCorner
          : switch (widget.placement) {
              PregoMenuPlacement.besideTrigger => AnchoredPanelPlacement.besideTrigger,
              PregoMenuPlacement.belowRightAligned => AnchoredPanelPlacement.belowRightAligned,
            },
      // A pointer menu's rows keep their shortcut and trailing glyphs on one
      // line, so it widens with its text; the phone's keeps its width.
      width: compact ? MediaQuery.textScalerOf(context).scale(widget.menuWidth) : widget.menuWidth,
      // The panel measures its rows for real, so the cap is all it needs: it
      // shrink-wraps below it and scrolls above it.
      maxHeight: widget.menuMaxHeight,
      borderRadius: compact ? _compactPanelRadius : widget.menuBorderRadius,
      screenPadding: widget.menuScreenPadding,
      reverseScroll: widget.reverseScroll,
      contentScrolls: false,
      // Menu items meet the panel clip so their ink reaches its outer edges.
      // Labels, dividers, and custom content keep the original edge breathing
      // room when they bookend the menu.
      childBuilder: (context, close) => Padding(
        padding: edgePadding,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final entry in entries) _flatEntry(context, entry: entry, close: close, compact: compact),
          ],
        ),
      ),
    );
  }

  Widget _flatEntry(
    BuildContext context, {
    required PregoMenuEntry entry,
    required VoidCallback close,
    required bool compact,
  }) {
    final prego = context.prego;
    switch (entry) {
      case PregoMenuLabel(:final text):
        return Padding(
          padding: compact
              ? const EdgeInsetsDirectional.fromSTEB(_compactRowInset, 6, _compactRowInset, 2)
              : const EdgeInsetsDirectional.fromSTEB(16, 8, 16, 4),
          // Uppercased to match GlassMenuLabel on the glass path.
          child: Text(text.toUpperCase(), style: PregoMenuLabel.textStyle(prego)),
        );
      case PregoMenuItem(
        :final key,
        :final title,
        :final subtitle,
        :final isSelected,
        :final onTap,
        :final shortcutLabel,
        :final leadingIcon,
        :final leading,
        :final trailing,
        :final isEnabled,
        :final looksUnavailable,
        :final isDestructive,
        :final isWarning,
      ):
        return _FlatMenuTile(
          key: key,
          title: title,
          subtitle: subtitle,
          subtitleStatus: null,
          isSelected: isSelected,
          compact: compact,
          shortcutLabel: compact ? shortcutLabel : null,
          leadingIcon: leadingIcon,
          leading: leading,
          trailing: trailing,
          isEnabled: isEnabled,
          looksUnavailable: looksUnavailable,
          isDestructive: isDestructive,
          isWarning: isWarning,
          onTap: () {
            close();
            onTap();
          },
        );
      case PregoMenuStatusItem(
        :final key,
        :final title,
        :final status,
        :final statusText,
        :final leadingIcon,
        :final isSelected,
        :final onTap,
        :final trailing,
      ):
        return _FlatMenuTile(
          key: key,
          title: title,
          subtitle: statusText,
          subtitleStatus: status,
          isSelected: isSelected,
          compact: compact,
          shortcutLabel: null,
          leadingIcon: leadingIcon,
          trailing: trailing,
          isEnabled: true,
          looksUnavailable: false,
          isDestructive: false,
          isWarning: false,
          onTap: () {
            close();
            onTap();
          },
        );
      case PregoMenuDivider():
        return Divider(
          height: compact ? 9 : 12,
          thickness: 0.5,
          indent: compact ? 0 : 8,
          endIndent: compact ? 0 : 8,
          color: prego.colors.borderSecondary,
        );
      case PregoMenuCustom(:final builder):
        return builder(context, close);
    }
  }
}

/// The compact pointer menu's chrome: a tight panel whose rows round their own
/// highlight, as a desktop menu's do.
const double _compactPanelRadius = PregoRadius.lg;
const double _compactPanelPadding = 4;
const double _compactRowInset = 10;

/// Whether [entry] is a tappable row, whose ink meets the panel's edge.
bool _isItem(PregoMenuEntry entry) => entry is PregoMenuItem || entry is PregoMenuStatusItem;

/// A single flat menu row — the Android counterpart of [GlassMenuItem], styled
/// to match its glass sibling (same 44px min height, title/subtitle/check layout).
///
/// [compact] is the pointer presentation: a 30px row with a smaller glyph and a
/// trailing [shortcutLabel].
class const _FlatMenuTile({
  super.key,
  required final String title,
  required final String? subtitle,

  /// Leads the [subtitle] with its status dot; a plain subtitle when null.
  required final PregoNavStatus? subtitleStatus,
  required final bool isSelected,
  required final bool compact,
  required final String? shortcutLabel,
  required final VoidCallback onTap,
  required final bool isEnabled,
  required final bool looksUnavailable,
  required final bool isDestructive,
  required final bool isWarning,
  final IconData? leadingIcon,
  final Widget? leading,
  final Widget? trailing,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final prego = context.prego;
    final subtitle = this.subtitle;
    final shortcutLabel = this.shortcutLabel;
    final leadingIcon = this.leadingIcon;
    final leading = this.leading;
    final trailing = this.trailing;
    return Opacity(
      opacity: isEnabled ? 1 : _dimmedOpacity,
      child: SelectionContainer.disabled(
        child: InkWell(
          mouseCursor: WidgetStateMouseCursor.clickable,
          onTap: isEnabled ? onTap : null,
          // The enclosing Material clips the menu to its configured radius. A
          // second radius here would round the shared edges between adjacent rows;
          // compact rows sit apart inside the panel's margin and round their own.
          borderRadius: BorderRadius.circular(compact ? PregoRadius.sm : 0),
          child: ConstrainedBox(
            // 54px is the Figma touch target; a pointer needs no more than 30.
            constraints: BoxConstraints(minHeight: compact ? 30 : 54),
            child: Padding(
              padding: compact
                  ? const EdgeInsets.symmetric(horizontal: _compactRowInset, vertical: 5)
                  : const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: Row(
                children: [
                  if (leading != null) ...[
                    ?_dimmedIf(dim: looksUnavailable, mark: leading),
                    SizedBox(width: compact ? 8 : 12),
                  ] else if (leadingIcon != null) ...[
                    ?_dimmedIf(
                      dim: looksUnavailable,
                      mark: Icon(
                        leadingIcon,
                        size: compact ? 16 : 20,
                        color: _iconColor(prego, isDestructive: isDestructive, isWarning: isWarning),
                      ),
                    ),
                    SizedBox(width: compact ? 8 : 12),
                  ],
                  Expanded(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: _dimmedStyleIf(
                            dim: looksUnavailable,
                            style: _titleStyle(prego, isDestructive: isDestructive, isWarning: isWarning),
                          ),
                        ),
                        if (subtitle != null && subtitle.isNotEmpty)
                          switch (subtitleStatus) {
                            final status? => PregoStatusLabel(
                              status: status,
                              text: subtitle,
                              style: _subtitleStyle(prego),
                              maxLines: 1,
                            ),
                            null => Text(
                              subtitle,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: _subtitleStyle(prego),
                            ),
                          },
                      ],
                    ),
                  ),
                  if (shortcutLabel != null) ...[
                    const SizedBox(width: 12),
                    Text(shortcutLabel, style: _subtitleStyle(prego)),
                  ],
                  if (trailing != null) ...[
                    const SizedBox(width: 12),
                    trailing,
                  ],
                  if (isSelected) ...[
                    const SizedBox(width: 8),
                    _selectedCheck(prego),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// ── Shared entry styling (keeps the glass and flat paths visually identical) ──

/// How far a row that cannot be picked is dimmed — GlassMenuItem's own
/// disabled opacity, so both paths read the same.
const double _dimmedOpacity = 0.4;

/// [mark] dimmed like a disabled row's when [dim] holds.
Widget? _dimmedIf({required bool dim, required Widget? mark}) =>
    dim && mark != null ? Opacity(opacity: _dimmedOpacity, child: mark) : mark;

/// [style] with its colour dimmed like a disabled row's when [dim] holds.
TextStyle _dimmedStyleIf({required bool dim, required TextStyle style}) =>
    dim ? style.copyWith(color: style.color?.withValues(alpha: _dimmedOpacity)) : style;

// ── Glass row heights ────────────────────────────────────────────────────────
//
// [GlassMenu] never measures its rows: it lays the popup out from the heights
// its items *declare* (`GlassMenuItem.height` and friends), falling back to a
// guess at the text height — `fontSize × 1.2` per line, floored at a 44px touch
// target — when a row leaves that height at its default. The design system's
// rows are taller than that guess: `textSm` sits in a 20px line box and `textXs`
// in an 18px one, so a title-plus-subtitle row really occupies 54px against a
// guessed 47.
//
// Under-declaring is not just a cosmetic under-size. Those same heights are what
// GlassMenu sums to size the popup, what it uses to place the selection pill,
// and — for a popup short enough not to scroll — what it does index arithmetic
// over to decide which row a tap landed on. Guess low and the last row is
// clipped with no way to scroll to it, and taps near a row's lower edge fire the
// row *below* the one under the finger.
//
// So every row we hand GlassMenu declares its true height, computed here from
// the very styles the row is rendered with. `prego_anchor_menu_test` pins each
// declaration against the height the row actually renders at, so a package
// upgrade that changes a row's chrome fails there rather than in the field.

/// Height of a [PregoMenuItem]'s glass row: [GlassMenuItem]'s 8px of padding
/// above and below a title, plus a subtitle line when it carries one.
double _glassItemHeight(BuildContext context, {required bool hasSubtitle}) {
  const verticalPadding = 16.0;
  final prego = context.prego;
  var text = _lineHeight(context, style: _titleStyle(prego, isDestructive: false, isWarning: false));
  if (hasSubtitle) text += _lineHeight(context, style: _subtitleStyle(prego));
  // Never below the 44px touch target GlassMenuItem floors its rows at.
  return math.max(44, verticalPadding + text);
}

/// Height of a [PregoMenuLabel]'s glass row. [GlassMenuLabel] pins its box to
/// the declared height, so it must clear the label's line box — at a large text
/// scale that outgrows the 30px the package would otherwise assume.
double _glassLabelHeight(BuildContext context) =>
    math.max(30, _lineHeight(context, style: PregoMenuLabel.textStyle(context.prego)));

/// Height of a [PregoMenuDivider]'s glass row — [GlassMenuDivider]'s own
/// default, named so the height budget can account for it.
const double _glassDividerHeight = 12;

/// The height [GlassMenu] will budget for [entry] — which is exactly the height
/// the row renders at, because every row above declares its own.
///
/// Exposed (via [debugGlassEntryHeight]) to the test that pins each declaration
/// against the rendered row.
double _glassEntryHeight(BuildContext context, {required PregoMenuEntry entry}) => switch (entry) {
  PregoMenuLabel() => _glassLabelHeight(context),
  PregoMenuItem(:final subtitle) => _glassItemHeight(context, hasSubtitle: subtitle != null),
  PregoMenuStatusItem() => _glassItemHeight(context, hasSubtitle: true),
  PregoMenuDivider() => _glassDividerHeight,
  PregoMenuCustom(:final height) => height,
};

@visibleForTesting
double debugGlassEntryHeight(BuildContext context, {required PregoMenuEntry entry}) =>
    _glassEntryHeight(context, entry: entry);

/// The vertical space one line of [style] occupies, at the reader's text scale.
/// Prego's styles set an explicit line height, so the line box is exactly the
/// scaled font size times that factor — no font-metric guesswork.
double _lineHeight(BuildContext context, {required TextStyle style}) {
  final fontSize = style.fontSize;
  final height = style.height;
  if (fontSize == null || height == null) {
    throw StateError('Prego menu text styles must declare font size and height.');
  }
  return MediaQuery.textScalerOf(context).scale(fontSize) * height;
}

// ── Shared entry styling, cont. ──────────────────────────────────────────────

TextStyle _titleStyle(PregoDesignSystem prego, {required bool isDestructive, required bool isWarning}) =>
    // ignore: no_slop_linter/avoid_interaction_mode_reads, pending: metrics
    (prego.isDesktopScale ? prego.textTheme.textSm.regular : prego.textTheme.textSm.medium).copyWith(
      color: isDestructive
          ? prego.colors.fgErrorPrimary
          : isWarning
          ? prego.colors.textWarningPrimary
          : prego.colors.textPrimary,
    );

Color _iconColor(PregoDesignSystem prego, {required bool isDestructive, required bool isWarning}) => isDestructive
    ? prego.colors.fgErrorPrimary
    : isWarning
    ? prego.colors.fgWarningPrimary
    : prego.colors.textSecondary;

TextStyle _subtitleStyle(PregoDesignSystem prego) =>
    prego.textTheme.textXs.regular.copyWith(color: prego.colors.textSecondary);

Widget _selectedCheck(PregoDesignSystem prego) =>
    Icon(TablerRegular.check, size: PregoIconSize.sm, color: prego.colors.bgBrandSolid);
