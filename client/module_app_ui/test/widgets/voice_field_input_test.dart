import "package:flutter/widgets.dart";
import "package:flutter_test/flutter_test.dart";
import "package:sesori_app_ui/src/widgets/voice_field_input.dart";

void main() {
  /// [text] with `|` for the cursor, or `[` and `]` around a selection.
  TextEditingValue value(String text) {
    final plain = text.replaceAll(RegExp(r"[|\[\]]"), "");
    if (text.contains("[")) {
      return TextEditingValue(
        text: plain,
        selection: TextSelection(baseOffset: text.indexOf("["), extentOffset: text.indexOf("]") - 1),
      );
    }
    final cursor = text.indexOf("|");
    return TextEditingValue(
      text: plain,
      selection: TextSelection.collapsed(offset: cursor),
    );
  }

  for (final (name, before, after) in [
    ("into an empty field", "", "new words|"),
    ("at the end without a cursor", "Typed", "Typed new words|"),
    ("at the end after a line break", "Typed\n", "Typed\nnew words|"),
    ("at the start", "|typed", "new words |typed"),
    ("between words", "one |two", "one new words |two"),
    ("before punctuation", "one|, two", "one new words|, two"),
    ("after selected text, which stays", "one [two] three", "one two new words| three"),
  ]) {
    test("spoken words go $name", () {
      expect(insertSpokenWords(value: value(before), words: "new words", maxLength: null), value(after));
    });
  }

  test("a limit cuts the words, never what was typed", () {
    expect(insertSpokenWords(value: value("ab| cd"), words: "12345", maxLength: 8), value("ab 12| cd"));
    expect(insertSpokenWords(value: value("abcd|"), words: "12345", maxLength: 3), value("abcd|"));
  });
}
