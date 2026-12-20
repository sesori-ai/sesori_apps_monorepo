import "dart:io";

import "package:sesori_bridge/src/foundation/process_runner.dart";
import "package:sesori_bridge/src/server/api/system_settings_api.dart";
import "package:sesori_bridge/src/server/api/terminal_prompt_api.dart";
import "package:sesori_bridge/src/server/repositories/system_settings_repository.dart";
import "package:sesori_bridge/src/server/repositories/terminal_prompt_repository.dart";
import "package:sesori_bridge/src/server/services/full_disk_access_prompt_service.dart";
import "package:sesori_bridge_foundation/sesori_bridge_foundation.dart" show PlatformOs;
import "package:test/test.dart";

const _terminalBlock =
    "Full Disk Access is off for your terminal app.\n"
    "Without it, macOS stops agents at folder prompts you can't answer from your phone.\n"
    "Turn it on in System Settings › Privacy & Security › Full Disk Access, then reopen the terminal and start "
    "sesori-bridge again.\n"
    "Open System Settings now? [y/N]";

const _sshBlock =
    "Full Disk Access is off for Remote Login (sshd-keygen-wrapper).\n"
    "Without it, macOS stops agents at folder prompts you can't answer from your phone.\n"
    "Turn it on in System Settings › General › Sharing › Remote Login › Allow full disk access for remote users, "
    "then start sesori-bridge again.\n"
    "Open System Settings now? [y/N]";

const _terminalLine =
    "Full Disk Access is off for your terminal app: agents may wait at macOS prompts. "
    "Turn it on in System Settings › Privacy & Security › Full Disk Access.";

const _sshLine =
    "Full Disk Access is off for Remote Login (sshd-keygen-wrapper): agents may wait at macOS prompts. "
    "Turn it on in System Settings › General › Sharing › Remote Login › Allow full disk access for remote users.";

const _binaryLine =
    "Full Disk Access is off for sesori-bridge (~/.local/share/sesori/bin/sesori-bridge): agents may wait at macOS "
    "prompts. Turn it on in System Settings › Privacy & Security › Full Disk Access.";

const _settingsUrl = "x-apple.systempreferences:com.apple.preference.security?Privacy_AllFiles";
const _sharingUrl = "x-apple.systempreferences:com.apple.Sharing-Settings.extension";

