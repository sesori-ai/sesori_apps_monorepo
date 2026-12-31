import "package:material_ui/material_ui.dart";

import "../../theme/prego_theme.dart";
import "../prego_kept_suffix_text.dart";

/// The centred title block of the app's top navigation bar, matching the
/// `PregoTopNavigation` Figma component (node 338:3274, style "Glass", type
/// "Middle Title").
///
/// Renders [title] in `text-lg / bold / text-primary` with an optional
/// [subtitle] in `text-xs / medium / text-tertiary` on a centred second line.
/// Both lines are centred and clipped to a single ellipsised line.
///
/// This is the top bar's centred title; the sheet header uses its own bolder,
/// leading-or-centred title block (see [PregoTopNavigationSheets]).
///
/// Used by [PregoTopNavigation] to render its fixed inline title, so the bar
/// title looks identical wherever the bar appears (including inside
/// [PregoGlassScaffold], which builds its bar from [PregoTopNavigation]).
class const PregoNavTitle({
  super.key,

  /// Primary title text.
  required final String title,

  /// Optional mark before the title, such as a status dot; the pair is centred.
  required final Widget? leading,

  /// Optional muted second line. A `null` or empty value renders the title on
  /// its own.
  final String? subtitle,

  /// Kept whole when a long [title] ending with it is cut (see
  /// [PregoKeptSuffixText]); null cuts the title at its end.
  required final String? titleKeptSuffix,
}) extends StatelessWidget {
  /// Line-height multiplier for a two-line title/subtitle block, overriding the
  /// design tokens' body-text leading (`text-lg` 1.56×, `text-xs` 1.5×).
  ///
  /// Those tokens are tuned for paragraph spacing; in this fixed-height bar they
  /// are pure dead space. With them, a title + subtitle stack measures
  /// 28 + 18 = 46pt of the 54pt bar (`PregoTopNavigation.barHeight`), so
  /// Android's slightly taller text metrics or a larger text scale tip the
  /// [Column] into a bottom overflow. These are centred single lines, so a
  /// normal single-line leading (≈ the font's natural height) looks identical
  /// glyph-wise while bringing the stack to ~(18 + 12) ×1.25 = 37.5pt, clearing
  /// the bar with margin on every platform.
  static const double _lineHeight = 1.25;

  static const double _singleLineHeight = 1.2;

  /// The largest text scale at which the title on its own still fits the 54pt
  /// bar: 18 × 1.2 × 2.5 = 54pt. Any larger, the bar would cut its letters.
  static const double _singleLineMaxTextScale = 2.5;

  /// The largest text scale at which the two-line block still fits the 54pt
  /// bar: (18 + 12) × 1.25 × 1.4 = 52.5pt.
  static const double _twoLineMaxTextScale = 1.4;

  @override
  Widget build(BuildContext context) {
    final prego = context.prego;
    final subtitle = this.subtitle;
    final leading = this.leading;
    final text = PregoKeptSuffixText(
      text: title,
      keptSuffix: titleKeptSuffix,
      style: prego.textTheme.textLg.bold.copyWith(
        color: prego.colors.textPrimary,
        height: subtitle == null || subtitle.isEmpty ? _singleLineHeight : _lineHeight,
      ),
      textAlign: TextAlign.center,
    );
    final titleText = leading == null
        ? text
        : Row(
            mainAxisSize: MainAxisSize.min,
            spacing: PregoSpacing.sm,
            children: [
              leading,
              Flexible(child: text),
            ],
          );
    // A single line should receive the toolbar's bounds directly, rather than
    // an unbounded vertical constraint from a Column at large text scales.
    if (subtitle == null || subtitle.isEmpty) {
      return MediaQuery.withClampedTextScaling(maxScaleFactor: _singleLineMaxTextScale, child: titleText);
    }

    return MediaQuery.withClampedTextScaling(
      maxScaleFactor: _twoLineMaxTextScale,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          titleText,
          Text(
            subtitle,
            style: prego.textTheme.textXs.medium.copyWith(color: prego.colors.textTertiary, height: _lineHeight),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}
