import "package:material_ui/material_ui.dart";
import "package:sesori_dart_core/sesori_dart_core.dart";
import "package:sesori_shared/sesori_shared.dart" show CommandInvocation, SessionPromptExcerpt;
import "package:theme_prego/module_prego.dart";

import "../../../extensions/build_context_x.dart";
import "../../../extensions/command_source_x.dart";

const double _kVerticalPadding = PregoSpacing.md;
const double _kRailX = PregoSpacing.xl + 4;
const double _kFollowUpIndent = PregoSpacing.xl;
const double _kExcerptGap = PregoSpacing.xxs;

double _lineExtent({required TextScaler textScaler}) => textScaler.scale(_kTextSize) * _kLineHeight / _kTextSize;

/// The fixed height of every [PromptSpineRow] at [textScaler]: one line of
/// its text plus padding. Fixed, so the list can place a row by arithmetic.
double promptRowExtent({required TextScaler textScaler}) => _lineExtent(textScaler: textScaler) + _kVerticalPadding * 2;

/// What a row grown to show its search excerpt adds to [promptRowExtent].
double promptExcerptExtent({required TextScaler textScaler}) =>
    textScaler.scale(_kExcerptSize) * _kExcerptLineHeight / _kExcerptSize + _kExcerptGap;

const double _kTextSize = 14;
const double _kLineHeight = 20;
const double _kExcerptSize = 12;
const double _kExcerptLineHeight = 18;

/// The most of the excerpt's line the words before its match may take.
const double _kExcerptLeadShare = 0.6;

