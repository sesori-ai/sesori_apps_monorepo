import "package:sesori_plugin_interface/sesori_plugin_interface.dart";
import "package:test/test.dart";

void main() {
  const cases = {
    "an ordinary command": ("git status", "    git status"),
    "Markdown signs": ("rm *_a_* ~~b~~ [x](y) <b> `c` &amp;", "    rm *_a_* ~~b~~ [x](y) <b> `c` &amp;"),
    "fences and lines": ("a\n```\n~~~\n\n# b", "    a\n    ```\n    ~~~\n    \n    # b"),
    "a tab": ("a\tb\n\tc", "    a\tb\n    \tc"),
    "a Windows line break": ("a\r\nb", "    a\n    b"),
    "a lone carriage return": ("a\rb", "    a⟨U+000D⟩b"),
    "control characters": ("a\x00\x08\x1b[2K\x7f\u0085b", "    a⟨U+0000⟩⟨U+0008⟩⟨U+001B⟩[2K⟨U+007F⟩⟨U+0085⟩b"),
    "zero-width characters": (
      "a\u200b\u200d\u2060\ufeff\u00ad\u3164b",
      "    a⟨U+200B⟩⟨U+200D⟩⟨U+2060⟩⟨U+FEFF⟩⟨U+00AD⟩⟨U+3164⟩b",
    ),
    "text direction marks": ("a\u202eb\u202c\u2066\u200f\u061cc", "    a⟨U+202E⟩b⟨U+202C⟩⟨U+2066⟩⟨U+200F⟩⟨U+061C⟩c"),
    "line and paragraph separators": ("a\u2028b\u2029c", "    a⟨U+2028⟩b⟨U+2029⟩c"),
    "unusual spaces": (
      "a\u00a0b\u1680c\u2003d\u202fe\u205ff\u3000g\u2800h i",
      "    a⟨U+00A0⟩b⟨U+1680⟩c⟨U+2003⟩d⟨U+202F⟩e⟨U+205F⟩f⟨U+3000⟩g⟨U+2800⟩h i",
    ),
    "tag characters": ("a\u{E0041}b", "    a⟨U+E0041⟩b"),
    "other scripts and emoji": ("echo șțâ 日本 שלום 🚀", "    echo șțâ 日本 שלום 🚀"),
    "only hidden characters": ("\ufeff", "    ⟨U+FEFF⟩"),
    "blank text": (" \n ", ""),
  };
  for (final MapEntry(key: name, value: (text, block)) in cases.entries) {
    test(name, () => expect(markdownCodeBlock(text: text), block));
  }
}
