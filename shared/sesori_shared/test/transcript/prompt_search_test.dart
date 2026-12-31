import "dart:convert";

import "package:sesori_shared/sesori_shared.dart";
import "package:test/test.dart";

void main() {
  test("a blank query searches for nothing, and any other matches literally and ignoring case", () {
    expect(promptSearchPattern(query: "  \n"), isNull);
    final pattern = promptSearchPattern(query: " a.B ");
    expect(pattern?.hasMatch("xA.bx"), isTrue);
    expect(pattern?.hasMatch("aXb"), isFalse);
  });

  test("an excerpt keeps one line around the match and marks a cut start", () {
    final text = "${"word " * 10}find\nthe   needle here";
    final match = RegExp("needle").firstMatch(text);
    expect(match, isNotNull);
    if (match == null) return;

    expect(
      promptExcerpt(text: text, match: match),
      const SessionPromptExcerpt(before: "…word word find the ", match: "needle", after: " here"),
    );
  });

  test("a cut start moves to the next word, and stays without a space to move to", () {
    String beforeOf({required String text}) {
      final match = RegExp("needle").firstMatch(text);
      return match == null ? fail("no match") : promptExcerpt(text: text, match: match).before;
    }

    // The 24 characters before the match start inside "opening", at "hours" and inside one long word.
    expect(beforeOf(text: "The opening hours of the first needle"), "…hours of the first ");
    expect(beforeOf(text: "The new hours of the very first needle"), "…hours of the very first ");
    expect(beforeOf(text: "${"食" * 30}needle"), "…${"食" * 24}");
    expect(beforeOf(text: "${"x" * 30} needle"), "…${"x" * 23} ");
  });

  test("an excerpt never cuts an emoji in half", () {
    // Both cut points fall on the second half of an emoji.
    final text = "${"😀" * 20}xneedley${"😀" * 50}";
    final match = RegExp("needle").firstMatch(text);
    expect(match, isNotNull);
    if (match == null) return;
    final excerpt = promptExcerpt(text: text, match: match);
    for (final part in [excerpt.before, excerpt.after]) {
      expect(part.runes.where((rune) => rune >= 0xD800 && rune <= 0xDFFF), isEmpty);
    }
  });

  test("search matches round-trip on the wire", () {
    const response = SessionPromptSearchResponse(
      matches: [
        SessionPromptSearchMatch(
          messageId: "u1",
          excerpt: SessionPromptExcerpt(before: "the ", match: "build", after: " broke"),
        ),
      ],
    );

    final json = jsonDecode(jsonEncode(response.toJson())) as Map<String, dynamic>;

    expect(json, {
      "matches": [
        {
          "messageId": "u1",
          "excerpt": {"before": "the ", "match": "build", "after": " broke"},
        },
      ],
    });
    expect(SessionPromptSearchResponse.fromJson(json), response);
  });
}
