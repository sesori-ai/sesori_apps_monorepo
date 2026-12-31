import "markdown_code_block.dart";

/// [text] as ordinary words of a Markdown paragraph, on one line: hidden
/// characters written out and every mark escaped, so none of it turns into
/// formatting. For a harness's own wording beside a [markdownCodeBlock].
String markdownWords({required String text}) =>
    visibleText(text: text)
        .replaceAll(RegExp(r"\s+"), " ")
        .trim()
        .replaceAllMapped(RegExp(r"[!-/:-@\[-`{-~]"), (mark) => "\\${mark[0]}");
