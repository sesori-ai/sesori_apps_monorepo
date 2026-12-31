import "package:sesori_shared/sesori_shared.dart";

import "../../../capabilities/server_connection/request_computer.dart";

/// What an issue report editor opens with.
sealed class const IssueReportOrigin();

/// An empty report from Settings → Report an issue.
final class const IssueReportFromSettings() implements IssueReportOrigin;

/// A draft an agent filed as a report To-do, already redacted by the bridge.
/// The editor opens pre-filled with it.
final class const IssueReportFromAgent({
  /// The computer the To-do is on.
  required final OnlyComputer computer,

  /// The report To-do's id. It is the report's submission id, so a resend
  /// after a failed settle is answered as a duplicate.
  required final String todoId,

  /// The To-do's title.
  required final String title,

  /// The To-do's details.
  required final String description,

  /// The excerpt and versions the draft carries.
  required final SesoriInboxIssueReport report,
}) implements IssueReportOrigin;
