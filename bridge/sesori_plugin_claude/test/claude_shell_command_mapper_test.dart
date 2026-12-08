import "package:claude_plugin/src/repositories/mappers/claude_shell_command_mapper.dart";
import "package:test/test.dart";

void main() {
  group("ClaudeShellCommandMapper.summary", () {
    test("keeps a one-line command", () {
      expect(ClaudeShellCommandMapper.summary(input: {"command": "  npm run dev  "}), "npm run dev");
    });

    test("marks the lines it drops", () {
      expect(ClaudeShellCommandMapper.summary(input: {"command": "cd app\nnpm test"}), "cd app …");
    });

    test("caps a long first line at 200 characters", () {
      final summary = ClaudeShellCommandMapper.summary(input: {"command": "x" * 300});
      expect(summary, "${"x" * 200}…");
    });

    test("has nothing for a missing or blank command", () {
      expect(ClaudeShellCommandMapper.summary(input: {"description": "Build"}), isNull);
      expect(ClaudeShellCommandMapper.summary(input: {"command": " \n "}), isNull);
    });
  });
}
