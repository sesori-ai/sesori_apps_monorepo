import "dart:io";

import "package:antigravity_plugin/antigravity_plugin.dart";
import "package:path/path.dart" as p;
import "package:sesori_bridge_foundation/sesori_bridge_foundation.dart";
import "package:test/test.dart";

void main() {
  final target = PlatformTarget(
    os: Platform.isWindows ? PlatformOs.windows : PlatformOs.linux,
    arch: PlatformArch.x64,
  );
  const storage = AntigravityRuntimeStorage();
  late Directory temporaryDirectory;

  setUp(() => temporaryDirectory = Directory.systemTemp.createTempSync("antigravity-storage-"));
  tearDown(() {
    if (temporaryDirectory.existsSync()) temporaryDirectory.deleteSync(recursive: true);
  });

  test("finds a regular file under any name and resolves its real path", () {
    final path = p.join(temporaryDirectory.path, "renamed-cli");
    File(path).writeAsStringSync("cli");
    expect(
      storage.inspectBinary(path: path, target: target),
      isA<AntigravityRuntimeBinaryFound>()
          .having((found) => found.binary.path, "path", File(path).resolveSymbolicLinksSync())
          .having((found) => found.binary.target, "target", target),
    );
  });

  test("follows a symbolic link to the binary", () {
    final real = p.join(temporaryDirectory.path, "antigravity");
    File(real).writeAsStringSync("cli");
    final link = p.join(temporaryDirectory.path, "agy-link");
    Link(link).createSync(real);
    expect(
      storage.inspectBinary(path: link, target: target),
      isA<AntigravityRuntimeBinaryFound>().having(
        (found) => found.binary.path,
        "path",
        File(real).resolveSymbolicLinksSync(),
      ),
    );
  }, testOn: "!windows");

  test("reports a missing path and a directory", () {
    final path = p.join(temporaryDirectory.path, "antigravity");
    expect(storage.inspectBinary(path: path, target: target), isA<AntigravityRuntimeBinaryMissing>());
    Directory(path).createSync();
    expect(storage.inspectBinary(path: path, target: target), isA<AntigravityRuntimeBinaryNotAFile>());
  });
}
