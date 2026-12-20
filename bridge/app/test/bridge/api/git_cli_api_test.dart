import "dart:async";
import "dart:convert";
import "dart:io";

import "package:sesori_bridge/src/api/git_cli_api.dart";
import "package:sesori_bridge/src/foundation/process_runner.dart";
import "package:sesori_bridge/src/foundation/streaming_process_runner.dart";
import "package:test/test.dart";

void main() {
  test("commitAll disables signing for the command-scoped identity", () async {
    final processRunner = _RecordingProcessRunner();
    final api = GitCliApi(
      streamingProcessRunner: const StreamingProcessRunner(),
      processRunner: processRunner,
      gitPathExists: ({required String gitPath}) => false,
    );

    final committed = await api.commitAll(
      projectPath: "/project",
      message: "Initial commit",
    );

    expect(committed, isTrue);
    expect(processRunner.workingDirectory, "/project");
    expect(processRunner.arguments, [
      "-c",
      "user.name=Sesori",
      "-c",
      "user.email=sesori@localhost",
      "-c",
      "commit.gpgSign=false",
      "commit",
      "--allow-empty",
      "-m",
      "Initial commit",
    ]);
  });

  test("isInsideGitWorkTree queries Git membership", () async {
    final processRunner = _RecordingProcessRunner(stdout: "true\n");
    final api = GitCliApi(
      streamingProcessRunner: const StreamingProcessRunner(),
      processRunner: processRunner,
      gitPathExists: ({required String gitPath}) => false,
    );

    final isInside = await api.isInsideGitWorkTree(projectPath: "/project/child");

    expect(isInside, isTrue);
    expect(processRunner.workingDirectory, "/project/child");
    expect(processRunner.arguments, ["rev-parse", "--is-inside-work-tree"]);
    expect(processRunner.environment, const {"LC_ALL": "C"});
  });

  test("isInsideGitWorkTree distinguishes non-repositories from operational failures", () async {
    final nonRepositoryApi = GitCliApi(
      processRunner: _RecordingProcessRunner(exitCode: 128, stderr: "fatal: not a git repository"),
      streamingProcessRunner: const StreamingProcessRunner(),
      gitPathExists: ({required String gitPath}) => false,
    );
    final failingApi = GitCliApi(
      processRunner: _RecordingProcessRunner(exitCode: 128, stderr: "fatal: detected dubious ownership"),
      streamingProcessRunner: const StreamingProcessRunner(),
      gitPathExists: ({required String gitPath}) => true,
    );

    expect(await nonRepositoryApi.isInsideGitWorkTree(projectPath: "/plain"), isFalse);
    await expectLater(
      failingApi.isInsideGitWorkTree(projectPath: "/mounted"),
      throwsA(isA<ProcessException>()),
    );
  });

  test("streams only the requested tracked-file prefix through the injected process boundary", () async {
    final process = _FakeStreamingProcess(
      stdoutChunks: [utf8.encode("a.dart\u0000b."), utf8.encode("dart\u0000c.dart\u0000")],
    );
    final runner = _FakeStreamingProcessRunner(process);
    final api = GitCliApi(
      processRunner: _RecordingProcessRunner(),
      streamingProcessRunner: runner,
      gitPathExists: ({required String gitPath}) => true,
    );

    final paths = await api.listTrackedFiles(projectPath: "/project", maximumPaths: 2);

    expect(paths, ["a.dart", "b.dart"]);
    expect(runner.executable, "git");
    expect(runner.arguments, ["ls-files", "--cached", "-z", "--", "."]);
    expect(runner.workingDirectory, "/project");
    expect(runner.environment, const {"LC_ALL": "C"});
  });

  test("tolerates malformed UTF-8 bytes in tracked filenames", () async {
    final process = _FakeStreamingProcess(
      stdoutChunks: [
        [...utf8.encode("good.dart\u0000bad_"), 0xff, ...utf8.encode(".dart\u0000")],
      ],
    );
    final api = GitCliApi(
      processRunner: _RecordingProcessRunner(),
      streamingProcessRunner: _FakeStreamingProcessRunner(process),
      gitPathExists: ({required String gitPath}) => true,
    );

    final paths = await api.listTrackedFiles(projectPath: "/project", maximumPaths: 10);

    expect(paths, ["good.dart", "bad_\uFFFD.dart"]);
  });

  test("checks Git failure after reaching the tracked-file limit", () async {
    final runner = _FakeStreamingProcessRunner(
      _FakeStreamingProcess(
        stdoutChunks: [utf8.encode("a.dart\u0000ignored.dart\u0000")],
        stderrChunks: [utf8.encode("fatal: index read failed")],
        exitCode: 128,
      ),
    );
    final api = GitCliApi(
      processRunner: _RecordingProcessRunner(),
      streamingProcessRunner: runner,
      gitPathExists: ({required String gitPath}) => true,
    );

    await expectLater(
      api.listTrackedFiles(projectPath: "/project", maximumPaths: 1),
      throwsA(
        isA<ProcessException>()
            .having((error) => error.errorCode, "errorCode", 128)
            .having((error) => error.message, "message", contains("index read failed")),
      ),
    );
  });

  test("rejects a non-positive tracked-file bound before starting Git", () async {
    final runner = _FakeStreamingProcessRunner(_FakeStreamingProcess(stdoutChunks: const []));
    final api = GitCliApi(
      processRunner: _RecordingProcessRunner(),
      streamingProcessRunner: runner,
      gitPathExists: ({required String gitPath}) => true,
    );

    await expectLater(
      () => api.listTrackedFiles(projectPath: "/unused", maximumPaths: 0),
      throwsArgumentError,
    );

    expect(runner.runCount, 0);
  });

  group("hasUncommittedChanges", () {
    GitCliApi api({required ProcessRunner runner}) => GitCliApi(
      processRunner: runner,
      streamingProcessRunner: const StreamingProcessRunner(),
      gitPathExists: ({required String gitPath}) => true,
    );

    test("reads porcelain status without optional locks", () async {
      final runner = _RecordingProcessRunner(stdout: " M a.dart\n");

      expect(
        await api(runner: runner).hasUncommittedChanges(projectPath: "/src/app/client", repositoryRoot: "/src/app"),
        isTrue,
      );
      expect(runner.workingDirectory, "/src/app/client");
      expect(runner.arguments, ["status", "--porcelain", "--", "."]);
      // Git looks for its repository no higher than the checked root.
      expect(runner.environment, const {"LC_ALL": "C", "GIT_OPTIONAL_LOCKS": "0", "GIT_CEILING_DIRECTORIES": "/src"});
      expect(
        await api(runner: _RecordingProcessRunner()).hasUncommittedChanges(projectPath: "/p", repositoryRoot: "/p"),
        isFalse,
      );
    });

    test("is no work tree only when git says it is not a repository", () async {
      final runner = _RecordingProcessRunner(exitCode: 128, stderr: "fatal: not a git repository");

      expect(
        await api(runner: runner).hasUncommittedChanges(projectPath: "/project", repositoryRoot: "/project"),
        isNull,
      );
    });

    test("throws any other failure with its exit code and trimmed stderr, never its output", () async {
      final runner = _RecordingProcessRunner(
        exitCode: 128,
        stdout: "secret file contents",
        stderr: "fatal: index file corrupt\n${"x" * 2000}",
      );

      await expectLater(
        api(runner: runner).hasUncommittedChanges(projectPath: "/src/app", repositoryRoot: "/src/app"),
        throwsA(
          isA<ProcessException>()
              .having((error) => error.errorCode, "errorCode", 128)
              .having((error) => error.arguments, "arguments", ["status", "--porcelain", "--", "."])
              .having((error) => error.message, "message", startsWith("exited with 128: fatal: index file corrupt"))
              .having((error) => error.message.length, "message length", lessThanOrEqualTo(520))
              .having((error) => error.toString(), "text", isNot(contains("secret file contents"))),
        ),
      );
    });

    test("lets a timeout or a git that cannot start reach the caller", () async {
      for (final error in <Object>[
        TimeoutException("git timed out after 0:00:15", const Duration(seconds: 15)),
        const ProcessException("git", ["status"], "No such file or directory", 2),
      ]) {
        await expectLater(
          api(runner: _ThrowingProcessRunner(error: error)).hasUncommittedChanges(
            projectPath: "/project",
            repositoryRoot: "/project",
          ),
          throwsA(same(error)),
        );
      }
    });
  });

  group("worktrees in a real repository", () {
    final api = GitCliApi(
      streamingProcessRunner: const StreamingProcessRunner(),
      processRunner: ProcessRunner(),
      gitPathExists: ({required String gitPath}) => true,
    );
    late Directory root;
    late String repoPath;
    late String worktreePath;
    late String baseCommit;

    Future<String> git({required String cwd, required List<String> args}) async {
      final result = await Process.run(
        "git",
        ["-c", "user.name=Test", "-c", "user.email=test@example.com", "-c", "commit.gpgSign=false", ...args],
        workingDirectory: cwd,
      );
      if (result.exitCode != 0) fail("git ${args.join(" ")} failed: ${result.stderr}");
      return result.stdout.toString().trim();
    }

    Future<void> commit({required String cwd, required String message}) =>
        git(cwd: cwd, args: ["commit", "--quiet", "--allow-empty", "-m", message]);

    setUp(() async {
      root = await Directory.systemTemp.createTemp("git_no_branch_test_");
      repoPath = "${root.path}/repo";
      worktreePath = "${root.path}/worktree";
      await git(cwd: root.path, args: ["init", "--quiet", repoPath]);
      await commit(cwd: repoPath, message: "base");
      baseCommit = await git(cwd: repoPath, args: ["rev-parse", "HEAD"]);
    });

    tearDown(() => root.delete(recursive: true));

    test("createWorktree starts a detached HEAD at the start point without creating a branch", () async {
      final baseBranch = await git(cwd: repoPath, args: ["rev-parse", "--abbrev-ref", "HEAD"]);
      await commit(cwd: repoPath, message: "tip");
      final tipCommit = await git(cwd: repoPath, args: ["rev-parse", "HEAD"]);

      final created = await api.createWorktree(
        projectPath: repoPath,
        worktreePath: worktreePath,
        startPoint: baseBranch,
      );

      expect(created, isTrue);
      final symbolicRef = await Process.run("git", ["symbolic-ref", "-q", "HEAD"], workingDirectory: worktreePath);
      expect(symbolicRef.exitCode, isNot(0), reason: "HEAD must be detached");
      expect(await git(cwd: worktreePath, args: ["rev-parse", "HEAD"]), tipCommit);
      expect(await git(cwd: repoPath, args: ["for-each-ref", "--format=%(refname:short)", "refs/heads"]), baseBranch);
    });

    test("flags a commit made on a detached HEAD", () async {
      await git(cwd: repoPath, args: ["worktree", "add", "--quiet", "--detach", worktreePath, baseCommit]);
      await commit(cwd: worktreePath, message: "detached work");

      final snapshot = await api.inspectWorktreeSafety(worktreePath: worktreePath, baseCommit: baseCommit);

      expect(snapshot.hasCommitsOnNoBranch, isTrue);
      expect(snapshot.hasUnstagedChanges, isFalse);
    });

    test("a detached HEAD at the base commit stays clean after the base branch is rewritten", () async {
      await git(cwd: repoPath, args: ["worktree", "add", "--quiet", "--detach", worktreePath, baseCommit]);
      // No branch reaches the base commit any more; only its exclusion keeps it clean.
      await git(cwd: repoPath, args: ["commit", "--quiet", "--allow-empty", "--amend", "-m", "rewritten base"]);

      final snapshot = await api.inspectWorktreeSafety(worktreePath: worktreePath, baseCommit: baseCommit);

      expect(snapshot.hasCommitsOnNoBranch, isFalse);
    });

    test("new commits on a branch are clean", () async {
      await git(cwd: repoPath, args: ["worktree", "add", "--quiet", "-b", "sesori/task", worktreePath, baseCommit]);
      await commit(cwd: worktreePath, message: "branch work");

      final snapshot = await api.inspectWorktreeSafety(worktreePath: worktreePath, baseCommit: baseCommit);

      expect(snapshot.hasCommitsOnNoBranch, isFalse);
    });
  });
}

