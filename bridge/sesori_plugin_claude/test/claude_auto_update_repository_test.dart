import "dart:io";

import "package:claude_plugin/src/api/claude_settings_api.dart";
import "package:claude_plugin/src/api/claude_windows_policy_api.dart";
import "package:claude_plugin/src/repositories/claude_auto_update_repository.dart";
import "package:sesori_bridge_foundation/sesori_bridge_foundation.dart" show CommandExecutor, CommandResult;
import "package:test/test.dart";

void main() {
  late Directory root;
  late Map<String, String> environment;

  setUp(() {
    root = Directory.systemTemp.createTempSync("claude-managed-");
    addTearDown(() => root.deleteSync(recursive: true));
    environment = {"HOME": "${root.path}/home", "USERPROFILE": "${root.path}/home", "USER": "ana"};
  });

  Future<bool> isOn({CommandExecutor? reg}) => ClaudeAutoUpdateRepository(
    settings: ClaudeSettingsApi(
      environment: environment,
      managedSettingsDirectory: "${root.path}/system",
      managedPreferencesDirectory: "${root.path}/preferences",
    ),
    environment: environment,
    windowsPolicy: reg == null ? null : ClaudeWindowsPolicyApi(commandExecutor: reg),
  ).isOn();

  void write(String path, String content) => File("${root.path}/$path")
    ..createSync(recursive: true)
    ..writeAsStringSync(content);

  test("updates are on where nothing is managed", () async => expect(await isOn(), isTrue));

  for (final (path, content, on) in [
    ("preferences/com.anthropic.claudecode.plist", "", false),
    ("preferences/ana/com.anthropic.claudecode.plist", "", false),
    ("preferences/ben/com.anthropic.claudecode.plist", "", true),
    ("preferences/com.apple.dock.plist", "", true),
    ("system/managed-settings.d/10-team.json", "{}", false),
    ("system/managed-settings.json", '{"env":{"DISABLE_AUTOUPDATER":"1"}}', false),
    ("system/managed-settings.json", '{"model":"opus"}', true),
    ("home/.claude/remote-settings.json", '{"model":"opus"}', false),
    ("home/.claude/remote-settings.json", "{}\n", true),
  ]) {
    test("updates are ${on ? "on" : "off"} with $path holding '${content.trim()}'", () async {
      write(path, content);
      expect(await isOn(), on);
    });
  }

  test("an empty managed-settings.d leaves updates on", () async {
    Directory("${root.path}/system/managed-settings.d").createSync(recursive: true);
    expect(await isOn(), isTrue);
  });

  test("a place that can't be checked counts as off", () async {
    write("system/managed-settings.d", "a file, not a folder");
    expect(await isOn(), isFalse);
  });

  test("an unread shell profile counts as off", () async {
    environment["SESORI_SHELL_ENVIRONMENT_INCOMPLETE"] = "1";
    expect(await isOn(), isFalse);
  });

  for (final (name, answers, on) in [
    ("a policy for the computer", [0], false),
    ("a policy for the user", [1, 0], false),
    ("no policy", [1, 1], true),
    ("a reg that fails", [5], false),
    ("a reg that cannot start", [null], false),
  ]) {
    test("updates are ${on ? "on" : "off"} on Windows with $name", () async {
      final reg = _Reg(answers);
      expect(await isOn(reg: reg), on);
      expect(
        reg.keys,
        [
          r"HKLM\SOFTWARE\Policies\ClaudeCode",
          r"HKCU\SOFTWARE\Policies\ClaudeCode",
        ].take(answers.length),
      );
    });
  }

  test("a broken settings file is named without quoting it", () {
    for (final (content, problem) in [
      ('{"env":{"TOKEN":"secret"', "is not valid JSON at offset"),
      ('["secret"]', "holds no JSON object"),
    ]) {
      write("home/.claude/settings.json", content);
      expect(
        () => ClaudeSettingsApi(environment: environment).readVariable(name: "DISABLE_UPDATES"),
        throwsA(
          isA<ClaudeSettingsFormatException>()
              .having(
                (error) => "$error",
                "text",
                allOf(contains("settings.json"), contains(problem), isNot(contains("secret"))),
              )
              .having((error) => error.cause, "cause", isNotNull),
        ),
      );
    }
  });

  test("managed preferences without a user name to check count as off", () async {
    environment.remove("USER");
    expect(await isOn(), isFalse);
  });
}

/// Answers each query with the next exit code; null cannot start.
final class _Reg(final List<int?> _exitCodes) implements CommandExecutor {
  final List<String> keys = [];

  @override
  Future<CommandResult> run({
    required String executable,
    required List<String> arguments,
    required String? workingDirectory,
    required Map<String, String>? environment,
    required Duration? timeout,
  }) async {
    final exitCode = _exitCodes[keys.length];
    keys.add(arguments[1]);
    if (exitCode == null) throw ProcessException(executable, arguments, "missing", 2);
    return CommandResult(exitCode: exitCode, stdout: "", stderr: "");
  }
}
