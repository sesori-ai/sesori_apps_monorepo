import "dart:io";

import "package:claude_plugin/claude_plugin.dart";
import "package:test/test.dart";

void main() {
  late Directory root;

  setUp(() => root = Directory.systemTemp.createTempSync("claude-project-settings-"));
  tearDown(() => root.deleteSync(recursive: true));

  String project({required String name, required Map<String, String> files}) {
    final directory = Directory("${root.path}/$name")..createSync();
    for (final MapEntry(:key, :value) in files.entries) {
      File("${directory.path}/.claude/$key")
        ..createSync(recursive: true)
        ..writeAsStringSync(value);
    }
    return directory.path;
  }

  test("finds a project's own credential, nothing in a control project, and fails on a broken file", () async {
    const api = ClaudeProjectSettingsApi();

    expect(
      await api.setsOwnCredential(
        directory: project(name: "helper", files: {"settings.json": '{"apiKeyHelper": "/bin/key"}'}),
      ),
      isTrue,
    );
    expect(
      await api.setsOwnCredential(
        directory: project(name: "env", files: {"settings.local.json": '{"env": {"ANTHROPIC_AUTH_TOKEN": "t"}}'}),
      ),
      isTrue,
    );
    expect(
      await api.setsOwnCredential(
        directory: project(
          name: "control",
          files: {"settings.json": '{"env": {"ANTHROPIC_BASE_URL": "https://example.com"}, "apiKeyHelper": ""}'},
        ),
      ),
      isFalse,
    );
    expect(
      await api.setsOwnCredential(
        directory: project(name: "none", files: const {}),
      ),
      isFalse,
    );
    // Only a missing file sets nothing; a broken one fails the launch rather than counting as no key.
    await expectLater(
      api.setsOwnCredential(
        directory: project(name: "broken", files: {"settings.json": '{"apiKeyHelper": "sk-secret"'}),
      ),
      throwsA(
        isA<ClaudeProjectSettingsException>()
            .having((e) => e.kind, "kind", ClaudeProjectSettingsErrorKind.malformed)
            .having((e) => e.toString(), "text", isNot(contains("sk-secret"))),
      ),
    );
    final unreadable = project(name: "unreadable", files: const {});
    Directory("$unreadable/.claude/settings.json").createSync(recursive: true);
    await expectLater(
      api.setsOwnCredential(directory: unreadable),
      throwsA(
        isA<ClaudeProjectSettingsException>().having((e) => e.kind, "kind", ClaudeProjectSettingsErrorKind.unreadable),
      ),
    );
  });
}