class _RecordingProcessRunner({
  final String stdout = "",
  final String stderr = "",
  final int exitCode = 0,
}) implements ProcessRunner {
  @override
  void killRunning() {}
  List<String>? arguments;
  String? workingDirectory;
  Map<String, String>? environment;

  @override
  Future<ProcessResult> run({
    required String executable,
    required List<String> arguments,
    required String? workingDirectory,
    required Map<String, String>? environment,
    Duration timeout = const Duration(seconds: 15),
  }) async {
    expect(executable, "git");
    this.arguments = arguments;
    this.workingDirectory = workingDirectory;
    this.environment = environment;
    return ProcessResult(1, exitCode, stdout, stderr);
  }

  @override
  Future<int> startDetached({
    required String executable,
    required List<String> arguments,
  }) {
    throw UnimplementedError();
  }
}

class _FakeStreamingProcessRunner(final StreamingProcess process) extends StreamingProcessRunner {
  int runCount = 0;
  String? executable;
  List<String>? arguments;
  String? workingDirectory;
  Map<String, String>? environment;

  @override
  Future<T> run<T>({
    required String executable,
    required List<String> arguments,
    required Future<T> Function({required StreamingProcess process}) operation,
    required String? workingDirectory,
    required Map<String, String>? environment,
    Duration? timeout = const Duration(seconds: 15),
  }) {
    runCount++;
    this.executable = executable;
    this.arguments = arguments;
    this.workingDirectory = workingDirectory;
    this.environment = environment;
    return operation(process: process);
  }
}

class _FakeStreamingProcess({
  required final List<List<int>> stdoutChunks,
  final List<List<int>> stderrChunks = const [],
  final int _exitCode = 0,
}) implements StreamingProcess {
  @override
  int get pid => 0;

  @override
  Stream<List<int>> get stdout => Stream.fromIterable(stdoutChunks);

  @override
  Stream<List<int>> get stderr => Stream.fromIterable(stderrChunks);

  @override
  Future<int> get exitCode async => _exitCode;

  @override
  Future<void> closeStdin() async {}

  @override
  bool kill() => true;
}

class _ThrowingProcessRunner({required final Object error}) extends ProcessRunner {
  @override
  Future<ProcessResult> run({
    required String executable,
    required List<String> arguments,
    required String? workingDirectory,
    required Map<String, String>? environment,
    Duration timeout = const Duration(seconds: 15),
  }) async => throw error;

  @override
  String toString() => "throws $error";
}
