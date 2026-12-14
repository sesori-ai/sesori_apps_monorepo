import "dart:io";

import "package:sesori_bridge_foundation/sesori_bridge_foundation.dart" show CommandResult;
import "package:sesori_tool_pr_monitor/src/api/reply_token_api.dart";
import "package:sesori_tool_pr_monitor/src/models/reply_token_command_exception.dart";
import "package:test/test.dart";

import "../support/fake_command_executor.dart";

void main() {
  test("a failed reply token command's stderr keeps its diagnostics with every credential redacted", () async {
    const ghToken = "ghs_abcdefghijklmnopqrstuvwxyz0123456789";
    const bearer = "eyJhbGciOiJSUzI1NiJ9.payload.signature";
    final executor = FakeCommandExecutor()
      ..enqueueResult(
        result: const CommandResult(
          exitCode: 1,
          stdout: "",
          stderr:
              "POST https://api.github.com/app/installations/42/access_tokens: 401 Bad credentials\n"
              "Authorization: Bearer $bearer\n"
              "retrying with $ghToken failed\n",
        ),
      );
    final log = _CapturedStderr();

    final error = await IOOverrides.runZoned(
      () =>
          ReplyTokenApi(commandExecutor: executor)
              .fetchToken(executable: "mint-token", arguments: const ["sesori"])
              .then<Object>((_) => fail("returned a token"), onError: (Object error) => error),
      stderr: () => log,
    );

    final stderrField = (error as ReplyTokenCommandException).stderr;
    for (final text in [stderrField, "$log"]) {
      expect(text, contains("access_tokens: 401 Bad credentials"));
      expect(text, contains("retrying with"));
      expect(text, isNot(contains(ghToken)));
      expect(text, isNot(contains(bearer)));
    }
  });
}

/// Collects what `Log` writes to stderr.
class _CapturedStderr() implements Stdout {
  final StringBuffer _buffer = StringBuffer();

  @override
  bool get hasTerminal => false;

  @override
  bool get supportsAnsiEscapes => false;

  @override
  void writeln([Object? object = ""]) => _buffer.writeln(object);

  @override
  String toString() => _buffer.toString();

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
