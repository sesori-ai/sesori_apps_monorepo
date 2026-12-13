import "package:freezed_annotation/freezed_annotation.dart";

/// Where an issue report was written. The wire values are shared with the auth
/// server's `POST /issue-reports`; renaming one breaks submissions.
@JsonEnum(valueField: "wireValue")
enum IssueReportSource({required final String wireValue}) {
  /// The user opened **Report an issue** in Settings.
  settings(wireValue: "settings"),

  /// The user reviews a draft an agent filed as a report To-do.
  agent(wireValue: "agent"),
}
