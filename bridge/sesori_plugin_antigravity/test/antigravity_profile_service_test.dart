import "dart:async";
import "dart:io";

import "package:antigravity_plugin/antigravity_plugin.dart";
import "package:path/path.dart" as p;
import "package:sesori_bridge_foundation/sesori_bridge_foundation.dart";
import "package:sesori_plugin_interface/sesori_plugin_interface.dart";
import "package:test/test.dart";

class _Commands() implements CommandExecutor {
  bool failPermissions = false;
  final List<({String executable, List<String> arguments, Map<String, String>? environment})> calls = [];

  @override
  Future<CommandResult> run({
    required String executable,
    required List<String> arguments,
    required String? workingDirectory,
    required Map<String, String>? environment,
    required Duration? timeout,
  }) async {
    calls.add((executable: executable, arguments: arguments, environment: environment));
    expect(timeout, greaterThan(Duration.zero));
    expect(Directory(arguments.last).existsSync(), isTrue);
    if (failPermissions) return const CommandResult(exitCode: 1, stdout: "", stderr: "synthetic permission failure");
    if (!Platform.isWindows) {
      final result = await Process.run("/bin/chmod", arguments);
      expect(result.exitCode, 0);
    }
    return const CommandResult(exitCode: 0, stdout: "", stderr: "");
  }
}

AntigravityAuthenticationBudget budget() => AntigravityAuthenticationBudget(
  timeout: const Duration(seconds: 5),
  abortSignal: StartAbortSignal.never,
);

void main() {
  late Directory temp;
  late _Commands commands;
  late String home;
  const mac = PlatformTarget(os: PlatformOs.macos, arch: PlatformArch.arm64);
  const windows = PlatformTarget(os: PlatformOs.windows, arch: PlatformArch.x64);

  AntigravityProfileService service({required PlatformTarget target}) => AntigravityProfileService(
    repository: AntigravityProfileRepository(
      storage: AntigravityProfileStorage(geminiHome: home, commands: commands, target: target),
    ),
  );

  setUp(() {
    temp = Directory.systemTemp.createTempSync("antigravity-profile-test-");
    home = p.join(temp.path, "profile");
    commands = _Commands();
  });
  tearDown(() => temp.deleteSync(recursive: true));

  test("creates a private profile directory and returns the isolated environment", () async {
    final prepared = await service(target: mac).prepare(budget: budget(), hostEnvironment: {});

    expect(prepared.geminiHome, home);
    expect(prepared.environment, {"AGY_CLI_FORCE_FILE_TOKEN_STORAGE": "1", "AGY_CLI_DISABLE_AUTO_UPDATE": "1"});
    expect(commands.calls.single.executable, "chmod");
    expect(commands.calls.single.arguments, ["700", home]);
    expect(commands.calls.single.environment, prepared.environment);
    if (!Platform.isWindows) expect(FileStat.statSync(home).mode & 0x1ff, 0x1c0);
    expect(() => prepared.environment["AGY_CLI_DISABLE_AUTO_UPDATE"] = "0", throwsUnsupportedError);
  });

  test("Windows creates the profile without chmod", () async {
    await service(target: windows).prepare(budget: budget(), hostEnvironment: {});

    expect(Directory(home).existsSync(), isTrue);
    expect(commands.calls, isEmpty);
  });

  test("strips credential, profile and browser aliases without mutating the host environment", () async {
    final ambient = <String, String>{
      for (final key in [
        "google_api_key",
        "GOOGLE_APPLICATION_CREDENTIALS",
        "GoOgLe_Cloud_PROJECT",
        "GEMINI_HOME",
        "GEMINI_API_KEY",
        "AGY_CLI_FORCE_FILE_TOKEN_STORAGE",
        "GCLOUD_PROJECT",
        "CLOUDSDK_CONFIG",
        "ANTIGRAVITY_HOME",
        "BROWSER",
        "PYTHONPATH",
        "ELECTRON_RUN_AS_NODE",
        "GCP_PROJECT",
      ])
        key: "ambient-secret",
      "PATH": "/usr/bin:/bin",
      "HOME": "/synthetic/home",
      "HTTPS_PROXY": "https://proxy.invalid",
    };
    final original = Map<String, String>.of(ambient);

    final prepared = await service(target: mac).prepare(budget: budget(), hostEnvironment: ambient);

    expect(ambient, original);
    expect(prepared.environment, {
      "PATH": "/usr/bin:/bin",
      "HOME": "/synthetic/home",
      "HTTPS_PROXY": "https://proxy.invalid",
      "AGY_CLI_FORCE_FILE_TOKEN_STORAGE": "1",
      "AGY_CLI_DISABLE_AUTO_UPDATE": "1",
    });
  });

  test("an expired budget does not touch the profile", () async {
    final expired = AntigravityAuthenticationBudget(timeout: Duration.zero, abortSignal: StartAbortSignal.never);
    await expectLater(
      service(target: mac).prepare(budget: expired, hostEnvironment: {}),
      throwsA(isA<TimeoutException>()),
    );
    expect(temp.listSync(), isEmpty);
    expect(commands.calls, isEmpty);
  });

  test("a permission failure surfaces with the profile path", () async {
    commands.failPermissions = true;
    await expectLater(
      service(target: mac).prepare(budget: budget(), hostEnvironment: {}),
      throwsA(isA<AntigravityProfileException>().having((error) => error.cause.toString(), "cause", contains(home))),
    );
  });

  test("read-only inspection checks token presence without reading its contents", () {
    final inspection = AntigravityProfileInspectionService(
      repository: AntigravityProfileInspectionRepository(storage: const AntigravityProfileInspectionStorage()),
    );
    expect(inspection.inspect(geminiHome: home), AntigravityAuthenticationHint.authenticationRequired);
    expect(temp.listSync(), isEmpty);
    final token = File(p.join(home, "antigravity-cli", "antigravity-oauth-token"));
    token.parent.createSync(recursive: true);
    token.writeAsStringSync("deliberately not token JSON");
    expect(inspection.inspect(geminiHome: home), AntigravityAuthenticationHint.tokenPresent);
  });
}
