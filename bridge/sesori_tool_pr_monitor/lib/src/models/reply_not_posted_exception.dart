/// A reply was not posted because the reply token command gave no usable
/// token. [reason] and [innerError], the error that stopped it, never hold
/// the token.
final class const ReplyNotPostedException({required final String reason, required final Object innerError})
    implements Exception {
  @override
  String toString() => "reply not posted: $reason ($innerError)";
}
