import "package:material_ui/material_ui.dart";
import "package:theme_prego/module_prego.dart";

/// Colours for a unified diff shown in a markdown fence, derived from Prego's
/// status and neutral tokens so both themes follow the palette.
class const DiffTheme._({required final PregoColors colors}) {
  factory of(BuildContext context) => DiffTheme._(colors: context.prego.colors);

  /// A changed line is tinted, not filled, so its text stays the loudest thing.
  static const double _lineTint = 0.1;

  static const double _wordTint = 0.3;

  // ── Lines ─────────────────────────────────────────────────────────────

  Color get addedBg => colors.fgSuccessPrimary.withValues(alpha: _lineTint);

  Color get removedBg => colors.fgErrorPrimary.withValues(alpha: _lineTint);

  Color get contextBg => Colors.transparent;

  /// The words a changed line changed, tinted stronger than their line.
  Color get addedWordBg => colors.fgSuccessPrimary.withValues(alpha: _wordTint);

  Color get removedWordBg => colors.fgErrorPrimary.withValues(alpha: _wordTint);

  /// The 2-point bar at a changed line's left edge.
  Color get addedBar => colors.fgSuccessPrimary;

  Color get removedBar => colors.fgErrorPrimary;

  // ── Text ──────────────────────────────────────────────────────────────

  /// A hunk header such as `@@ -1,2 +1,2 @@`.
  Color get hunkHeaderText => colors.textTertiary;

  Color get prefixText => colors.textTertiary;
}
