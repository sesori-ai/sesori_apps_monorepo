/// Programs whose next word names a task when it is one of [_tasks], so
/// "flutter test" says more than "flutter".
const _taskRunners = {
  "npm", "pnpm", "yarn", "bun", "flutter", "dart", "cargo", "go", "make", "just", //
  "docker", "git", "gradle", "gradlew", "mvn", "dotnet", "swift", "rake",
};

/// Tasks that take no password or key. A word that isn't one of them can be a
/// key itself or announce one, as in `docker login`.
const _tasks = {
  "test", "run", "build", "dev", "start", "serve", "up", "watch", "compose", //
  "lint", "format", "analyze", "check", "install", "assemble", "package", "clone", "fetch", "pull", "push",
};

/// Runners whose next word names a script of the project.
const _scriptRunners = {"yarn", "make", "just", "rake"};

/// Runners that take a script's name after `run`.
const _runsScripts = {"npm", "pnpm", "yarn", "bun"};

/// `sh -c '…'`, as harnesses wrap what they run.
final _shellWrapper = RegExp(r"""^(?:/[\w./-]+/)?(?:ba|z|da)?sh\s+-l?c\s+(['"])(.*)\1$""", dotAll: true);

/// `cd folder &&` or `NAME=value` before the real command, with plain or fully
/// quoted values only.
final _leading = RegExp(
  r"""^(?:cd\s+(?:"[^"\\`$]*"|'[^']*'|[^\s'"\\`$;&|()<>]+)\s*&&\s*"""
  r"""|[A-Za-z_]\w*=(?:"[^"\\`$]*"|'[^']*'|[^\s'"\\`$;&|()<>]*)\s+)""",
);

/// A first word that can only be a program or its path. An assignment, a quote,
/// a variable or an address in it would make its last path part a key's end.
final _programPath = RegExp(r"^[\w.~+/-]+$");
final _program = RegExp(r"^[A-Za-z]{1,20}(?:[._-][a-z]{1,12}){0,2}[0-9]{0,2}(?:\.[0-9]{1,2})?$");
final _plainWord = RegExp(r"^[a-z]{1,16}(?:[:_-][a-z]{1,16}){0,2}$");

/// Names a command in the few words that may be shown outside its chat.
class const CommandShortNamer() {
  /// The short form of [command] that may be shown outside its chat, or null
  /// when it can only be counted.
  ///
  /// It keeps what is known to be harmless instead of removing what looks like a
  /// key: the program's name, for a [_taskRunners] program its task, and the name
  /// of a script it runs. Nothing after those ever gets through.
  String? shortNameOf({required String command}) {
    var rest = command.trim();
    if (_shellWrapper.firstMatch(rest)?.group(2) case final inner?) rest = inner.trim();
    for (var skipped = _leading.matchAsPrefix(rest); skipped != null; skipped = _leading.matchAsPrefix(rest)) {
      rest = rest.substring(skipped.end);
    }
    final words = rest.split(RegExp(r"\s+"));
    if (!_programPath.hasMatch(words.first)) return null;
    final program = words.first.split("/").last;
    if (!_program.hasMatch(program)) return null;
    if (!_taskRunners.contains(program)) return program;
    return switch (words.skip(1).takeWhile(_plainWord.hasMatch).toList()) {
      ["run", final script, ...] when _runsScripts.contains(program) => "$program run $script",
      [final task, ...] when _tasks.contains(task) || _scriptRunners.contains(program) => "$program $task",
      _ => program,
    };
  }
}
