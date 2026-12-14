/// A fence longer than any backtick run in [text], so the text stays
/// verbatim inside it.
String markdownFence({required String text}) {
  final longestRun = RegExp("`+").allMatches(text).fold(0, (longest, match) {
    final length = match.end - match.start;
    return length > longest ? length : longest;
  });
  return "`" * (longestRun < 3 ? 3 : longestRun + 1);
}

/// [text] in a Markdown code block.
String markdownFenced({required String text}) {
  final fence = markdownFence(text: text);
  return "$fence\n$text\n$fence";
}
