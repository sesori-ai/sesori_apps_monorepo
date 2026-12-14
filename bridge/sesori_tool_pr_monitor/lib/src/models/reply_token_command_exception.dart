/// The reply token command failed or printed nothing. It never carries the
/// command's output, which may hold a token.
final class const ReplyTokenCommandException({required final String executable, required final int exitCode})
    implements Exception {
  @override
  String toString() => exitCode == 0
      ? "the reply token command $executable printed no token"
      : "the reply token command $executable exited with $exitCode";
}
