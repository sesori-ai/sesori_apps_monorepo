/// How sending an approved issue report ended.
sealed class const IssueReportSendResult();

/// The Sesori team has the report, including when the server already had it
/// from an earlier attempt.
final class const IssueReportSent() implements IssueReportSendResult;

final class const IssueReportSendFailed({required final IssueReportSendFailure failure})
    implements IssueReportSendResult;

/// Why a report was not sent, as the editor explains it.
enum IssueReportSendFailure() {
  /// Too many reports from this account in the last hour.
  rateLimited,

  /// The server refused the report's content.
  rejected,

  /// The server answered with another error, such as a 404 or a 5xx.
  serverError,

  /// The server could not be reached.
  unavailable,
}
