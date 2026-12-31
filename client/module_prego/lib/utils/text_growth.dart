import "package:flutter/widgets.dart";

extension TextGrowth on TextScaler {
  /// How many times larger text in [style] is drawn, for sizing what holds it.
  ///
  /// [scale] takes font sizes only: Android enlarges small text more than large
  /// text, so a width or a height given to it comes back almost as it was.
  double growthOf({required TextStyle style}) {
    final fontSize = style.fontSize ?? kDefaultFontSize;
    return scale(fontSize) / fontSize;
  }

  /// How tall one line of a text field in [style] is.
  double lineHeightOf({required TextStyle style}) {
    final painter = TextPainter(
      text: TextSpan(style: style),
      strutStyle: StrutStyle.fromTextStyle(style, forceStrutHeight: true),
      textDirection: TextDirection.ltr,
      textScaler: this,
    );
    final height = painter.preferredLineHeight;
    painter.dispose();
    return height;
  }
}
