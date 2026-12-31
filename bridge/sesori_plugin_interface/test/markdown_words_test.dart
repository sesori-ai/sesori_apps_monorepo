import "package:sesori_plugin_interface/sesori_plugin_interface.dart";
import "package:test/test.dart";

void main() {
  test("words stay on one line, with marks escaped and hidden characters written out", () {
    expect(
      markdownWords(text: " List *all*\n\n# files\u202E at [x](y) "),
      r"List \*all\* \# files⟨U\+202E⟩ at \[x\]\(y\)",
    );
  });
}
