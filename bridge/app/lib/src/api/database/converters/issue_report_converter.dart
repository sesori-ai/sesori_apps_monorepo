import "dart:convert";

import "package:drift/drift.dart";
import "package:sesori_shared/sesori_shared.dart";

class const IssueReportConverter() extends TypeConverter<SesoriInboxIssueReport, String> {
  @override
  SesoriInboxIssueReport fromSql(String fromDb) => SesoriInboxIssueReport.fromJson(jsonDecodeMap(fromDb));

  @override
  String toSql(SesoriInboxIssueReport value) => jsonEncode(value.toJson());
}
