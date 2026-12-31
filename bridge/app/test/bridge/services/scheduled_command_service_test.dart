import "dart:async";
import "dart:io";

import "package:clock/clock.dart";
import "package:path/path.dart" as p;
import "package:sesori_bridge/src/api/filesystem_api.dart";
import "package:sesori_bridge/src/repositories/models/output_redactor.dart";
import "package:sesori_bridge/src/repositories/models/scheduled_command_result.dart";
import "package:sesori_bridge/src/repositories/prompt_upload_repository.dart";
import "package:sesori_bridge/src/repositories/scheduled_command_repository.dart";
import "package:sesori_bridge/src/services/scheduled_command_result_formatter.dart";
import "package:sesori_bridge/src/services/scheduled_command_service.dart";
import "package:test/test.dart";

void main() {
  test("dispose stops a running command and waits for it", () async {
    final root = Directory.systemTemp.createTempSync("scheduled_command_service_test_");
    addTearDown(() => root.deleteSync(recursive: true));
    final commands = _StoppableCommands();
    final service = ScheduledCommandService(
      commands: commands,
      outputs: PromptUploadRepository(filesystemApi: const FilesystemApi(), uploadsRoot: p.join(root.path, "output")),
      formatter: const ScheduledCommandResultFormatter(),
      clock: const Clock(),
    );

    final result = service.run(outputKey: "s1", command: "sleep 30", workingDirectory: root.path);
    await commands.started.future;
    await service.dispose();

    expect(await result, startsWith("stopped by a bridge shutdown"));
    expect(Directory(p.join(root.path, "output", "s1")).listSync(), hasLength(1));
  });

  test("runForResult passes its timeout and environment, returns how it ended and deletes its output", () async {
    final root = Directory.systemTemp.createTempSync("scheduled_command_service_test_");
    addTearDown(() => root.deleteSync(recursive: true));
    final commands = _StoppableCommands();
    final service = ScheduledCommandService(
      commands: commands,
      outputs: PromptUploadRepository(filesystemApi: const FilesystemApi(), uploadsRoot: p.join(root.path, "output")),
      formatter: const ScheduledCommandResultFormatter(),
      clock: const Clock(),
    );

    final folder = await service.reserveOutput(outputKey: "duty-script-1");
    final result = service.runForResult(
      outputKey: "duty-script-1",
      folder: folder,
      command: "check",
      workingDirectory: root.path,
      timeout: const Duration(seconds: 60),
      environment: const {"SESORI_DUTY_ID": "duty-1"},
      redactor: null,
    );
    expect(commands.started.isCompleted, isTrue, reason: "nothing is awaited before the start");
    expect(Directory(p.join(root.path, "output", "duty-script-1")).existsSync(), isTrue);
    await service.dispose();

    expect(await result, isA<ScheduledCommandStopped>());
    expect(commands.timeout, const Duration(seconds: 60));
    expect(commands.environment, {"SESORI_DUTY_ID": "duty-1"});
    expect(Directory(p.join(root.path, "output", "duty-script-1")).existsSync(), isFalse);
  });
}

/// Runs until its stop completes.
class _StoppableCommands() implements ScheduledCommandRepository {
  final Completer<void> started = Completer<void>();
  Duration? timeout;
  Map<String, String>? environment;

  @override
  Future<ScheduledCommandResult> run({
    required String folder,
    required String command,
    required String workingDirectory,
    required Map<String, String>? environment,
    required Duration timeout,
    required Future<void> stop,
    required OutputRedactor? redactor,
  }) async {
    this.timeout = timeout;
    this.environment = environment;
    started.complete();
    await stop;
    const empty = CommandStreamOutput(path: null, wordCount: 0, lastLines: [], text: "");
    return const ScheduledCommandStopped(stdout: empty, stderr: empty);
  }
}
