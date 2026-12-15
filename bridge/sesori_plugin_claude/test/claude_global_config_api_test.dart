import "dart:convert";
import "dart:io";

import "package:claude_plugin/src/api/claude_global_config_api.dart";
import "package:claude_plugin/src/repositories/claude_global_config_repository.dart";
import "package:path/path.dart" as p;
import "package:test/test.dart";

void main() {
  late Directory root;

  setUp(() => root = Directory.systemTemp.createTempSync("claude-global-config-"));
  tearDown(() => root.deleteSync(recursive: true));

  test("reads the claude.ai login's email from the home's .claude.json", () async {
    File(p.join(root.path, ".claude.json")).writeAsStringSync(
      jsonEncode({
        "oauthAccount": {"emailAddress": "me@example.com", "organizationUuid": "org-1"},
        "projects": <String, Object>{},
      }),
    );

    final email = await const ClaudeGlobalConfigRepository(
      api: ClaudeGlobalConfigApi(),
    ).computerLoginEmail(environment: {"HOME": root.path});

    expect(email, "me@example.com");
  });

  test("reads it from CLAUDE_CONFIG_DIR when set, and is null without a file or a login", () async {
    final configDir = Directory(p.join(root.path, "config"))..createSync();
    final environment = {"HOME": root.path, "CLAUDE_CONFIG_DIR": configDir.path};
    expect(await const ClaudeGlobalConfigApi().read(environment: environment), isNull);

    File(p.join(configDir.path, ".claude.json")).writeAsStringSync(jsonEncode({"numStartups": 3}));
    final config = await const ClaudeGlobalConfigApi().read(environment: environment);

    expect(config, isNotNull);
    expect(config?.oauthAccount, isNull);
  });
}
