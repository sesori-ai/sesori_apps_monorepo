/// Characters that show nothing, look like a space without being one, or change
/// the order of the text around them: control characters except tab and line
/// feed, spaces except the ordinary one, the blank braille pattern, and
/// everything Unicode calls format, line or paragraph separator, or ignorable.
final RegExp _hidden = RegExp(
  r"[^\P{Cc}\t\n]|[^\P{Zs} ]|[\u2800\p{Cf}\p{Zl}\p{Zp}\p{Default_Ignorable_Code_Point}]",
  unicode: true,
);

/// [text] with its hidden characters written out, such as `⟨U+202E⟩`, so it
/// can't look different from what it is.
String visibleText({required String text}) => text.replaceAll("\r\n", "\n").replaceAllMapped(_hidden, (match) {
  final rune = match.input.substring(match.start, match.end).runes.single;
  return "⟨U+${rune.toRadixString(16).toUpperCase().padLeft(4, "0")}⟩";
});

/// [text] as a Markdown code block that shows it character for character, as
/// [visibleText]. Permission descriptions are Markdown, and what a harness asks
/// to run is not.
///
/// Indented rather than fenced: nothing in [text] can close it, and its first
/// line still sums up the request where only one line is shown. Blank text
/// stays empty: it has nothing to show.
///
/// The one exception is a table divider such as `-|-` in the first two lines
/// with text: the app's reader would take the block for a table and drop cells,
/// so its `|` is written out like a hidden character. Later ones are safe: the
/// code block has started by then.
String markdownCodeBlock({required String text}) {
  final lines = visibleText(text: text).split("\n");
  final first = lines.indexWhere((line) => line.trim().isNotEmpty);
  if (first < 0) return "";
  for (var i = first; i < lines.length && i <= first + 1; i++) {
    if (_tableDivider.hasMatch(lines[i])) lines[i] = lines[i].replaceAll("|", "⟨U+007C⟩");
  }
  return lines.map((line) => "    $line").join("\n");
}

final RegExp _tableDivider = RegExp(r"^(?=.*-)(?=.*\|)[-:| \t]+$");
