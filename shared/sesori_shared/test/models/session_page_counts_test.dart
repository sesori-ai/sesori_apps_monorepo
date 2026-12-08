import "package:sesori_shared/sesori_shared.dart";
import "package:test/test.dart";

void main() {
  test("counts from a bridge before folded counts have no folded count", () {
    final counts = SessionPageCounts.fromJson(const {"all": 3, "running": 1, "unread": 2});

    expect(counts.allFolded, isNull);
  });

  test("the folded count round-trips", () {
    const counts = SessionPageCounts(all: 3, allFolded: 2, running: 1, unread: 2);

    expect(SessionPageCounts.fromJson(counts.toJson()), counts);
  });
}
