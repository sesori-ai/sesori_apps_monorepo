/// A reply was not posted because the reply token command gave no usable
/// token. [reason] never holds the token.
final class const ReplyNotPostedException({required final String reason}) implements Exception {
  @override
  String toString() => "reply not posted: $reason";
}
