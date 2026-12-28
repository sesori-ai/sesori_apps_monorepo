import "dart:io";

import "package:path/path.dart" as p;
import "package:sesori_bridge/src/orchestrator.dart";
import "package:test/test.dart";

void main() {
  late Directory root;

  setUp(() {
    root = Directory.systemTemp.createTempSync("secret-scope-test-");
    addTearDown(() => root.deleteSync(recursive: true));
  });

  test("a symlink to the data dir has the same secret scope as the dir itself", () {
    final real = Directory(p.join(root.path, "real"))..createSync();
    final alias = Link(p.join(root.path, "alias"))..createSync(real.path);

    expect(
      Orchestrator.secretScope(dataDirectory: alias.path),
      Orchestrator.secretScope(dataDirectory: real.path),
    );
    expect(
      Orchestrator.secretScope(dataDirectory: p.join(real.path, "..", "real")),
      Orchestrator.secretScope(dataDirectory: real.path),
    );
  });

  test("two data dirs have different secret scopes", () {
    final first = Directory(p.join(root.path, "first"))..createSync();
    final second = Directory(p.join(root.path, "second"))..createSync();

    expect(
      Orchestrator.secretScope(dataDirectory: first.path),
      isNot(Orchestrator.secretScope(dataDirectory: second.path)),
    );
  });

  test("neither the saved secrets' nor the added MCP keys' scope lists the other's values", () {
    final secrets = Orchestrator.secretScope(dataDirectory: root.path);
    final keys = Orchestrator.addedMcpKeyScope(dataDirectory: root.path);

    // Windows lists every value whose name starts with the scope and a colon.
    expect("$keys:id", isNot(startsWith("$secrets:")));
    expect("$secrets:id", isNot(startsWith("$keys:")));
  });
}
