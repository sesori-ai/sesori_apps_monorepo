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
  required final Object error,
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
