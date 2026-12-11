import "package:sesori_bridge/src/foundation/folder_match.dart";
import "package:test/test.dart";

void main() {
  test("a folder holds itself", () {
    expect(folderHolds(folder: "/a/proj", directory: "/a/proj"), isTrue);
  });

  test("a parent folder holds the folders under it", () {
    expect(folderHolds(folder: "/a", directory: "/a/proj/sub"), isTrue);
    expect(folderHolds(folder: "/a/proj/sub", directory: "/a"), isFalse);
  });

  test("a sibling with the same prefix is not held", () {
    expect(folderHolds(folder: "/a/proj", directory: "/a/proj2"), isFalse);
  });
}
