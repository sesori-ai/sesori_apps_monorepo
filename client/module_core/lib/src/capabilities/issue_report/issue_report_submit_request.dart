import "package:freezed_annotation/freezed_annotation.dart";
import "package:sesori_shared/sesori_shared.dart";

import "../../foundation/models/issue_report/issue_report_source.dart";

part "issue_report_submit_request.freezed.dart";
part "issue_report_submit_request.g.dart";

/// The auth server's limits on an issue report's fields.
const issueReportTitleMaxLength = 200;
const issueReportDescriptionMaxLength = 8000;
const issueReportExcerptMaxLength = 16000;
const issueReportContactEmailMaxLength = 254;

/// The auth server's rule for a contact address. It refuses the whole report
/// for one that breaks it, so the editor checks the same rule first.
final RegExp _contactEmail = RegExp(
  r"^(?:[A-Za-z0-9_'+\-]+\.)*[A-Za-z0-9_'+\-]*[A-Za-z0-9_+-]@(?:[A-Za-z0-9][A-Za-z0-9\-]*\.)+[A-Za-z]{2,}$",
);

bool isIssueReportContactEmail({required String email}) =>
    email.length <= issueReportContactEmailMaxLength && _contactEmail.hasMatch(email);

/// The auth server's limit on each versions field.
const issueReportVersionMaxLength = 100;

/// The body of `POST /issue-reports`: exactly what the user approved on the
/// confirmation sheet. An attachment the user left unticked is null, which
/// include_if_null: false in build.yaml leaves out of the JSON.
@Freezed(fromJson: true, toJson: true)
sealed class IssueReportSubmitRequest with _$IssueReportSubmitRequest {
  const factory({
    /// Stable for one report across resends, so the server can deduplicate.
    required String submissionId,
    required String title,
    required String description,
    required IssueReportSource source,
    required DevicePlatform platform,
    required bool contactAllowed,

    /// What the user typed because their account has no address. It stays with
    /// the report on the auth server, and out of its GitHub copy and all logs.
    required String? contactEmail,
    required IssueReportVersionsAttachment? versions,
    required String? excerpt,
  }) = _IssueReportSubmitRequest;

  factory fromJson(Map<String, dynamic> json) => _$IssueReportSubmitRequestFromJson(json);
}

/// The versions attachment. The bridge and harness fields come only from an
/// agent's draft; a report from Settings has none.
@Freezed(fromJson: true, toJson: true)
sealed class IssueReportVersionsAttachment with _$IssueReportVersionsAttachment {
  const factory({
    required String appVersion,
    required String os,
    required String? bridgeVersion,
    required String? harness,
    required String? harnessVersion,
  }) = _IssueReportVersionsAttachment;

  factory fromJson(Map<String, dynamic> json) => _$IssueReportVersionsAttachmentFromJson(json);
}

/// The answer to `POST /issue-reports`. [duplicate] is true when the server
/// already had a report with the same submission id.
@Freezed(fromJson: true, toJson: false)
sealed class IssueReportSubmitResponse with _$IssueReportSubmitResponse {
  const factory({required bool duplicate}) = _IssueReportSubmitResponse;

  factory fromJson(Map<String, dynamic> json) => _$IssueReportSubmitResponseFromJson(json);
}
