import "dart:math";

final Random _submissionIdRandom = Random.secure();

/// A new report's submission id. The editor keeps it for all its retries, so
/// the auth server answers a resend of the same report as a duplicate.
String generateIssueReportSubmissionId() {
  final buffer = StringBuffer("isr_");
  for (var index = 0; index < 16; index++) {
    buffer.write(_submissionIdRandom.nextInt(256).toRadixString(16).padLeft(2, "0"));
  }
  return buffer.toString();
}
