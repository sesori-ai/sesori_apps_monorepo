import "package:injectable/injectable.dart";
import "package:sesori_auth/sesori_auth.dart";
import "package:sesori_shared/sesori_shared.dart" show jsonCastMap;

import "../capabilities/issue_report/issue_report_submit_request.dart";

// The editor shows the send as under way, so a stalled request must fail
// rather than leave the user waiting.
const _submitDeadline = Duration(seconds: 15);

@lazySingleton
class IssueReportApi({required final AuthenticatedHttpApiClient _client}) {
  Future<IssueReportSubmitResponse> submit({required IssueReportSubmitRequest request}) async {
    final response = await _client
        .post(
          Uri.parse("$authBaseUrl/issue-reports"),
          fromJson: (dynamic json) => IssueReportSubmitResponse.fromJson(jsonCastMap(json)),
          body: request.toJson(),
        )
        .timeout(_submitDeadline);
    return switch (response) {
      SuccessResponse(:final data) => data,
      ErrorResponse(:final error) => throw error,
    };
  }
}
