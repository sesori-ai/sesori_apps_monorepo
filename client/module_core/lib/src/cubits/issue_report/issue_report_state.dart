import "package:freezed_annotation/freezed_annotation.dart";

import "../../capabilities/issue_report/issue_report_submit_request.dart";
import "../../services/models/issue_report_send_result.dart";

part "issue_report_state.freezed.dart";

/// One issue report editor: the fields as the user left them, the attachment
/// ticks and where sending stands.
@Freezed()
sealed class IssueReportState with _$IssueReportState {
  const factory({
    /// Created once per editor and kept for every retry, so the server
    /// answers a resend as a duplicate.
    required String submissionId,
    required String title,
    required String description,

    /// The agent's error excerpt; null when the draft has none, so the editor
    /// shows no excerpt attachment.
    required String? excerpt,
    required bool includeVersions,
    required bool includeExcerpt,

    /// Whether the team may email the user about this report.
    required bool contactAllowed,

    /// Whether the auth server said the account has no address, so the editor
    /// asks for one beside the permission.
    required bool accountHasNoEmail,
    required String contactEmail,

    /// The versions attachment's preview; null until read.
    required IssueReportVersionsAttachment? versions,
    required IssueReportSendStatus send,
  }) = _IssueReportState;
}

extension IssueReportStateContact on IssueReportState {
  bool get asksForContactEmail => contactAllowed && accountHasNoEmail;
}

/// Where sending the report stands.
sealed class const IssueReportSendStatus();

/// The user is editing the report.
final class const IssueReportEditing() implements IssueReportSendStatus;

/// Redacting the report into the payload the user will approve.
final class const IssueReportPreparing() implements IssueReportSendStatus;

/// The confirmation shows [request], the exact payload a confirm sends.
final class const IssueReportConfirming({required final IssueReportSubmitRequest request})
    implements IssueReportSendStatus;

final class const IssueReportSending({required final IssueReportSubmitRequest request})
    implements IssueReportSendStatus;

/// The Sesori team has the report.
final class const IssueReportSentStatus() implements IssueReportSendStatus;

/// Sending failed; the draft is kept so the user can try again.
final class const IssueReportFailed({required final IssueReportSendFailure failure}) implements IssueReportSendStatus;

extension IssueReportSendStatusEditing on IssueReportSendStatus {
  /// Whether the user may change the report and send it.
  bool get canEdit => switch (this) {
    IssueReportEditing() || IssueReportFailed() => true,
    IssueReportPreparing() || IssueReportConfirming() || IssueReportSending() || IssueReportSentStatus() => false,
  };
}