/// One prompt on the Prompts screen: a dot on the spine rail that runs down
/// the list, then its number, its first line and its time. A follow-up's dot
/// sits indented off the rail, smaller and fainter, under the prompt it joined.
/// A command, skill or MCP prompt the user ran shows as its card names it: the
/// kind's icon, `/name`, then its arguments. A search match adds a second line:
/// the words around it, highlighted.
class const PromptSpineRow({
  super.key,
  required final TranscriptPromptEntry entry,

  /// Whether to show the time cell at all; false when nothing in the list has
  /// a time.
  required final bool showsTime,

  /// Whether this is the prompt the screen opened on, which keeps a tint.
  required final bool highlighted,

  /// Where the search found this prompt; null while not searching.
  required final SessionPromptExcerpt? excerpt,

  /// How far [excerpt] has faded in, from 0 to 1, while the row grows to
  /// show it. The list sets the row's height; whatever does not fit is cut.
  required final double grown,

  /// Whether a tap is still loading the transcript up to this prompt, which
  /// shows a spinner beside its text.
  required final bool loading,
  required final VoidCallback onTap,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final prego = context.prego;
    final colors = prego.colors;
    final loc = context.loc;
    final isFollowUp = entry is TranscriptPromptFollowUp;
    final invocation = entry.invocation;
    final arguments = entry.text;
    final text = switch (invocation) {
      CommandInvocation(:final name, :final source) => [
        loc.invocationCardSemantics(source.name, name),
        ?arguments,
      ].join(", "),
      null => arguments ?? loc.transcriptStickyPromptAttachment,
    };
    final time = switch (entry.createdAt) {
      final createdAt? when showsTime => context.formatTimeOfDay(createdAt),
      _ => null,
    };
    final number = entry.number;
    final excerpt = this.excerpt;
    final label = [
      ?number?.toString(),
      isFollowUp ? loc.transcriptPromptsFollowUp(text) : text,
      if (excerpt != null) "${excerpt.before}${excerpt.match}${excerpt.after}",
      ?time,
    ].join(", ");
    final dotSize = isFollowUp ? 5.0 : 7.0;
    final dotX = isFollowUp ? _kRailX + _kFollowUpIndent : _kRailX;
    final excerptStyle = prego.textTheme.textXs.regular.copyWith(color: colors.textTertiary);
    final textStyle = prego.textTheme.textSm.regular.copyWith(
      color: isFollowUp ? colors.textSecondary : colors.textPrimary,
    );
    // The row is a control: a page drag selects around it, never its labels.
    return SelectionContainer.disabled(
      child: Semantics(
        container: true,
        button: true,
        label: label,
        // Announced as the spinner shows, so a long load does not seem ignored.
        value: loading ? loc.transcriptPromptsLoading : null,
        liveRegion: loading,
        hint: loc.transcriptStickyPromptJumpHint,
        onTap: onTap,
        excludeSemantics: true,
        child: Material(
          color: highlighted ? colors.bgSecondary : Colors.transparent,
          child: InkWell(
            mouseCursor: WidgetStateMouseCursor.clickable,
            onTap: onTap,
            child: Stack(
              children: [
                PositionedDirectional(
                  start: _kRailX,
                  top: 0,
                  bottom: 0,
                  child: SizedBox(width: 1, child: ColoredBox(color: colors.borderSecondary)),
                ),
                PositionedDirectional(
                  start: dotX + 0.5 - dotSize / 2,
                  top: _kVerticalPadding,
                  height: _lineExtent(textScaler: MediaQuery.textScalerOf(context)),
                  child: Center(
                    child: Container(
                      width: dotSize,
                      height: dotSize,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: isFollowUp ? colors.fgQuaternary : colors.fgTertiary,
                      ),
                    ),
                  ),
                ),
                // Laid out at full height from the top, so a row the list is
                // still growing or folding away cuts its bottom rather than
                // squeezing its lines.
                PositionedDirectional(
                  start: dotX + PregoSpacing.xl,
                  end: PregoSpacing.xl,
                  top: _kVerticalPadding,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          if (number != null)
                            Padding(
                              padding: const EdgeInsetsDirectional.only(end: PregoSpacing.md),
                              child: Text(
                                "$number",
                                style: prego.textTheme.textSm.medium.copyWith(color: colors.textTertiary),
                              ),
                            ),
                          if (invocation != null)
                            Padding(
                              padding: const EdgeInsetsDirectional.only(end: PregoSpacing.xs),
                              child: Icon(invocation.source.icon, size: PregoIconSize.sm, color: colors.textTertiary),
                            ),
                          Expanded(
                            child: switch (invocation) {
                              CommandInvocation(:final name) => Text.rich(
                                TextSpan(
                                  children: [
                                    TextSpan(
                                      text: "/$name",
                                      style: const TextStyle(fontWeight: FontWeight.w500),
                                    ),
                                    if (arguments != null) TextSpan(text: " $arguments"),
                                  ],
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: textStyle,
                              ),
                              null => Text(text, maxLines: 1, overflow: TextOverflow.ellipsis, style: textStyle),
                            },
                          ),
                          if (loading)
                            Padding(
                              padding: const EdgeInsetsDirectional.only(start: PregoSpacing.lg),
                              child: SizedBox.square(
                                dimension: _lineExtent(textScaler: MediaQuery.textScalerOf(context)),
                                child: const PregoActivityIndicator(color: null),
                              ),
                            ),
                          if (time != null)
                            Padding(
                              padding: const EdgeInsetsDirectional.only(start: PregoSpacing.lg),
                              child: Text(
                                time,
                                style: prego.textTheme.textSm.regular.copyWith(color: colors.textTertiary),
                              ),
                            ),
                        ],
                      ),
                      if (excerpt != null && grown > 0)
                        Padding(
                          padding: const EdgeInsetsDirectional.only(top: _kExcerptGap),
                          child: Opacity(
                            opacity: grown,
                            child: LayoutBuilder(
                              builder: (context, constraints) => Text.rich(
                                TextSpan(
                                  children: [
                                    TextSpan(
                                      text: _fittedLead(
                                        context: context,
                                        before: excerpt.before,
                                        style: excerptStyle,
                                        width: constraints.maxWidth * _kExcerptLeadShare,
                                      ),
                                    ),
                                    TextSpan(
                                      text: excerpt.match,
                                      style: TextStyle(
                                        color: colors.textPrimary,
                                        fontWeight: FontWeight.w600,
                                        backgroundColor: colors.bgBrandSecondary,
                                      ),
                                    ),
                                    TextSpan(text: excerpt.after),
                                  ],
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: excerptStyle,
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// [before] cut from its start, behind an ellipsis, to at most [width], so
  /// the match after it stays on the excerpt's line in any script and at any
  /// text size.
  static String _fittedLead({
    required BuildContext context,
    required String before,
    required TextStyle style,
    required double width,
  }) {
    final direction = Directionality.of(context);
    final painter = TextPainter(
      text: TextSpan(text: before, style: style),
      textDirection: direction,
      textScaler: MediaQuery.textScalerOf(context),
      maxLines: 1,
    )..layout();
    try {
      if (painter.width <= width) return before;
      // The text's start is on the left for left-to-right, on the right else.
      final x = direction == TextDirection.ltr ? painter.width - width : width;
      final cut = painter.getPositionForOffset(Offset(x, painter.height / 2)).offset;
      return "…${before.substring(cut).trimLeft()}";
    } finally {
      painter.dispose();
    }
  }
}
