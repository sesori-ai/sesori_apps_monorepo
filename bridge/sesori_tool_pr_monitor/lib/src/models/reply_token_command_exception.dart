/// The reply token command failed or printed nothing. It never carries the
/// command's stdout, which may hold a token. [stderr] is trimmed and capped
/// for local diagnostics and stays out of [toString], which agents read.
final class const ReplyTokenCommandException({
  required final String executable,
  required final int exitCode,
  required final String stderr,
}) implements Exception {
  @override
  String toString() => exitCode == 0
      ? "the reply token command $executable printed no token"
      : "the reply token command $executable exited with $exitCode";
}
