/// What came of asking the auth server to email the Sesori Desktop link.
sealed class const DesktopLinkEmailResult();

/// The email went to [email], the account's own address.
final class const DesktopLinkEmailSent({required final String email}) extends DesktopLinkEmailResult;

/// The server answered with a known reason not to send.
final class const DesktopLinkEmailNotSent({required final DesktopLinkEmailNotSentReason reason})
    extends DesktopLinkEmailResult;

enum DesktopLinkEmailNotSentReason() {
  /// The account has no email address.
  accountEmailMissing,

  /// The account's emails for today are used up.
  dailyLimitReached,

  /// The email provider, the network or the deadline failed; trying again may
  /// work.
  sendFailed,
}

/// An answer this client does not know: a failure to report, not a reason to
/// show. Response bodies can carry the address, so no variant holds one, and
/// [toString] names only the variant, a status and a known error name: safe to
/// log and report.
sealed class const DesktopLinkEmailUnexpected({required final StackTrace stackTrace})
    extends DesktopLinkEmailResult
    implements Exception;

/// A refusal whose [status] and [serverError] together mean nothing to this
/// client. [serverError] is the wire name of the error as the client read it,
/// `unknown` for one it does not know.
final class const DesktopLinkEmailUnknownRefusal({
  required final int status,
  required final String serverError,
  required super.stackTrace,
}) extends DesktopLinkEmailUnexpected {
  @override
  String toString() => "DesktopLinkEmailUnknownRefusal(status: $status, serverError: $serverError)";
}

/// A refusal whose body is missing or not the server's error shape.
final class const DesktopLinkEmailUnreadableRefusal({required final int status, required super.stackTrace})
    extends DesktopLinkEmailUnexpected {
  @override
  String toString() => "DesktopLinkEmailUnreadableRefusal(status: $status)";
}

/// A success without an address.
final class const DesktopLinkEmailBlankAddress({required super.stackTrace}) extends DesktopLinkEmailUnexpected {
  @override
  String toString() => "DesktopLinkEmailBlankAddress()";
}

/// A success body that could not be read.
final class const DesktopLinkEmailUnreadableResponse({required super.stackTrace}) extends DesktopLinkEmailUnexpected {
  @override
  String toString() => "DesktopLinkEmailUnreadableResponse()";
}

/// The sign-in could not be refreshed for the request.
final class const DesktopLinkEmailNotAuthenticated({required super.stackTrace}) extends DesktopLinkEmailUnexpected {
  @override
  String toString() => "DesktopLinkEmailNotAuthenticated()";
}

/// The HTTP client failed without a cause.
final class const DesktopLinkEmailClientFailure({required super.stackTrace}) extends DesktopLinkEmailUnexpected {
  @override
  String toString() => "DesktopLinkEmailClientFailure()";
}

/// The request threw [cause]; [stackTrace] is where it was thrown. The cause
/// can quote a response body, so only its type is ever rendered.
final class const DesktopLinkEmailThrown({required final Object cause, required super.stackTrace})
    extends DesktopLinkEmailUnexpected {
  @override
  String toString() => "DesktopLinkEmailThrown(cause: ${cause.runtimeType.toString()})";
}
