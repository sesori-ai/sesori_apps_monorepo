import "package:markdown/markdown.dart" as md;
import "package:material_ui/material_ui.dart";

import "../theme/font/prego_text_theme.dart";

/// Text that may carry Markdown inline code, such as a harness's setup hint
/// naming a command: the code shows in monospace without its backticks, and
/// any other Markdown reads as its words.
class const PregoInlineCodeText({super.key, required final String text, final TextStyle? style})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final code = (style ?? DefaultTextStyle.of(context).style).monospace;
    final nodes = md.Document(encodeHtml: false).parseInline(text);
    return Text.rich(
      TextSpan(
        children: [for (final node in nodes) _span(node: node, code: code)],
      ),
      style: style,
    );
  }

  static InlineSpan _span({required md.Node node, required TextStyle code}) => switch (node) {
    md.Element(tag: "code") => TextSpan(text: node.textContent, style: code),
    md.Element(:final children) => TextSpan(
      children: [for (final child in children ?? const <md.Node>[]) _span(node: child, code: code)],
    ),
    _ => TextSpan(text: node.textContent),
  };
}
