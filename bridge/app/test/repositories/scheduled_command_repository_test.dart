@TestOn("!windows")
library;

import "dart:async";
import "dart:io";

import "package:clock/clock.dart";
import "package:path/path.dart" as p;
import "package:sesori_bridge/src/api/filesystem_api.dart";
import "package:sesori_bridge/src/api/shell_command_api.dart";
import "package:sesori_bridge/src/foundation/process_runner.dart";
import "package:sesori_bridge/src/foundation/streaming_process_runner.dart";
import "package:sesori_bridge/src/repositories/models/output_redactor.dart";
import "package:sesori_bridge/src/repositories/models/scheduled_command_result.dart";
import "package:sesori_bridge/src/repositories/models/stored_secret.dart";
import "package:sesori_bridge/src/repositories/prompt_upload_repository.dart";
import "package:sesori_bridge/src/repositories/scheduled_command_repository.dart";
import "package:sesori_bridge/src/services/secret_output_masker.dart";
import "package:sesori_bridge_foundation/sesori_bridge_foundation.dart" show PlatformOs;
import "package:test/test.dart";

import "../helpers/fake_network_reachability.dart";

void main() {
  late Directory root;
  late Directory project;
  late ScheduledCommandRepository commands;
  late PromptUploadRepository outputs;
  late FakeNetworkReachability network;

  setUp(() {
    network = FakeNetworkReachability();
    root = Directory.systemTemp.createTempSync("scheduled_command_test_");
    addTearDown(() => root.deleteSync(recursive: true));
    project = Directory(p.join(root.path, "project"))..createSync();
    commands = ScheduledCommandRepository(
      shell: ShellCommandApi.forPlatform(
        platform: PlatformOs.linux,
        runner: const StreamingProcessRunner(),
        clock: const Clock(),
        waitTimeout: ShellCommandApi.waitOnTimer,
        tools: ProcessRunner(),
        environment: const {"SHELL": "/bin/sh"},
      ),
      files: const FilesystemApi(),
      network: network,
    );
    outputs = PromptUploadRepository(filesystemApi: const FilesystemApi(), uploadsRoot: p.join(root.path, "output"));
  });

  Future<ScheduledCommandResult> run({
    required String command,
    Duration timeout = const Duration(seconds: 30),
    Future<void>? stop,
    Map<String, String>? environment,
    OutputRedactor? redactor,
  }) async {
    return await commands.run(
      folder: await outputs.reserveFolder(sessionId: "s1"),
      command: command,
      workingDirectory: project.path,
      environment: environment,
      timeout: timeout,
      stop: stop ?? Completer<void>().future,
      redactor: redactor,
    );
  }

  test("reports the exit code and keeps each stream in its own file in an owner-only folder", () async {
    final result = await run(command: "pwd; echo 'two words' >&2; exit 3");

    switch (result) {
      case ScheduledCommandExited(:final exitCode, :final stdout, :final stderr):
        expect(exitCode, 3);
        expect(stdout.text?.trim(), project.resolveSymbolicLinksSync());
        expect(stderr.text, "two words\n");
        expect(stderr.wordCount, 2);
        final stdoutPath = stdout.path ?? fail("stdout was not saved");
        expect(p.isWithin(p.join(root.path, "output", "s1"), stdoutPath), isTrue);
        expect(File(stderr.path ?? fail("stderr was not saved")).readAsStringSync(), "two words\n");
        expect(Directory(p.dirname(stdoutPath)).statSync().mode & 0x3F, 0, reason: "group and others have no access");
      case final other:
        fail("ran as $other");
    }
  });

  test("a long stream keeps only its count and last lines in memory", () async {
    final result = await run(command: r"i=0; while [ $i -lt 5000 ]; do echo line $i; i=$((i+1)); done");

    switch (result) {
      case ScheduledCommandExited(:final stdout):
        expect(stdout.text, isNull);
        expect(stdout.wordCount, 10000);
        expect(stdout.lastLines, hasLength(20));
        expect(stdout.lastLines.last, "line 4999");
        expect(File(stdout.path ?? fail("stdout was not saved")).readAsLinesSync(), hasLength(5000));
      case final other:
        fail("ran as $other");
    }
  });

  group("with a redactor", () {
    const secret = "Split-Secret-Value-42";
    const redactor = SecretOutputRedactor(value: SecretKeyValue(key: secret));

    test("a value split across two chunks is hidden in the text and the file", () async {
      // The pause sends the value's two halves as two chunks, the first past
      // what the redactor holds back.
      final result = await run(
        command: r"printf '%0300d token=Split-Se' 0; sleep 0.3; printf 'cret-Value-42 done\n'",
        redactor: redactor,
      );

      switch (result) {
        case ScheduledCommandExited(:final stdout):
          final expected = "${"0" * 300} token=[secret hidden] done\n";
          expect(stdout.text, expected);
          expect(File(stdout.path ?? fail("stdout was not saved")).readAsStringSync(), expected);
        case final other:
          fail("ran as $other");
      }
    });

    test("a command killed partway through a value leaves none of it in the text or the file", () async {
      final result = await run(
        command: "printf 'begin Split-Secr'; exec sleep 30",
        timeout: const Duration(milliseconds: 500),
        redactor: redactor,
      );

      switch (result) {
        case ScheduledCommandTimedOut(:final stdout):
          expect(stdout.text, isNot(contains("Split")));
          expect(stdout.lastLines.join(), isNot(contains("Split")));
          expect(File(stdout.path ?? fail("stdout was not saved")).readAsStringSync(), isNot(contains("Split")));
        case final other:
          fail("ran as $other");
      }
    });

    test("a value in an unterminated last line is hidden in the text, the last lines and the file", () async {
      final result = await run(command: "printf 'line\\nlast $secret' >&2", redactor: redactor);

      switch (result) {
        case ScheduledCommandExited(:final stderr):
          expect(stderr.text, "line\nlast [secret hidden]");
          expect(stderr.lastLines, ["line", "last [secret hidden]"]);
          expect(
            File(stderr.path ?? fail("stderr was not saved")).readAsStringSync(),
            "line\nlast [secret hidden]",
          );
        case final other:
          fail("ran as $other");
      }
    });
  });

  test("a command past its timeout is killed", () async {
    // The command writes its pid, which `exec` hands to the sleep, once it
    // printed its line; its timeout passes only then, however slow the machine.
    final ready = p.join(root.path, "ready");
    commands = ScheduledCommandRepository(
      shell: ShellCommandApi.forPlatform(
        platform: PlatformOs.linux,
        runner: const StreamingProcessRunner(),
        clock: const Clock(),
        waitTimeout: ({required timeout}) async {
          while (!File(ready).existsSync()) {
            await Future<void>.delayed(const Duration(milliseconds: 10));
          }
        },
        tools: ProcessRunner(),
        environment: const {"SHELL": "/bin/sh"},
      ),
      files: const FilesystemApi(),
      network: network,
    );

    final result = await run(
      command: "echo started; echo \$\$ > '$ready.tmp' && mv '$ready.tmp' '$ready'; exec sleep 30",
      timeout: const Duration(minutes: 1),
    );

    expect(
      result,
      isA<ScheduledCommandTimedOut>()
          .having((timedOut) => timedOut.timeout, "timeout", const Duration(minutes: 1))
          .having((timedOut) => timedOut.stdout.text, "stdout", "started\n"),
    );
    final pid = File(ready).readAsStringSync().trim();
    expect(Process.runSync("kill", ["-0", pid]).exitCode, isNot(0), reason: "the sleep was killed");
  });

  test("a command that fails while the computer is offline reads as offline, not failed", () async {
    network.online = false;

    final result = await run(command: "echo fetching; exit 6");

    expect(result, isA<ScheduledCommandOffline>().having((offline) => offline.stdout.text, "stdout", "fetching\n"));
    expect(network.checks, 1);
  });

  test("a command that fails online stays a failure, and one that works asks nothing", () async {
    expect(await run(command: "exit 0"), isA<ScheduledCommandExited>());
    expect(network.checks, 0, reason: "a command that works costs no lookup");

    expect(await run(command: "exit 6"), isA<ScheduledCommandExited>().having((exited) => exited.exitCode, "code", 6));
    expect(network.checks, 1);
  });

  test("a command the computer slept through is killed as interrupted by sleep, not failed", () async {
    var checks = 0;
    // Each reading is a minute after the last, as after a sleep.
    final sleepy = ScheduledCommandRepository(
      shell: ShellCommandApi.forPlatform(
        platform: PlatformOs.linux,
        runner: const StreamingProcessRunner(),
        clock: Clock(() => DateTime(2026).add(Duration(minutes: checks++))),
        waitTimeout: ShellCommandApi.waitOnTimer,
        tools: ProcessRunner(),
        environment: const {"SHELL": "/bin/sh"},
      ),
      files: const FilesystemApi(),
      network: network,
    );

    final result = await sleepy
        .run(
          folder: await outputs.reserveFolder(sessionId: "s1"),
          command: "echo started; exec sleep 30",
          workingDirectory: project.path,
          environment: null,
          timeout: const Duration(seconds: 30),
          stop: Completer<void>().future,
          redactor: null,
        )
        .timeout(const Duration(seconds: 10));

    expect(
      result,
      isA<ScheduledCommandInterruptedBySleep>().having((slept) => slept.stdout.text, "stdout", "started\n"),
    );
  });

  test("a deadline that comes due on a wake before the next sleep check reads as interrupted by sleep", () async {
    var readings = 0;
    // The deadline comes before the first check, a minute after the run began.
    final sleepy = ScheduledCommandRepository(
      shell: ShellCommandApi.forPlatform(
        platform: PlatformOs.linux,
        runner: const StreamingProcessRunner(),
        clock: Clock(() => DateTime(2026).add(Duration(minutes: readings++))),
        waitTimeout: ShellCommandApi.waitOnTimer,
        tools: ProcessRunner(),
        environment: const {"SHELL": "/bin/sh"},
      ),
      files: const FilesystemApi(),
      network: network,
    );

    final result = await sleepy
        .run(
          folder: await outputs.reserveFolder(sessionId: "s1"),
          command: "exec sleep 30",
          workingDirectory: project.path,
          environment: null,
          timeout: const Duration(milliseconds: 300),
          stop: Completer<void>().future,
          redactor: null,
        )
        .timeout(const Duration(seconds: 10));

    expect(result, isA<ScheduledCommandInterruptedBySleep>());
  });

  test("a stop kills a running command", () async {
    final ready = p.join(root.path, "ready");
    final stop = Completer<void>();
    // Stopped once it has printed: a login shell can take a while to start.
    final result = run(command: "echo started; touch '$ready'; exec sleep 30", stop: stop.future);
    while (!File(ready).existsSync()) {
      await Future<void>.delayed(const Duration(milliseconds: 20));
    }
    stop.complete();

    expect(
      await result.timeout(const Duration(seconds: 10)),
      isA<ScheduledCommandStopped>().having((stopped) => stopped.stdout.text, "stdout", "started\n"),
    );
  });

  test("a stop kills the processes the command started too", () async {
    final pidFile = p.join(root.path, "child.pid");
    final stop = Completer<void>();
    final result = run(command: "sleep 30 & echo \$! > '$pidFile'; wait", stop: stop.future);
    while (!File(pidFile).existsSync() || File(pidFile).readAsStringSync().trim().isEmpty) {
      await Future<void>.delayed(const Duration(milliseconds: 20));
    }
    final child = File(pidFile).readAsStringSync().trim();
    stop.complete();

    expect(await result.timeout(const Duration(seconds: 10)), isA<ScheduledCommandStopped>());
    var alive = true;
    for (var attempt = 0; alive && attempt < 50; attempt++) {
      await Future<void>.delayed(const Duration(milliseconds: 20));
      alive = Process.runSync("kill", ["-0", child]).exitCode == 0;
    }
    expect(alive, isFalse);
  });

  test("a stream whose file cannot be written is still counted", () async {
    final result = await commands.run(
      folder: p.join(root.path, "missing"),
      command: "echo hello",
      workingDirectory: project.path,
      environment: null,
      timeout: const Duration(seconds: 30),
      stop: Completer<void>().future,
      redactor: null,
    );

    expect(
      result,
      isA<ScheduledCommandExited>().having(
        (exited) => exited.stdout,
        "stdout",
        isA<CommandStreamOutput>()
            .having((stdout) => stdout.path, "path", isNull)
            .having((stdout) => stdout.text, "text", "hello\n"),
      ),
    );
  });

  test("a missing working directory could not start", () async {
    final result = await commands.run(
      folder: await outputs.reserveFolder(sessionId: "s1"),
      command: "true",
      workingDirectory: p.join(root.path, "gone"),
      environment: null,
      timeout: const Duration(seconds: 30),
      stop: Completer<void>().future,
      redactor: null,
    );

    expect(result, isA<ScheduledCommandCouldNotStart>());
  });

  test("adds the given environment to the bridge's own", () async {
    final result = await run(
      command: r'echo "$SESORI_DUTY_ID"; test -n "$PATH"',
      environment: const {"SESORI_DUTY_ID": "duty-1"},
    );

    expect(
      result,
      isA<ScheduledCommandExited>()
          .having((exited) => exited.exitCode, "exitCode", 0)
          .having((exited) => exited.stdout.text, "stdout", "duty-1\n"),
    );
  });

  test("a command that reads stdin does not wait for it", () async {
    expect(await run(command: "cat"), isA<ScheduledCommandExited>().having((exited) => exited.exitCode, "exitCode", 0));
  });
}
