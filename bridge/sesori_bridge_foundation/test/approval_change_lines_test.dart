import "package:sesori_bridge_foundation/sesori_bridge_foundation.dart";
import "package:test/test.dart";

void main() {
  test("shows every line of a replaced text", () {
    expect(approvalChangeLines(before: "a\nb", after: "a\nc", onlyChanged: false), ["- a", "- b", "+ a", "+ c"]);
  });

  test("leaves out the equal lines around a change", () {
    List<String> changed(String before, String after) =>
        approvalChangeLines(before: before, after: after, onlyChanged: true);

    expect(changed("a\nb\nc\n", "a\nB\nc\n"), ["- b", "+ B"]);
    expect(changed("a\nc\n", "a\nb\nc\n"), ["+ b"]);
    expect(changed("a\na\n", "a\n"), ["- a"]);
    expect(changed("a\n", "a\n"), isEmpty);
  });
}
