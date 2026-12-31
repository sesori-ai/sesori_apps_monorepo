/// Characters that show nothing or change the order of the text around them:
/// control characters except tab and line feed, and everything Unicode calls
/// format, line or paragraph separator, or ignorable.
final RegExp _hidden = RegExp(r"[^\P{Cc}\t\n]|[\p{Cf}\p{Zl}\p{Zp}\p{Default_Ignorable_Code_Point}]", unicode: true);

/// [text] as a Markdown code block that shows it character for character.
/// Permission descriptions are Markdown, and what a harness asks to run is
/// not. Hidden characters are written out, such as `⟨U+202E⟩`.
///
/// Indented rather than fenced: nothing in [text] can close it, and its first
/// line still sums up the request where only one line is shown. Blank text
/// stays empty: it has nothing to show.
String markdownCodeBlock({required String text}) {
  final visible = text.replaceAll("\r\n", "\n").replaceAllMapped(_hidden, (match) {
    final rune = match.input.substring(match.start, match.end).runes.single;
    return "⟨U+${rune.toRadixString(16).toUpperCase().padLeft(4, "0")}⟩";
  });
  return visible.trim().isEmpty ? "" : visible.split("\n").map((line) => "    $line").join("\n");
}
