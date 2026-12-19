/// What came of asking the auth server to email the Sesori Desktop link.
sealed class const DesktopLinkEmailResult();

/// The email went to [email], the account's own address.
final class const DesktopLinkEmailSent({required final String email}) extends DesktopLinkEmailResult;

/// The server answered with a known reason not to send.
final class const DesktopLinkEmailNotSent({required final DesktopLinkEmailNotSentReason reason})
    extends DesktopLinkEmailResult;

/// An answer this client does not know: a failure to report, not a reason to
/// show.
final class const DesktopLinkEmailUnexpected({
  required final DesktopLinkEmailUnexpectedAnswer answer,
  required final StackTrace stackTrace,
}) extends DesktopLinkEmailResult;

enum DesktopLinkEmailNotSentReason() {
  /// The account has no email address.
  accountEmailMissing,

  /// The account's emails for today are used up.
  dailyLimitReached,

  /// The email provider or the network failed; trying again may work.
  sendFailed,
}

/// An unknown answer, described without the response body or the address,
/// so it is safe to log and report.
final class const DesktopLinkEmailUnexpectedAnswer({
  required final DesktopLinkEmailUnexpectedKind kind,

  /// The HTTP status of a refusal; null for other kinds.
  required final int? status,

  /// The refusal's error when this client knows it; null otherwise.
  required final String? serverError,

  /// The type of a thrown error; null when nothing was thrown.
  required final String? thrownType,
}) implements Exception {
  @override
  String toString() =>
      "DesktopLinkEmailUnexpectedAnswer(kind: ${kind.name}, status: $status, serverError: $serverError, "
      "thrownType: $thrownType)";
}

enum DesktopLinkEmailUnexpectedKind() {
  /// A refusal whose status and error together are not a known one.
  refusal,

  /// A success without an address.
  blankEmail,

  /// A body that could not be read, or no body.
  unreadableResponse,

  /// The sign-in could not be refreshed.
  notAuthenticated,

  /// The HTTP client failed without a cause.
  generic,

  /// The request threw.
  thrown,
}
