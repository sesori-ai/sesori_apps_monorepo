import "gh_cli_exception.dart";

/// GitHub refused a thread reply (HTTP 422), so it was not posted. It does
/// this while the replying account has an unsubmitted draft review on the PR.
final class const ThreadReplyRefusedException({required final GhCliException innerError}) implements Exception {
  @override
  String toString() =>
      "not posted, because GitHub refused the reply ($innerError). GitHub does this while the account has an "
      "unsubmitted draft review on the PR. If you sent several replies at once, try this one again. Otherwise ask the "
      "user to submit or discard their draft; do not do it yourself.";
}
