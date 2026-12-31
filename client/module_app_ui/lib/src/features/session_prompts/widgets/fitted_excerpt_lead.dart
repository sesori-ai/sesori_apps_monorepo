import "package:material_ui/material_ui.dart";

/// [before] cut from its start, behind an ellipsis, to at most [width], so
/// the match after it stays in view in any script and at any text size.
String fittedExcerptLead({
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
    // On to the next word, if there is one.
    final word = before.trimRight().indexOf(" ", cut);
    return "…${before.substring(word < 0 ? cut : word).trimLeft()}";
  } finally {
    painter.dispose();
  }
}

/// [before] whole if [match] shows after it within [maxLines] lines of
/// [maxWidth], else cut to one line's width, as at large text sizes.
String excerptLeadWithin({
  required BuildContext context,
  required String before,
  required String match,
  required TextStyle style,
  required TextStyle matchStyle,
  required double maxWidth,
  required int maxLines,
}) {
  final painter = TextPainter(
    text: TextSpan(
      text: before,
      style: style,
      children: [TextSpan(text: match, style: matchStyle)],
    ),
    textDirection: Directionality.of(context),
    textScaler: MediaQuery.textScalerOf(context),
    maxLines: maxLines,
  )..layout(maxWidth: maxWidth);
  final fits = !painter.didExceedMaxLines;
  painter.dispose();
  return fits ? before : fittedExcerptLead(context: context, before: before, style: style, width: maxWidth);
}
