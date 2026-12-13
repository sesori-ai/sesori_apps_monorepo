import "package:sesori_bridge/src/services/issue_report_service.dart";

/// For tool groups whose tests never call report_issue.
class UnusedIssueReportService() implements IssueReportService {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
