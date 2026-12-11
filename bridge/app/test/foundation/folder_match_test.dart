import "dart:io";

import "package:path/path.dart" as p;
import "package:sesori_bridge/src/foundation/folder_match.dart";
import "package:test/test.dart";

void main() {
  bool matches({required String folder, required String directory, String? home}) => folderHolds(
    folder: canonicalFolder(path: folder, homeDirectory: home),
    directory: canonicalFolder(path: directory, homeDirectory: home),
  );

  test("a trailing slash matches the same folder", () {
    expect(matches(folder: "/a/proj/", directory: "/a/proj"), isTrue);
  });

  test("~ expands against the home folder", () {
    expect(canonicalFolder(path: "~", homeDirectory: "/home/me"), "/home/me");
    expect(matches(folder: "~/proj", directory: "/home/me/proj", home: "/home/me"), isTrue);
  });

  test("a symlinked folder matches its target", () {
    final temp = Directory.systemTemp.createTempSync("folder_match_");
    addTearDown(() => temp.deleteSync(recursive: true));
    final real = Directory(p.join(temp.path, "real", "proj"))..createSync(recursive: true);
    final link = Link(p.join(temp.path, "link"))..createSync(p.join(temp.path, "real"));

    expect(matches(folder: p.join(link.path, "proj"), directory: real.path), isTrue);
    expect(matches(folder: real.path, directory: p.join(link.path, "proj")), isTrue);
  });

  test("a parent folder holds the sessions under it", () {
    expect(matches(folder: "/a", directory: "/a/proj/sub"), isTrue);
    expect(matches(folder: "/a/proj/sub", directory: "/a"), isFalse);
  });

  test("a sibling with the same prefix does not match", () {
    expect(matches(folder: "/a/proj", directory: "/a/proj2"), isFalse);
  });
}
