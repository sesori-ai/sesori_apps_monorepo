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

  SessionPromptExcerpt excerptOf({required String text, String find = "tasting"}) {
    final match = RegExp(find).firstMatch(text);
    return match == null ? fail("no match") : promptExcerpt(text: text, match: match);
  }

  test("an excerpt is one line, whatever the message's breaks", () {
    expect(
      excerptOf(text: "find\nthe   tasting \n\n here"),
      const SessionPromptExcerpt(before: "find the ", match: "tasting", after: " here"),
    );
  });

  test("a match near the start shows the message from its start", () {
    expect(excerptOf(text: "tasting on Saturday").before, "");
    expect(excerptOf(text: "Which days can guests book a cake tasting?").before, "Which days can guests book a cake ");
    // The match ends at the last character that still shows the start.
    expect(excerptOf(text: "${"word " * 10}abc tasting").before, "…${"word " * 6}abc ");
    expect(excerptOf(text: "${"word " * 10}ab tasting").before, startsWith("word word"));
  });

  test("a match far in or at the very end shows whole words before it", () {
    const pickup = "Guests can cancel a cake order until two days before pickup. After that the tasting date is free";
    expect(
      excerptOf(text: pickup),
      const SessionPromptExcerpt(before: "…before pickup. After that the ", match: "tasting", after: " date is free"),
    );
    expect(
      excerptOf(text: "Write the January newsletter, short this time, and mention the tasting"),
      const SessionPromptExcerpt(before: "…short this time, and mention the ", match: "tasting", after: ""),
    );
  });

  test("a long word before the match is cut only where no other word starts", () {
    expect(excerptOf(text: "${"x" * 70} tasting").before, "…${"x" * 33} ");
    expect(excerptOf(text: "${"x" * 70} the tasting").before, "…the ");
  });

  test("text without spaces is cut anywhere before the match, by its width", () {
    expect(excerptOf(text: "${"食" * 20}蛋糕", find: "蛋糕").before, "食" * 20);
    expect(
      excerptOf(text: "${"食" * 60}蛋糕${"食" * 5}", find: "蛋糕"),
      SessionPromptExcerpt(before: "…${"食" * 17}", match: "蛋糕", after: "食" * 5),
    );
  });

  test("an excerpt never cuts an emoji in half", () {
    // Both cut points fall on the second half of an emoji.
    final text = "${"😀" * 40}xneedley${"😀" * 150}";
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