void main() {
  late _FakeTerminalPromptApi terminal;
  late _FakeProcessRunner processRunner;

  FullDiskAccessPromptService service({
    PlatformOs platform = PlatformOs.macos,
    Map<String, String> environment = const {},
  }) => FullDiskAccessPromptService(
    platform: platform,
    environment: environment,
    prompt: TerminalPromptRepository(api: terminal),
    systemSettings: SystemSettingsRepository(api: SystemSettingsApi(processRunner: processRunner)),
  );

  setUp(() {
    terminal = _FakeTerminalPromptApi();
    processRunner = _FakeProcessRunner();
  });

  group("after an interactive login", () {
    test("asks, and y opens the Full Disk Access pane", () async {
      terminal.answer = "y";

      await service().remind(accessOpen: false, interactiveLogin: true);

      expect(terminal.prompts, [_terminalBlock]);
      expect(terminal.lines, isEmpty);
      expect(processRunner.calls, [
        ["open", _settingsUrl],
      ]);
    });

    test("Enter skips without opening", () async {
      terminal.answer = "";

      await service().remind(accessOpen: false, interactiveLogin: true);

      expect(terminal.prompts, [_terminalBlock]);
      expect(processRunner.calls, isEmpty);
    });

    test("N skips without opening", () async {
      terminal.answer = "N";

      await service().remind(accessOpen: false, interactiveLogin: true);

      expect(processRunner.calls, isEmpty);
    });

    test("EOF skips without opening", () async {
      terminal.answer = null;

      await service().remind(accessOpen: false, interactiveLogin: true);

      expect(terminal.prompts, [_terminalBlock]);
      expect(processRunner.calls, isEmpty);
    });

    test("over SSH names Remote Login and y opens Sharing", () async {
      terminal.answer = "y";

      await service(environment: {"SSH_CONNECTION": "10.0.0.2 5000 10.0.0.1 22"}).remind(
        accessOpen: false,
        interactiveLogin: true,
      );

      expect(terminal.prompts, [_sshBlock]);
      expect(processRunner.calls, [
        ["open", _sharingUrl],
      ]);
    });

    test("a failing open is logged and startup carries on", () async {
      terminal.answer = "y";
      processRunner.exitCode = 1;

      await service().remind(accessOpen: false, interactiveLogin: true);

      expect(processRunner.calls, hasLength(1));
    });

    test("with no TTY prints the binary line instead of asking", () async {
      terminal.isInteractiveValue = false;

      await service().remind(accessOpen: false, interactiveLogin: true);

      expect(terminal.readCount, 0);
      expect(terminal.lines, [_binaryLine]);
      expect(processRunner.calls, isEmpty);
    });
  });

  group("without an interactive login (stored tokens)", () {
    test("a restart in a terminal prints one line and never waits", () async {
      await service().remind(accessOpen: false, interactiveLogin: false);

      expect(terminal.readCount, 0);
      expect(terminal.lines, [_terminalLine]);
      expect(processRunner.calls, isEmpty);
    });

    test("SSH prints the Remote Login line", () async {
      await service(environment: {"SSH_TTY": "/dev/ttys003"}).remind(accessOpen: false, interactiveLogin: false);

      expect(terminal.readCount, 0);
      expect(terminal.lines, [_sshLine]);
    });

    test("SSH without a TTY still names Remote Login", () async {
      terminal.isInteractiveValue = false;

      await service(environment: {"SSH_CLIENT": "10.0.0.2 5000 22"}).remind(accessOpen: false, interactiveLogin: false);

      expect(terminal.lines, [_sshLine]);
    });

    test("no TTY prints the binary line", () async {
      terminal.isInteractiveValue = false;

      await service().remind(accessOpen: false, interactiveLogin: false);

      expect(terminal.readCount, 0);
      expect(terminal.lines, [_binaryLine]);
    });
  });

  test("prints nothing when access is granted", () async {
    await service().remind(accessOpen: true, interactiveLogin: true);

    expect(terminal.readCount, 0);
    expect(terminal.lines, isEmpty);
    expect(processRunner.calls, isEmpty);
  });

  for (final platform in [PlatformOs.linux, PlatformOs.windows]) {
    test("prints nothing on ${platform.name}", () async {
      await service(platform: platform).remind(accessOpen: false, interactiveLogin: true);

      expect(terminal.readCount, 0);
      expect(terminal.lines, isEmpty);
      expect(processRunner.calls, isEmpty);
    });
  }
}

class _FakeTerminalPromptApi() implements TerminalPromptApi {
  bool isInteractiveValue = true;
  String? answer;
  int readCount = 0;
  final List<String> prompts = <String>[];
  final List<String> lines = <String>[];

  @override
  bool get isInteractive => isInteractiveValue;

  @override
  String? readLine({required String message, bool disableEcho = false}) {
    readCount += 1;
    prompts.add(message);
    return answer;
  }

  @override
  void writeLine({required String message}) => lines.add(message);
}

class _FakeProcessRunner() implements ProcessRunner {
  final List<List<String>> calls = <List<String>>[];
  int exitCode = 0;

  @override
  Future<ProcessResult> run({
    required String executable,
    required List<String> arguments,
    required String? workingDirectory,
    required Map<String, String>? environment,
    Duration timeout = const Duration(seconds: 15),
  }) async {
    calls.add([executable, ...arguments]);
    return ProcessResult(0, exitCode, "", exitCode == 0 ? "" : "open failed");
  }

  @override
  Future<int> startDetached({required String executable, required List<String> arguments}) =>
      throw UnimplementedError();
}
