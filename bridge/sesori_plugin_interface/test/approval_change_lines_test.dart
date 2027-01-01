import "dart:math";

import "package:sesori_plugin_interface/sesori_plugin_interface.dart";
import "package:test/test.dart";

void main() {
  List<String> lines({required String before, required String after, required bool onlyChanged}) =>
      approvalChangeLines(changes: [(path: null, before: before, after: after)], onlyChanged: onlyChanged);
  List<String> changed(String before, String after) => lines(before: before, after: after, onlyChanged: true);

  /// A text of [count] lines, those in [edits] replaced.
  String file({required int count, required Map<int, String> edits}) => [
    for (var i = 1; i <= count; i++) "${edits[i] ?? "line $i"}\n",
  ].join();

  test("shows every line of a replaced text", () {
    expect(lines(before: "a\nb", after: "a\nc", onlyChanged: false), ["- a", "- b", "+ a", "+ c"]);
  });

  test("shows a short change in full, with a few equal lines around it", () {
    expect(changed("a\nb\nc\n", "a\nB\nc\n"), ["  a", "- b", "+ B", "  c"]);
    expect(changed("a\nc\n", "a\nb\nc\n"), ["  a", "+ b", "  c"]);
    expect(changed("a\na\n", "a\n"), ["  a", "- a"]);
    expect(changed("a", "a\n"), ["  a", "+ "]);
    expect(changed("a\n", "a\n"), isEmpty);
    expect(changed(file(count: 9, edits: {}), file(count: 9, edits: {5: "new"})), [
      "  line 3",
      "  line 4",
      "- line 5",
      "+ new",
      "  line 6",
      "  line 7",
    ]);
  });

  test("shows separate changes as separate parts", () {
    expect(changed(file(count: 12, edits: {}), file(count: 12, edits: {2: "b", 5: "e", 11: "k"})), [
      "  line 1",
      "- line 2",
      "+ b",
      "  line 3",
      "  line 4",
      "- line 5",
      "+ e",
      "  line 6",
      "  line 7",
      "@@",
      "  line 9",
      "  line 10",
      "- line 11",
      "+ k",
      "  line 12",
    ]);
  });

  test("an empty text has no line", () {
    for (final onlyChanged in [false, true]) {
      expect(lines(before: "", after: "a", onlyChanged: onlyChanged), ["+ a"]);
      expect(lines(before: "a", after: "", onlyChanged: onlyChanged), ["- a"]);
    }
  });

  test("two changes far apart in a very long file give a short text, quickly", () {
    final before = file(count: 200000, edits: {});
    final after = file(count: 200000, edits: {3: "near the start", 199998: "near the end"});

    final watch = Stopwatch()..start();
    final result = changed(before, after);
    watch.stop();

    expect(result, [
      "  line 1",
      "  line 2",
      "- line 3",
      "+ near the start",
      "  line 4",
      "  line 5",
      "@@",
      "  line 199996",
      "  line 199997",
      "- line 199998",
      "+ near the end",
      "  line 199999",
      "  line 200000",
    ]);
    expect(watch.elapsed, lessThan(const Duration(seconds: 5)));
  });

  test("a change over the limit says by how much it was shortened", () {
    final result = changed("first\nlast\n", "first\n${file(count: 1440, edits: {})}last\n");

    expect(result.take(2), ["  first", "+ line 1"]);
    expect(result.skip(200), [
      "+ line 200",
      "… 1,240 more changed lines not shown",
      "  last",
      "In all: 0 removed, 1,440 added.",
    ]);
  });

  test("a long removal doesn't hide the lines that replace it", () {
    final result = lines(
      before: file(count: 1000, edits: {}),
      after: file(count: 201, edits: {1: "new"}),
      onlyChanged: false,
    );

    expect(result.skip(199).take(3), ["- line 200", "… 800 more changed lines not shown", "+ new"]);
    expect(result.skip(401), ["… 1 more changed line not shown", "In all: 1,000 removed, 201 added."]);
  });

  test("the changes of one approval share the limit", () {
    final text = file(count: 150, edits: {});
    final result = approvalChangeLines(
      changes: [
        (path: "/a", before: "", after: text),
        (path: "/b", before: "", after: text),
        (path: "/c", before: "", after: text),
      ],
      onlyChanged: true,
    );

    expect(result.where((line) => line.startsWith("/")), ["/a", "/b", "/c"]);
    expect(result.skip(201), [
      "+ line 50",
      "… 100 more changed lines not shown",
      "/c",
      "… 150 more changed lines not shown",
      "In all: 0 removed, 450 added.",
    ]);
  });

  test("a file with too many changes to compare says its counts are the most there can be", () {
    final before = file(count: 200000, edits: {});
    final after = file(count: 200000, edits: {for (var i = 1; i < 200000; i += 2) i: "new $i"});

    final watch = Stopwatch()..start();
    final result = changed(before, after);

    expect(watch.elapsed, lessThan(const Duration(seconds: 5)));
    expect(result.take(6), ["- line 1", "+ new 1", "  line 2", "- line 3", "+ new 3", "  line 4"]);
    expect(result.length, lessThan(1000));
    expect(result.last, matches(r"^In all: up to 19\d,\d{3} removed, up to 19\d,\d{3} added\.$"));
  });

  test("cuts a very long line", () {
    expect(changed("a" * 3500, "b"), ["- ${"a" * 1000}… 2,500 more characters not shown", "+ b"]);
  });

  test("the shown lines turn the old text into the new one", () {
    final random = Random(1);
    for (var round = 0; round < 2000; round++) {
      // Too few lines for a gap between two changes.
      String text() => [for (var i = random.nextInt(5); i >= 0; i--) "abc"[random.nextInt(3)], "z"].join("\n");
      final (before, after) = (text(), text());
      if (before == after) continue;
      final result = changed(before, after);
      String without(String marker) => [
        for (final line in result)
          if (!line.startsWith(marker)) line.substring(2),
      ].join("\n");
      final (old, updated) = (without("+"), without("-"));
      expect(
        [for (final match in old.allMatches(before)) before.replaceRange(match.start, match.end, updated)],
        contains(after),
        reason: "$before -> $after: $result",
      );
    }
  });
}
